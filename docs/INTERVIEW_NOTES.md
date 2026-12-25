# Interview Notes — Tenure Ledger (Employee Management App)

This guide gives you a clear mental model of the entire repository so you can confidently walk an interviewer through every layer, decision, and trade-off.

---

## 1. End-to-End Request Flow (Database → Screen)

```text
SQLite (backend/database/database.sqlite)
   │  employees table: id, name, email (unique), designation, department,
   │                   joining_date (YYYY-MM-DD), is_active (0/1), timestamps
   ▼
Eloquent Model (backend/app/Models/Employee.php)
   │  - casts joining_date -> date, is_active -> bool
   │  - tenureParts($today): PHP DateTime calendar diff (years, months)
   │  - isHighlighted($today): is_active && joining_date < ($today - 5 years)
   ▼
API Resource (backend/app/Http/Resources/EmployeeResource.php)
   │  - captures Carbon::today() ONCE per employee row
   │  - emits DB fields + tenure_years + tenure_months + is_highlighted
   ▼
Controller (backend/app/Http/Controllers/Api/EmployeeController.php)
   │  - index / show / store / update / destroy
   │  - Form Requests validate & normalize input before controller runs
   │  - CORS middleware allows http://localhost:<port> & http://127.0.0.1:<port>
   ▼
JSON over HTTP (/api/employees)
   ▼
Flutter API Service (mobile/lib/services/employee_api_service.dart)
   │  - http package (no dart:io, works on Chrome & Android)
   │  - configurable --dart-define=API_BASE_URL (default 127.0.0.1:8000)
   │  - parses JSON into Employee; maps 422/404/500/timeout/offline errors
   ▼
Flutter ChangeNotifier (mobile/lib/controllers/employee_controller.dart)
   │  - holds loaded list, search query, active filter, loading/error states
   │  - computes header KPI counts strictly from backend booleans
   │  - updates state using server-returned Employee on POST/PUT
   ▼
Flutter UI (EmployeeListScreen -> LedgerHeader, FilterToolbar, EmployeeCard, TenureTimeline)
   │  - ListenableBuilder rebuilds cleanly on state changes
   │  - renders green (#E4F4E8 / #1B7F4B) + badge ONLY when isHighlighted == true
```

### Mutation flow (Add / Edit / Delete)
- **Add:** `EmployeeFormDialog` validates client-side → `EmployeeController.createEmployee()` → `POST /api/employees` with `EmployeePayload` (6 editable fields only) → Laravel `StoreEmployeeRequest` trims/lowercases email and checks rules → `Employee::create($request->validated())` → returns `201 Created` with freshly calculated `tenure_years`, `tenure_months`, `is_highlighted` → Flutter inserts the server response and re-sorts.
- **Edit:** Same `EmployeeFormDialog` pre-filled with `existing` → `PUT /api/employees/{id}` → `UpdateEmployeeRequest` ignores the employee's own email for uniqueness → returns `200 OK` with recomputed highlight/tenure → Flutter replaces the record in state.
- **Delete:** Confirmation dialog → `DELETE /api/employees/{id}` → Laravel returns `204 No Content` → Flutter removes the item from state and updates header totals.

---

## 2. File-by-File Map

### Backend (`/backend` — Laravel 13, PHP 8.4, SQLite)
| File | Responsibility |
| --- | --- |
| `bootstrap/app.php` | Registers `routes/api.php` and ensures `api/*` errors always render JSON. |
| `routes/api.php` | Registers 5 REST endpoints via `Route::apiResource('employees', EmployeeController::class)`. |
| `config/cors.php` | Permits `GET, POST, PUT, PATCH, DELETE, OPTIONS` from dynamic local Flutter Web origins (`localhost` / `127.0.0.1` on any port). |
| `database/migrations/2026_12_25_000000_create_employees_table.php` | Defines `employees` schema with unique `email`. |
| `app/Models/Employee.php` | `$fillable` guard, type casts, and single-source-of-truth `tenureParts()` & `isHighlighted()`. |
| `app/Http/Resources/EmployeeResource.php` | Shapes JSON output, calling `Carbon::today()` once per row so tenure and highlight match. |
| `app/Http/Requests/StoreEmployeeRequest.php` | Normalizes & validates create payloads (`name`, `email`, `designation`, `department`, `joining_date`, `is_active`). |
| `app/Http/Requests/UpdateEmployeeRequest.php` | Handles `PUT` (all fields required) and `PATCH` (partial updates); ignores own `id` on unique email rule. |
| `app/Http/Controllers/Api/EmployeeController.php` | Thin CRUD controller (`index`, `show`, `store`, `update`, `destroy`) using route model binding. |
| `database/factories/EmployeeFactory.php` | Generates test employees, with an `inactive()` state helper. |
| `database/seeders/EmployeeSeeder.php` | Idempotent `updateOrCreate` seeder with 15 relative-date employees including all 6 edge cases. |
| `database/seeders/DatabaseSeeder.php` | Invokes `EmployeeSeeder`. |
| `tests/Feature/EmployeeApiTest.php` | 19 feature tests (21 total with defaults) freezing time via `Carbon::setTestNow`. |

### Frontend (`/mobile` — Flutter 3.41, Dart 3.11)
| File | Responsibility |
| --- | --- |
| `lib/main.dart` | Entry point; owns lifecycle of `EmployeeApiService` and `EmployeeController`, triggers initial fetch. |
| `lib/theme/ledger_theme.dart` | "Tenure Ledger" color tokens, bundled font families, Material 3 `ThemeData`. |
| `lib/models/employee.dart` | Immutable API model (`fromJson`) + pure display helpers (`initials`, `tenureLabel`, `formattedJoiningDate`, `timelineProgress`). |
| `lib/models/employee_payload.dart` | Outgoing 6-field request body (`toJson`) — never sends computed fields. |
| `lib/services/employee_api_service.dart` | `http` client with `--dart-define=API_BASE_URL`, `10s` timeout, and typed `ApiException` / `ValidationException`. |
| `lib/controllers/employee_controller.dart` | `ChangeNotifier` managing CRUD, search, filter chips, KPI counts, deterministic sort, and safe disposal. |
| `lib/screens/employee_list_screen.dart` | Responsive 1/2/3-column layout, equal-height rows, pull-to-refresh, state switching, dialogs, snackbars. |
| `lib/widgets/ledger_header.dart` | Title, `+ Add Employee` button, and 3 KPI tiles (`Total`, `Active`, `5+ Year Veterans`). |
| `lib/widgets/filter_toolbar.dart` | Name search input with clear button + wrapping neutral filter chips. |
| `lib/widgets/employee_card.dart` | Card styling (green only for veterans, muted for inactive), badge, timeline, Edit/Delete actions, staggered entrance. |
| `lib/widgets/tenure_timeline.dart` | Animated `0–10y` bar with vertical `5y` marker; respects reduced motion. |
| `lib/widgets/employee_form_dialog.dart` | Reusable Add/Edit modal with client validation, date picker, neutral switch, and inline server `422` errors. |
| `lib/widgets/state_views.dart` | Loading, empty, filtered-empty (`Clear filters`), and error (`Retry`) views. |
| `test/employee_model_and_service_test.dart` | Unit tests for model trust, formatting helpers, payload keys, and `MockClient` API handling. |
| `test/employee_ledger_widget_test.dart` | Widget tests for colors/badges, KPIs, filters, full CRUD + `422`, states, and `360px` overflow safety. |

---

## 3. Key Engineering Decisions

1. **SQLite instead of MySQL/Postgres:** Zero setup for reviewers — just `php artisan migrate --seed` and run.
2. **Business rules strictly in the backend:** Single source of truth prevents web/mobile drift and stops clients from spoofing `is_highlighted` or `tenure_years`.
3. **Calendar `diff()` instead of `days / 365`:** Between `2021-12-25` and `2026-12-25` there are **1,826 days** (2024 is a leap year). `1826 / 365 = 5.0027`, which falsely flags an exact 5-year employee as "> 5 years". Carbon/PHP `DateTime::diff` and `$joiningDate->lt($today->copy()->subYears(5))` get it exact.
4. **Capturing `Carbon::today()` once in `EmployeeResource`:** Prevents a tiny midnight race where `tenureParts()` runs on day N and `isHighlighted()` runs on day N+1.
5. **Using `'before_or_equal:'.Carbon::today()->toDateString()` in Form Requests:** Laravel's string rule `before_or_equal:today` can bypass `Carbon::setTestNow()` in tests, whereas `Carbon::today()->toDateString()` respects frozen clocks cleanly.
6. **Trimming & lowercasing emails in `prepareForValidation()`:** SQLite's `UNIQUE` index is case-sensitive by default, so normalizing avoids `Alice@x.com` vs `alice@x.com` duplicates.
7. **`ChangeNotifier` + `ListenableBuilder` (no Riverpod/Bloc/Provider):** Flutter's built-in reactive primitives are clean, minimal, and easy to explain for a single-screen CRUD app.
8. **Bundled static TTF fonts instead of `google_fonts`:** Works offline on Chrome, Android, and inside `flutter test` with no extra runtime package or font flicker.
9. **No `dart:io` in shared Flutter code:** Using `http.ClientException` and `TimeoutException` keeps Chrome Web and Android builds unified.
10. **Equal-height `IntrinsicHeight` rows instead of `GridView`:** Avoids rigid `childAspectRatio` overflow errors at `360px` or long job titles while aligning every card's timeline and `Edit`/`Delete` footer cleanly.
11. **Green strictly reserved for veterans:** Even `+ Add Employee`, `Save`, filter chips, KPI numbers, and the `Active` toggle use deep ink `#14213D` so green immediately means "5+ Year Veteran" at a glance.

---

## 4. 10 Likely Interview Questions & Answers

### 1. Why did you calculate `is_highlighted` and tenure in Laravel instead of Flutter?
So the rule has a single source of truth. Multiple clients (web, Android, future integrations) all see the same answer, device clock skew cannot break highlighting, and clients cannot spoof computed fields because `$fillable` only allows the 6 real database columns and `FormRequest::validated()` strips everything else.

### 2. How do you handle the "more than 5 years" boundary?
I compare start-of-day dates with strict less-than: `$joiningDate->lt($today->copy()->subYears(5))` (and require `$this->is_active`). An employee hired **exactly 5 years ago today** has `joining_date == today - 5y`, so it evaluates to `false`. One day earlier (`5y + 1d`) evaluates to `true`. Both display `5y 0m`, so we never decide highlighting from `tenure_years >= 5`.

### 3. Why would dividing days by 365 fail?
Leap years have 366 days. From `2021-12-25` to `2026-12-25` is `1,826` days because of 2024. Dividing by `365` gives `5.0027`, which wrongly treats an exact 5-year anniversary as more than 5 years. PHP/Carbon's calendar `diff()` and `subYears(5)` respect real calendar dates and month lengths.

### 4. How did you handle leap-day hires (`Feb 29`)?
It's explicitly tested in `EmployeeApiTest`. Someone hired `2020-02-29` evaluated on `2025-02-28` has `today->subYears(5) = 2020-02-28`, so `2020-02-29 < 2020-02-28` is `false` (`4y 11m`). On `2025-03-01`, `subYears(5) = 2020-03-01`, so it flips to `true` (`5y 0m`). And on leap day `2028-02-29`, `subYears(5) = 2023-03-01`, so a `2023-02-28` hire is properly highlighted.

### 5. Why use `Carbon::setTestNow()` in feature tests?
Without freezing the clock, tests referencing real dates would pass today and randomly fail tomorrow. Freezing `today` at `2026-12-25` in `setUp()` and clearing it in `tearDown()` makes every boundary test deterministic forever and prevents test-order leakage.

### 6. How does your seeder stay accurate and safe to run multiple times?
`EmployeeSeeder` computes every `joining_date` relative to `Carbon::today()` using `subYears`, `subMonthsNoOverflow`, and `subMonthNoOverflow` (preventing month-end dates like the 31st from overflowing). It uses `Employee::updateOrCreate(['email' => ...], $row)` so running `db:seed` twice never violates the unique email constraint or creates duplicates.

### 7. Why does Android emulator use `10.0.2.2` instead of `127.0.0.1`?
Inside an Android emulator, `127.0.0.1` refers to the emulator itself, not the developer's computer. Android provides `10.0.2.2` as a special alias pointing to the host machine's loopback interface. We inject it cleanly with `--dart-define=API_BASE_URL=http://10.0.2.2:8000` and enable `usesCleartextTraffic="true"` for local HTTP.

### 8. How does CORS work with Flutter Web's random dev port?
`flutter run -d chrome` picks a new `localhost:<port>` each session. Instead of a wide-open `*` origin, `config/cors.php` uses `allowed_origins_patterns` matching `#^http://(localhost|127\.0\.0\.1)(:\d+)?$#` for `api/*` across all CRUD methods (`GET, POST, PUT, PATCH, DELETE, OPTIONS`). Tests confirm local origins pass and external origins are blocked.

### 9. How did you keep Flutter CRUD safe from bad input and out-of-sync state?
`EmployeeFormDialog` validates client-side, disables controls while saving to block double submits, and renders Laravel's `422` field errors inline without clearing the form. On `POST`/`PUT`, the controller replaces local state with the server's returned record rather than computing tenure locally. On `DELETE 404`, it cleans up the stale local entry so the UI stays consistent.

### 10. What would you add next if this were going to production?
Authentication/RBAC (e.g., Laravel Sanctum), soft deletes with audit history, server-side pagination/search/filtering for thousands of rows, department filter/dropdown options from the backend, HTTPS with tightened production CORS origins, and CI workflows running PHPUnit, Pint, `flutter analyze`, and `flutter test` on every pull request.
