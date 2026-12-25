# Interview Notes — Tenure Ledger (Employee Management App)

This guide gives you a clear mental model of the entire repository so you can confidently walk an interviewer through every layer, decision, and trade-off.

---

## 1. End-to-End Request Flow (Database → Screen)

```text
SQLite (backend/database/database.sqlite)
   │  organisations: id, name, code (unique), timestamps
   │  users:         id, organisation_id (FK), name, email, password, timestamps
   │  employees:     id, organisation_id (FK), name, email (unique per org),
   │                 designation, department, joining_date (YYYY-MM-DD),
   │                 is_active (0/1), timestamps
   │  personal_access_tokens (Laravel Sanctum hashed Bearer tokens)
   ▼
Auth & Tenant Middleware (backend/routes/api.php)
   │  - POST /api/login (throttle:login -> 5/min by orgCode|email|ip)
   │  - auth:sanctum protects POST /api/logout and /api/employees*
   │  - CORS allows http://localhost:<port> & http://127.0.0.1:<port>
   ▼
Eloquent Models (Organisation, User, Employee)
   │  - Employee casts joining_date -> date, is_active -> bool
   │  - tenureParts($today): PHP DateTime calendar diff (years, months)
   │  - isHighlighted($today): is_active && joining_date < ($today - 5 years)
   ▼
API Resource (backend/app/Http/Resources/EmployeeResource.php)
   │  - captures Carbon::today() ONCE per employee row
   │  - emits DB fields + tenure_years + tenure_months + is_highlighted
   ▼
Controllers (AuthController, EmployeeController)
   │  - EmployeeController scopes every query to $request->user()->organisation
   │  - index() sorts joining_date ASC, name ASC + adds meta.five_year_cutoff
   │  - cross-org show/update/destroy aborts with 404 (not 403)
   ▼
JSON over HTTP (/api/login, /api/logout, /api/employees)
   ▼
Flutter API Service (mobile/lib/services/employee_api_service.dart)
   │  - http package (no dart:io, shared across Chrome & Android)
   │  - configurable --dart-define=API_BASE_URL
   │  - attaches Authorization: Bearer <token>, captures meta.five_year_cutoff
   │  - maps 401 -> onUnauthorized callback, 422/field errors -> ValidationException
   ▼
Flutter ChangeNotifiers (AuthController, EmployeeController)
   │  - AuthController restores/saves AuthSession via AuthStorage (shared_preferences)
   │  - EmployeeController holds loaded list, oldest-first sort, search, tabs,
   │    selected role, joining date range, loading/error states & server counts
   ▼
Flutter UI (LoginScreen / EmployeeListScreen)
   │  - LedgerHeader, FilterToolbar (+ role/date sheet), FiveYearDivider,
   │    EmployeeCard (initials avatar + Active/Inactive badge),
   │    EmployeeDetailsSheet, EmployeeFormDialog
   │  - fills row solid green (#0F7A43) ONLY when isHighlighted == true
```

### Auth & Mutation Flows
- **Login:** `LoginScreen` validates inputs → `AuthController.login()` → `POST /api/login` → `AuthController` in Laravel checks `organisation_code`, `email` (within that org), and password hash → returns `200` with `{ token, user, organisation }` or `401` with field-specific `errors.{field}`. Flutter saves the session via `SharedPreferencesAuthStorage` (catching storage failures so the session stays active in memory), sets the Bearer token, and triggers `EmployeeController.loadEmployees()`.
- **Logout / `401`:** Logout calls `POST /api/logout`, deletes the current Sanctum token, clears storage and in-memory employee data, and shows `LoginScreen`. Any `401` from `/api/employees*` triggers `onUnauthorized` and returns to `LoginScreen` with `"Your session expired. Please sign in again."`.
- **Add:** `EmployeeFormDialog` (auto-capitalizes words, validates required fields, strong email, and duplicate check) → `POST /api/employees` with `EmployeePayload` (6 editable fields only) → `StoreEmployeeRequest` trims/lowercases and checks scoped uniqueness → creates via `$request->user()->organisation->employees()->create(...)` → returns `201 Created` with freshly calculated tenure & highlight → Flutter inserts the server response and re-sorts oldest-first.
- **Edit:** Same `EmployeeFormDialog` pre-filled with `existing` → `PUT /api/employees/{id}` → `UpdateEmployeeRequest` ignores the employee's own `id` for uniqueness → returns `200 OK` with recomputed highlight/tenure → Flutter replaces the record in state and re-sorts.
- **Delete:** `EmployeeDetailsSheet` → confirmation dialog → `DELETE /api/employees/{id}` → Laravel returns `204 No Content` → Flutter removes the record and refreshes counts.

---

## 2. File-by-File Map

### Backend (`/backend` — Laravel 13, Sanctum, PHP `8.4.1+`, SQLite)
| File | Responsibility |
| --- | --- |
| `composer.json` / `composer.lock` | Requires `"php": "^8.4.1"`, `laravel/framework`, and `laravel/sanctum`. |
| `bootstrap/app.php` | Registers `routes/api.php` and ensures `api/*` exceptions always render JSON. |
| `app/Providers/AppServiceProvider.php` | Defines the `login` rate limiter (`5` attempts/min keyed by `orgCode\|email\|ip`). |
| `routes/api.php` | Registers public throttled `POST /api/login` and `auth:sanctum` group for `POST /api/logout` + `Route::apiResource('employees', EmployeeController::class)`. |
| `config/cors.php` | Permits `GET, POST, PUT, PATCH, DELETE, OPTIONS` from local Flutter Web origins (`localhost` / `127.0.0.1` on any port). |
| `database/migrations/2026_12_25_000000_create_employees_table.php` | Creates the `employees` table. |
| `database/migrations/2026_12_25_010000_create_organisations_table.php` | Creates `organisations` (`name`, unique `code`). |
| `database/migrations/2026_12_25_010001_add_organisation_id_to_users_and_employees_tables.php` | Adds `organisation_id` FKs, backfills existing rows to `demo-org`, replaces global unique `email` with `unique(['organisation_id', 'email'])`. |
| `database/migrations/2026_12_25_073003_create_personal_access_tokens_table.php` | Creates Sanctum's hashed token table. |
| `app/Models/Organisation.php` | `hasMany(User::class)` and `hasMany(Employee::class)`. |
| `app/Models/User.php` | Uses Sanctum's `HasApiTokens` trait and `belongsTo(Organisation::class)`. |
| `app/Models/Employee.php` | 6-column `$fillable` guard (excludes `organisation_id` & computed fields), casts, `belongsTo(Organisation::class)`, `tenureParts()`, and `isHighlighted()`. |
| `app/Http/Resources/EmployeeResource.php` | Captures `Carbon::today()` once per row and shapes JSON output with computed fields. |
| `app/Http/Requests/LoginRequest.php` | Trims/lowercases `organisation_code` & `email`, validates login input. |
| `app/Http/Requests/StoreEmployeeRequest.php` | Normalizes input, enforces RFC + domain/TLD email regex, org-scoped unique email, and `Carbon::today()` future-date check. |
| `app/Http/Requests/UpdateEmployeeRequest.php` | Supports `PUT` (all required) and `PATCH` (`sometimes`); ignores current employee on org-scoped unique email rule. |
| `app/Http/Controllers/Api/AuthController.php` | Handles login (field-specific `401` responses + Sanctum token issue) and logout (token delete). |
| `app/Http/Controllers/Api/EmployeeController.php` | Org-scoped CRUD controller, oldest-first ordering, `meta.five_year_cutoff`, and `404` tenant check. |
| `database/factories/OrganisationFactory.php`, `EmployeeFactory.php` | Factories for concise feature test setup. |
| `database/seeders/OrganisationSeeder.php` | Idempotently seeds `demo-org` (`Demo Organisation`) and `admin@demo.example` / `password`. |
| `database/seeders/EmployeeSeeder.php` | Idempotently seeds **45** relative-date employees into `demo-org` (`33` active, `14` veterans, `12` inactive, including the 6 core boundary cases). |
| `database/seeders/DatabaseSeeder.php` | Runs `OrganisationSeeder` then `EmployeeSeeder`. |
| `tests/Feature/AuthApiTest.php` | Tests login, field-specific `401`s, rate limiting, no-token `401`s, logout revocation, cross-org isolation, and `DatabaseSeeder`. |
| `tests/Feature/EmployeeApiTest.php` | Frozen-clock tests for structure, ordering, `meta.five_year_cutoff`, leap-day/boundary rules, CRUD, weak emails, CORS, and `EmployeeSeeder` (**36/36** backend tests total with defaults, `299` assertions). |

### Frontend (`/mobile` — Flutter 3.41, Dart 3.11)
| File | Responsibility |
| --- | --- |
| `pubspec.yaml` | Declares `http`, `shared_preferences`, and bundled offline **Bricolage Grotesque** & **IBM Plex Mono** fonts. |
| `lib/main.dart` | Wires `EmployeeApiService`, `SharedPreferencesAuthStorage`, `EmployeeController`, and `AuthController`; switches `LoginScreen` / `EmployeeListScreen`. |
| `lib/theme/ledger_theme.dart` | Design tokens (`#FFFFFF`, `#111111`, `#0F7A43`, `#B42318`, etc.), font families, Material 3 `ThemeData`. |
| `lib/models/auth_session.dart` | Parses `token`, `organisation`, and `user` from `/api/login`. |
| `lib/models/employee.dart` | Immutable API model (`fromJson`) + display helpers (`tenureLabel`, `statusLabel`, `initials`, `formatIsoDateLabel`, `ledgerSubtitle`). |
| `lib/models/employee_payload.dart` | Outgoing 6-field request body (`toJson`) — never sends `organisation_id` or computed fields. |
| `lib/services/auth_storage.dart` | `AuthStorage` abstraction + `SharedPreferencesAuthStorage` (Chrome `localStorage` / Android `SharedPreferences`). |
| `lib/services/employee_api_service.dart` | `http` client with `--dart-define=API_BASE_URL`, `10s` timeout, Bearer header, `meta.five_year_cutoff` capture, `onUnauthorized` hook, and `ApiException` / `ValidationException`. |
| `lib/controllers/auth_controller.dart` | `ChangeNotifier` managing session restore, login, logout, `fieldErrors`, `clearFieldError()`, and `try/catch` around storage save/clear. |
| `lib/controllers/employee_controller.dart` | `ChangeNotifier` managing CRUD, oldest-first sort, search, status tabs, role & joining date range filters, full-dataset counts, and `reset()`. |
| `lib/screens/login_screen.dart` | Green/black/white Swiss sign-in screen; inline-only field errors, top banner for non-field errors, no sign-up/forgot links. |
| `lib/screens/employee_list_screen.dart` | Single-column broadsheet (`maxWidth: 960` on desktop), splits rows above/below `FiveYearDivider`, pull-to-refresh, dialogs, details sheet. |
| `lib/widgets/ledger_header.dart` | `TENURE LEDGER` eyebrow, `LOG OUT`, square `+` button, and `<veterans> of <total> have crossed the five-year line.` headline. |
| `lib/widgets/filter_toolbar.dart` | Underline name search, `FILTER` button opening `_AdvancedFilterSheet` (`ROLE` dropdown + `FROM`/`TO` date pickers), status tabs with counts, removable filter tags. |
| `lib/widgets/five_year_divider.dart` | Full-width `#111111` band with vector `_UpTrianglePainter` + `MORE THAN 5 YEARS` + formatted cutoff date. |
| `lib/widgets/employee_card.dart` | Flat full-bleed row, `44×44` initials avatar, name + subtitle, tenure + highlighted `Active`/`Inactive` badge; solid `#0F7A43` ONLY when `isHighlighted == true`. |
| `lib/widgets/employee_details_sheet.dart` | Modal bottom sheet showing avatar, `5+ Year Veteran`/status badge, tenure box, `Email`/`Joined`/`Status` rows, `EDIT`/`DELETE` actions. |
| `lib/widgets/employee_form_dialog.dart` | Reusable Add/Edit dialog with `_CapitalizeWordsFormatter`, required `*` markers, strong email + duplicate check, date picker, neutral switch, inline `422`. |
| `lib/widgets/state_views.dart` | Loading, empty, filtered-empty (`Clear filters`), and error (`Retry`) views. |
| `test/employee_model_and_service_test.dart` | Unit tests for model trust, formatting helpers, payload keys, Bearer header, cutoff meta, and `MockClient` error handling. |
| `test/employee_ledger_widget_test.dart` | Widget tests for five-year line ordering, green rule, tabs/search/role/date filters, full CRUD + `422`, states, and `360px` layout. |
| `test/login_widget_test.dart` | Widget tests for login layout, inline-only `401` errors, loading state, session restore, logout, and `401` redirect (**22/22** Flutter tests total). |

---

## 3. Key Engineering Decisions

1. **SQLite instead of MySQL/Postgres:** Zero external DB server needed — reviewers run `php artisan migrate --seed` and go.
2. **Multi-tenant scoping with `404` on cross-org access:** Scoping queries through `$request->user()->organisation->employees()` and returning `404` (instead of `403`) prevents guessing employee IDs belonging to other organisations. Scoped `unique(['organisation_id', 'email'])` lets two organisations employ the same email independently.
3. **Field-specific `401` login errors (explicit UX trade-off):** `AuthController` returns distinct `401` errors for `organisation_code`, `email`, and `password`, and `LoginScreen` displays only the inline field error (hiding the top banner). That made troubleshooting obvious during review; in high-security public apps worried about account/org enumeration, you would swap those for a single generic message.
4. **Business rules strictly in the backend:** Single source of truth prevents web/mobile drift and stops clients from spoofing `organisation_id`, `is_highlighted`, or `tenure_years`.
5. **Calendar `diff()` instead of `days / 365`:** Between `2021-12-25` and `2026-12-25` there are **1,826 days** (2024 is a leap year). `1826 / 365 = 5.0027`, which falsely flags an exact 5-year employee as "> 5 years". Carbon/PHP `DateTime::diff` and `$joiningDate->lt($today->copy()->subYears(5))` get it exact.
6. **Backend `meta.five_year_cutoff` & capturing `Carbon::today()` once:** Sending `five_year_cutoff` from the server guarantees the black divider line matches `Employee::isHighlighted()`. Capturing `Carbon::today()` once in `EmployeeResource` avoids a midnight race between tenure and highlight.
7. **`'before_or_equal:'.Carbon::today()->toDateString()` in Form Requests:** Laravel's string rule `before_or_equal:today` can bypass `Carbon::setTestNow()`, whereas passing the formatted Carbon date respects frozen test clocks cleanly.
8. **`ChangeNotifier` + `ListenableBuilder` + `shared_preferences`:** Zero heavy state-management boilerplate; wrapping `_storage.save(session)` in `try/catch` ensures login still succeeds in memory if browser storage or a plugin throws.
9. **Bundled static TTF fonts (`Bricolage Grotesque` & `IBM Plex Mono`) + vector divider triangle:** Offline reliability on Chrome, Android, and `flutter test`, plus a `CustomPainter` triangle and `Icons.arrow_forward` to avoid missing-glyph boxes in `IBM Plex Mono` on Web.
10. **Strict green rule (`#0F7A43` only for highlighted veterans):** Pure white `#FFFFFF` canvas and ink black `#111111` chrome make solid `#0F7A43` rows pop immediately — even `Active` badges on non-veteran white rows use black `#111111`, never green.
11. **45 relative-date seed rows & client-side role/date filters:** Gives realistic volume across 12 departments while keeping API responses fast and avoiding unnecessary backend query-builder complexity.
12. **Auto-capitalizing formatter & strong email validation:** `_CapitalizeWordsFormatter` works on both desktop/web hardware keyboards and mobile keyboards while leaving acronyms like `VP`/`QA` uppercase.

---

## 4. 10 Likely Interview Questions & Answers

### 1. Why did you calculate `is_highlighted` and tenure in Laravel instead of Flutter?
So the rule has a single source of truth. Both Chrome and Android show the exact same answer, device clock skew cannot affect highlighting, and clients cannot spoof computed fields because `$fillable` only permits the 6 real employee columns and `FormRequest::validated()` strips everything else.

### 2. How do you handle the "more than 5 years" boundary?
I compare start-of-day dates with strict less-than: `$joiningDate->lt($today->copy()->subYears(5))` (plus `$this->is_active`). An employee hired **exactly 5 years ago today** has `joining_date == today - 5y`, so it returns `false` and sits below the five-year divider labelled `· exactly 5 years`. One day earlier (`5y + 1d`) returns `true`. Both show `5y 0m`, so highlighting never checks `tenure_years >= 5`.

### 3. Why would dividing days by 365 fail?
Leap years have 366 days. From `2021-12-25` to `2026-12-25` is `1,826` days because of 2024. Dividing by `365` gives `5.0027`, falsely highlighting an exact 5-year anniversary. Carbon's calendar `diff()` and `subYears(5)` respect real calendar dates and month lengths.

### 4. How did you test leap-day hires (`Feb 29`)?
`EmployeeApiTest` freezes time on multiple dates. Someone hired `2020-02-29` evaluated on `2025-02-28` gets `subYears(5) = 2020-02-28`, so `2020-02-29 < 2020-02-28` is `false` (`4y 11m`). On `2025-03-01`, `subYears(5) = 2020-03-01`, so it flips to `true` (`5y 0m`). On leap day `2028-02-29`, `subYears(5) = 2023-03-01`, so a `2023-02-28` hire is properly highlighted.

### 5. How does multi-organisation authentication and tenant isolation work?
`POST /api/login` verifies `organisation_code`, `email` within that org, and password hash, then issues a Laravel Sanctum Bearer token. Every employee route sits inside `auth:sanctum` and queries through `$request->user()->organisation->employees()`. Viewing, editing, or deleting another organisation's employee ID returns `404` (not `403`), spoofed `organisation_id` is ignored on `POST`, and emails are unique per organisation (`unique(['organisation_id', 'email'])`).

### 6. Why did you return field-specific `401` errors on login — isn't a generic error safer?
Yes — in public-facing production apps, a generic `"Invalid login details."` error prevents attackers from discovering valid organisation codes or emails (account enumeration). Here the requirement evolved during review toward clear, actionable field-level feedback, so `AuthController` returns `errors.organisation_code`, `errors.email`, or `errors.password` and Flutter renders just one inline error under that input (with rate limiting of `5` attempts/minute per `orgCode|email|ip`). I'd mention that trade-off directly and note how easy it is to switch back to one generic message for production.

### 7. Why use `Carbon::setTestNow()` and relative dates in `EmployeeSeeder`?
Hardcoded dates rot as soon as the calendar moves. Freezing `today` at `2026-12-25` in `setUp()` and clearing it in `tearDown()` keeps all **36** backend tests deterministic forever. In `EmployeeSeeder`, every joining date uses `subYears`, `subMonthsNoOverflow`, and `subMonthNoOverflow` relative to `Carbon::today()` with `updateOrCreate` so the **45** seeded employees stay accurate and idempotent on any day.

### 8. How do Flutter Web, Android emulator, and a physical USB phone reach the local API?
- **Chrome:** `http://127.0.0.1:8000` (with CORS regex `#^http://(localhost|127\.0\.0\.1)(:\d+)?$#` handling Chrome's random dev ports).
- **Android emulator:** `http://10.0.2.2:8000` (since `127.0.0.1` inside the emulator refers to the emulator itself), with Laravel bound to `0.0.0.0:8000`.
- **Physical Android phone via USB:** `adb reverse tcp:8000 tcp:8000` tunnels the phone's `127.0.0.1:8000` directly to the host computer's `127.0.0.1:8000`.

### 9. How did you keep Flutter login, storage, and CRUD resilient?
- `AuthController` wraps `AuthStorage.save()` and `clear()` in `try/catch` so restricted storage or an unregistered plugin doesn't block sign-in.
- Any `401` on `/api/employees*` clears local state and sends the user back to `LoginScreen`.
- `EmployeeFormDialog` validates required fields, strong email + case-insensitive duplicates, disables controls while saving, shows inline `422` field errors without wiping input, and replaces local state with the server's returned record sorted oldest-first.

### 10. Authentication and filters are already built — what would you add next for production?
1. Role-based access control (e.g., viewer vs. HR editor vs. org admin) and self-service password reset / invite flows.
2. Token storage hardening on mobile (`flutter_secure_storage` / Keystore), short-lived token expiration, and optionally switching login `401` responses to a single generic anti-enumeration message.
3. Server-side pagination, search, role, and date-range query parameters so organisations with thousands of employees stay fast.
4. Soft deletes with an audit log of who changed `is_active` or `joining_date` and when.
5. HTTPS with tightened production CORS origins, and a GitHub Actions CI pipeline running `php artisan test`, `vendor/bin/pint --test`, `flutter analyze`, and `flutter test` on every PR.
