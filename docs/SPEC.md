# Employee Management App — Specification ("Tenure Ledger" — Five-Year Line + Org Auth)

> **Status:** Draft update — **organisation login (Laravel Sanctum)** added, awaiting approval before writing any auth code.  
> **Way of working:** Specification-driven. Any future change that differs from this document will update `docs/SPEC.md` first and be called out explicitly before code changes are made.

---

## 1. Goal

Build a clean, simple, interview-ready full-stack **Employee Management** application using a **Laravel (PHP)** REST API with **SQLite** and a **Flutter** frontend targeting **Chrome (web)** and **Android**.

The core purpose is to display employees and clearly highlight **active employees with strictly more than 5 years of tenure**, while keeping all tenure and highlight rules exclusively in the backend so every piece of code is easy to read, verify, and explain in an interview.

---

## 2. Installed Environment & Target Versions

Checked on the development machine prior to drafting this specification:

| Tool | Detected Status | Notes |
| --- | --- | --- |
| **Flutter** | `3.41.5` (`stable`, Dart `3.11.3`) | Installed at `C:\Flutter\flutter\bin` (read from cached `flutter.version.json`; `flutter --version` hung in the sandbox and will be verified outside or directly during Phase (c)) |
| **Chrome** | Installed | `C:\Program Files\Google\Chrome\Application\chrome.exe` |
| **Android SDK** | Installed | `D:\Android\sdk` (JDK 17 and `sqlite3.exe` available) |
| **Git** | `2.51.0.windows.1` | Workspace does not have a `.git` repository initialized yet |
| **Node.js** | `v22.19.0` | Installed (not required for core app) |
| **Composer** | Wrapper present | `C:\ProgramData\ComposerSetup\bin\composer.bat` (delegates to `php`) |
| **PHP** | **Not found** | `PATH` contains a stale entry `C:\wamp64\bin\php\php8.2.26`, but `C:\wamp64` does not exist on disk |

### Target Framework Versions
- **Laravel:** **13.x** (current stable major release, released March 2026; requires **PHP 8.3–8.5**).
  - *Fallback:* If PHP 8.2 is installed instead, we will use **Laravel 12.x** (requires PHP 8.2–8.5) and update this spec first.
- **Required PHP extensions:** `pdo_sqlite`, `sqlite3`, `mbstring`, `openssl`, `curl`, `xml`, `ctype`, `fileinfo`, `tokenizer`, `json`.
- **Flutter:** **3.41.5** (stable) / Dart **3.11.3**.
- **Flutter packages (minimal):** `http` for networking, `shared_preferences` for persisting the auth token across Chrome refreshes and Android restarts (`flutter_test` for tests). Fonts (`Bricolage Grotesque` and `IBM Plex Mono`, OFL 1.1) are bundled locally in `mobile/assets/fonts/` and declared in `pubspec.yaml`.
- **Backend packages:** Laravel **13.x** + **Laravel Sanctum** for stateless Bearer token authentication.

---

## 3. Repository Structure

Single repository with clear separation:

```text
/
├── backend/              # Laravel REST API (SQLite)
├── mobile/               # Flutter app (Chrome & Android)
├── docs/
│   ├── SPEC.md           # This specification
│   ├── INTERVIEW_NOTES.md# Request flow, file map, decisions, 10 interview Q&As
│   └── screenshots/      # App screenshots (desktop, phone/360px, filtered states)
├── README.md             # Setup, run, test, sample API JSON, screenshots, AI usage
└── .gitignore            # Excludes .env, vendor, SQLite DB if untracked/local, build outputs
```

*Note on `.gitignore` and SQLite:* `backend/.env`, `backend/vendor/`, `backend/database/*.sqlite`, `mobile/build/`, `.dart_tool/`, and IDE/OS artifacts will be excluded so reviewers create a fresh database via migrations + seeding (exact commands documented in `README.md`).

---

## 4. Scope

### In Scope
- Multi-organisation authentication using **Laravel Sanctum** Bearer tokens (`organisations` table, `users` and `employees` scoped to an organisation, rate-limited `POST /api/login`, `POST /api/logout`).
- SQLite database (`database/database.sqlite`).
- `organisations` & `employees` migrations, `Organisation` & `Employee` models, factories, seeders (1 demo organisation, 1 demo admin user, and the 15 relative-date sample employees assigned to the demo organisation), `AuthController`, `EmployeeController`, Form Requests, and `EmployeeResource`.
- Full CRUD REST API endpoints protected by `auth:sanctum` and scoped to the logged-in user's organisation.
- CORS configured for local Flutter Web (`localhost` / `127.0.0.1` on any dev port) for `GET`, `POST`, `PUT`, `PATCH`, `DELETE`, `OPTIONS` (including `Authorization` header via `allowed_headers: ['*']`).
- Laravel feature tests covering auth (login, invalid details, rate limiting, logout, no token, cross-org isolation) plus all existing CRUD/edge-case/CORS/seeder tests.
- Flutter login screen matching the attached green/black/white Swiss design (no sign-up, no forgot password), persisted token across refresh/restart, logout action, and automatic return to login on `401`.
- Existing Flutter "Five-Year Line" employee list, initials avatars, details bottom sheet, Add/Edit/Delete dialogs, auto-capitalization, strong email & duplicate validation, and states preserved intact.
- Flutter unit & widget tests covering auth flows plus all existing list/CRUD/validation tests.

### Out of Scope
- Self-service sign-up / registration.
- Forgot password / password reset emails.
- Role-based permissions / multi-admin management UI.
- Server-side pagination, sorting controls, or server-side search/filtering.
- Deployment, Docker, CI/CD pipelines.

---

## 5. Data Model

### Table: `organisations`

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | `integer` | Primary key, auto-increment | Laravel `$table->id()` |
| `name` | `string` | Not null | Display name (e.g., `Demo Organisation`) |
| `code` | `string` | Unique, not null | Lowercase slug used at login (e.g., `demo-org`) |
| `created_at` | `timestamp` | Nullable | Laravel `$table->timestamps()` |
| `updated_at` | `timestamp` | Nullable | Laravel `$table->timestamps()` |

### Table: `users` (updated)
Adds `organisation_id` foreign key (`constrained('organisations')->cascadeOnDelete()`, not null) so every user belongs to exactly one organisation. Uses Sanctum's `HasApiTokens` trait. Existing rows (if any) are backfilled to `demo-org` during migration.

### Table: `personal_access_tokens`
Created by Laravel Sanctum to store hashed Bearer tokens linked to `users`.

### Table: `employees` (updated)

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | `integer` | Primary key, auto-increment | Laravel `$table->id()` |
| `organisation_id` | `integer` | FK -> `organisations.id` (`cascadeOnDelete`), not null | Tenant owner; backfilled to `demo-org` for any existing local rows |
| `name` | `string` | Not null | Full display name |
| `email` | `string` | Unique per organisation (`unique(['organisation_id', 'email'])`), not null | Scoped uniqueness prevents leaking employee emails across organisations |
| `designation` | `string` | Not null | Job title (e.g., `Staff Backend Engineer`) |
| `department` | `string` | Not null | Team/department (e.g., `Engineering`) |
| `joining_date` | `date` | Not null | Stored as `YYYY-MM-DD`; cast to `date` in Eloquent |
| `is_active` | `boolean` | Default `true`, not null | Cast to `boolean` in Eloquent so JSON always returns `true`/`false`, never `1`/`0` |
| `created_at` | `timestamp` | Nullable | Laravel `$table->timestamps()` |
| `updated_at` | `timestamp` | Nullable | Laravel `$table->timestamps()` |

### Relationships
- `Organisation` `hasMany(User::class)` and `hasMany(Employee::class)`.
- `User` `belongsTo(Organisation::class)`.
- `Employee` `belongsTo(Organisation::class)`.

### Ordering
`GET /api/employees` returns employees ordered by `joining_date ASC, name ASC` (oldest joining date first, deterministic tie-breaker). This places everyone with tenure longer than 5 years above the five-year divider line and everyone else below it.

### Five-Year Cutoff Metadata
`GET /api/employees` also includes `meta.five_year_cutoff` (`YYYY-MM-DD`), computed on the backend via `Carbon::today()->subYears(5)->toDateString()` — the exact same threshold used by `Employee::isHighlighted()`. Flutter uses this date to label the black divider band (`▲ MORE THAN 5 YEARS` / `25 DEC 2021`) and split rows above (`joining_date < five_year_cutoff`, regardless of active status) vs. below (`joining_date >= five_year_cutoff`), while green row fill is driven **exclusively** by `is_highlighted == true`.

---

## 6. Business Rules

All calculations happen **exclusively in the backend** inside small, readable helper methods on the `Employee` model, exposed via `EmployeeResource`. **Flutter never computes tenure or highlight status.**

### Reference Date
- `today` = `Carbon::today()` (date-only, `00:00:00` in the application timezone — default `UTC`).
- `joiningDate` = `$this->joining_date->copy()->startOfDay()`.
- Comparing start-of-day dates guarantees the time of day never affects boundary outcomes.

### Rule 1: Highlight (`is_highlighted`)
```text
is_highlighted = is_active AND (joining_date < today - 5 years)
```
Implemented with Carbon as:
```php
$this->is_active && $joiningDate->lt($today->copy()->subYears(5))
```
Key consequences:
- **Strictly more than 5 years:** Joining **exactly 5 years ago today** is **NOT** highlighted (`joining_date == today - 5 years`).
- **5 years + 1 day ago** (active) **IS** highlighted.
- **5 years - 1 day ago** (active) is **NOT** highlighted.
- **Inactive employees are never highlighted**, regardless of how many years they served.

### Rule 2: Calendar Tenure (`tenure_years`, `tenure_months`)
Calculated from calendar dates — **never** by dividing days by 365:
```php
if ($joiningDate->gt($today)) {
    return ['years' => 0, 'months' => 0]; // defensive clamp for future dates
}
$diff = $joiningDate->diff($today);
return ['years' => $diff->y, 'months' => $diff->m];
```
Key consequences:
- Correctly accounts for leap years (366 days) and varying month lengths (28/29/30/31 days).
- An employee hired **5 years + 1 day ago** and an employee hired **exactly 5 years ago** both display `5y 0m`, yet only the first has `is_highlighted: true` because the highlight check uses the exact calendar date (`<`), not `tenure_years >= 5`.

### Rule 3: Leap-Day Boundary (`Feb 29`)
- If `joining_date` is `2020-02-29`:
  - On `2025-02-28`: `today->subYears(5)` is `2020-02-28`, so `2020-02-29 < 2020-02-28` is `false` (tenure `4y 11m`).
  - On `2025-03-01`: `today->subYears(5)` is `2020-03-01`, so `2020-02-29 < 2020-03-01` is `true` (tenure `5y 0m`).
- On a leap day `today = 2028-02-29`: `today->subYears(5)` resolves to `2023-03-01`, so someone hired on `2023-02-28` (5 years + 1 day earlier) is correctly highlighted (`true`).

### Rule 4: Frontend Display-Only Derivation
- Header KPI counts come purely from counting API records:
  - `Total` = `employees.length`
  - `Active` = count where `is_active == true`
  - `5+ Year Veterans` = count where `is_highlighted == true`
- Horizontal timeline fill uses only `tenure_years` and `tenure_months` (and `is_highlighted` for color and a tiny visual nudge past the 5-year marker when `is_highlighted == true` and `tenure_years == 5 && tenure_months == 0`). Flutter never calls `DateTime.now()`.

---

## 7. API Contract

### Authentication Endpoints (Laravel Sanctum)

| Method | Endpoint | Auth | Rate Limit | Success | Description |
| --- | --- | --- | --- | --- | --- |
| `POST` | `/api/login` | Public | `5` attempts / min (keyed by org code + email + IP) | `200 OK` | Verifies `organisation_code`, `email`, and `password`; issues Bearer token |
| `POST` | `/api/logout` | `auth:sanctum` | — | `204 No Content` | Revokes the caller's current access token |

- **`POST /api/login` Request Body:**
  - `organisation_code`: `required | string | max:64` (trimmed & lowercased)
  - `email`: `required | email | max:255` (trimmed & lowercased)
  - `password`: `required | string`
- **`POST /api/login` Success (`200 OK`):**
  ```json
  {
    "token": "<sanctum-plain-text-token>",
    "user": { "id": 1, "name": "Demo Admin", "email": "admin@demo.example" },
    "organisation": { "id": 1, "name": "Demo Organisation", "code": "demo-org" }
  }
  ```
- **`POST /api/login` Failure (`401 Unauthorized`):** Always returns **one general error message** regardless of whether the organisation code, email, or password was wrong (prevents account/org enumeration):
  ```json
  { "message": "Invalid login details." }
  ```
- **Rate limit exceeded (`429 Too Many Requests`):** Standard Laravel JSON throttle response.

### Employee Endpoints (All require `Authorization: Bearer <token>`)

RESTful endpoints registered inside `Route::middleware('auth:sanctum')` (`Route::apiResource('employees', EmployeeController::class)`):

| Method | Endpoint | Success | Description |
| --- | --- | --- | --- |
| `GET` | `/api/employees` | `200 OK` | List only the logged-in organisation's employees ordered by `joining_date ASC, name ASC` (`{ "data": [...], "meta": { "five_year_cutoff": "YYYY-MM-DD" } }`) |
| `GET` | `/api/employees/{employee}` | `200 OK` | Fetch a single employee in the caller's org (`404` if missing or belongs to another org) |
| `POST` | `/api/employees` | `201 Created` | Validate & create employee inside the caller's org (`organisation_id` always set server-side) |
| `PUT` / `PATCH` | `/api/employees/{employee}` | `200 OK` | Validate & update employee in the caller's org (`404` if missing or belongs to another org) |
| `DELETE` | `/api/employees/{employee}` | `204 No Content` | Delete employee in the caller's org (`404` if missing or belongs to another org) |

- **Tenant isolation:** Cross-organisation `show`/`update`/`destroy` requests return **`404 Not Found`** (not `403`) so employee IDs cannot be probed across organisations. Any client-supplied `organisation_id` is ignored because it is excluded from `$fillable` and validated input.
- **Unauthenticated access:** Any missing, malformed, or revoked Bearer token returns `401 Unauthorized`.
- **Content-Type:** `application/json` (clients send `Accept: application/json`, `Authorization: Bearer <token>`, and `Content-Type: application/json` on mutations).
- **Response Envelope:** Standard Laravel API Resource `{ "data": ..., "meta": { "five_year_cutoff": "YYYY-MM-DD" } }` on `GET /api/employees` (single-record responses return `{ "data": {...} }`).

### Request Body & Validation Rules (`POST`, `PUT`, `PATCH`)

Handled by `StoreEmployeeRequest` and `UpdateEmployeeRequest`. On `PATCH`, rules use `sometimes` so partial updates work cleanly; on `POST` and `PUT`, all six fields are required.

| Field | Create (`POST`) / Replace (`PUT`) | Notes |
| --- | --- | --- |
| `name` | `required \| string \| max:120` | Trimmed on input |
| `email` | `required \| email:rfc \| regex \| max:255 \| unique:employees,email (scoped to organisation_id)` | Lowercased & trimmed; alphabetic TLD >= 2 chars; on update ignores current employee's `id` |
| `designation` | `required \| string \| max:120` | Trimmed on input |
| `department` | `required \| string \| max:120` | Trimmed on input |
| `joining_date` | `required \| date_format:Y-m-d \| before_or_equal:today` | Uses `Carbon::today()->toDateString()` so frozen tests work |
| `is_active` | `required \| boolean` | Accepts JSON booleans `true`/`false` |

- **Mass-assignment & business-rule safety:** `$fillable` contains only those 6 columns (`organisation_id` is assigned via the relationship), and the controller passes only `$request->validated()`. Any client-supplied `organisation_id`, `tenure_years`, `tenure_months`, or `is_highlighted` fields are ignored.
- **Validation failure:** `422 Unprocessable Entity` with Laravel JSON `{ "message": "...", "errors": { "field": ["..."] } }`.

#### Sample `GET /api/employees` Response (illustrative, assuming `today = 2026-12-25`)
```json
{
  "data": [
    {
      "id": 3,
      "name": "Meera Kulkarni",
      "email": "meera.kulkarni@tenureledger.example",
      "designation": "Director of Finance",
      "department": "Finance",
      "joining_date": "2018-12-25",
      "is_active": true,
      "tenure_years": 8,
      "tenure_months": 0,
      "is_highlighted": true,
      "created_at": "2026-12-25T05:00:00.000000Z",
      "updated_at": "2026-12-25T05:00:00.000000Z"
    },
    {
      "id": 7,
      "name": "Daniel Cho",
      "email": "daniel.cho@tenureledger.example",
      "designation": "Senior Product Manager",
      "department": "Product",
      "joining_date": "2021-12-25",
      "is_active": true,
      "tenure_years": 5,
      "tenure_months": 0,
      "is_highlighted": false,
      "created_at": "2026-12-25T05:00:00.000000Z",
      "updated_at": "2026-12-25T05:00:00.000000Z"
    }
  ]
}
```

#### Field Definitions
| Field | Type | Source |
| --- | --- | --- |
| `id` | `int` | DB column |
| `name` | `string` | DB column |
| `email` | `string` | DB column |
| `designation` | `string` | DB column |
| `department` | `string` | DB column |
| `joining_date` | `string` (`YYYY-MM-DD`) | DB column formatted |
| `is_active` | `bool` | DB column cast to boolean |
| `tenure_years` | `int` (`>= 0`) | Computed from dates in backend |
| `tenure_months` | `int` (`0..11`) | Computed from dates in backend |
| `is_highlighted` | `bool` | Computed from `is_active` + date rule in backend |
| `created_at` | `string` (ISO 8601 UTC) | DB timestamp |
| `updated_at` | `string` (ISO 8601 UTC) | DB timestamp |

#### Empty & Error Responses
- Empty `employees` table: `200 OK` with `{ "data": [] }`.
- Missing employee on `GET`/`PUT`/`PATCH`/`DELETE`: `404 Not Found` JSON.
- Validation error on `POST`/`PUT`/`PATCH`: `422 Unprocessable Entity` JSON with field-level `errors`.
- Unknown API route: `404 Not Found` JSON.
- Unhandled server error: `500 Internal Server Error` JSON (with `APP_DEBUG=false` safe messaging; Flutter always displays a friendly message regardless of response body).

#### CORS (`backend/config/cors.php`)
- Paths: `['api/*']`
- Allowed methods: `['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS']`
- Allowed origins patterns: `['#^http://(localhost|127\.0\.0\.1)(:\d+)?$#']` (covers Flutter Chrome dev servers running on random localhost ports without opening wildcard `*`).
- Allowed headers: `['*']`

---

## 8. Seed Data (Demo Organisation, Admin & 15 Employees)

### Demo Organisation & Admin (`OrganisationSeeder` / `DatabaseSeeder`)
- **Organisation:** `name`: `Demo Organisation`, `code`: `demo-org` (idempotent via `updateOrCreate(['code' => 'demo-org'], ...)`).
- **Admin User:** `name`: `Demo Admin`, `email`: `admin@demo.example`, `password`: `password` *(demo-only local seed credentials, hashed in DB, linked to `demo-org`)* via `updateOrCreate`.

### Sample Employees (`EmployeeSeeder` — 15 Employees, Relative Dates)
`EmployeeSeeder` creates 15 realistic employees belonging to `demo-org` relative to `Carbon::today()`, using `updateOrCreate(['organisation_id' => $org->id, 'email' => ...], [...])` so re-running the seeder is idempotent. Month arithmetic uses `subMonthsNoOverflow()` / `subMonthNoOverflow()` so month-end dates never spill forward.

| # | Name | Designation | Department | `joining_date` (relative to `today`) | Active | Expected Tenure | Expected Highlight | Purpose |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Ananya Deshmukh | VP of Engineering | Engineering | `subYears(11)->subMonthsNoOverflow(4)` | Yes | `11y 4m` | **true** | Caps timeline (> 10y) |
| 2 | David Okafor | Principal Architect | Engineering | `subYears(9)` | **No** | `9y 0m` | false | **Required: inactive 9 years** |
| 3 | Meera Kulkarni | Director of Finance | Finance | `subYears(8)` | Yes | `8y 0m` | **true** | **Required: active 8 years** |
| 4 | Rohan Patel | Senior Operations Manager | Operations | `subYears(6)->subMonthsNoOverflow(5)` | **No** | `6y 5m` | false | Inactive veteran-duration check |
| 5 | Tomasz Kowalski | Staff Backend Engineer | Engineering | `subYears(6)->subMonthsNoOverflow(3)` | Yes | `6y 3m` | **true** | Matches example format (`6y 3m`) |
| 6 | Priya Nair | Product Design Lead | Design | `subYears(5)->subDay()` | Yes | `5y 0m` | **true** | **Required: active 5y + 1 day** |
| 7 | Daniel Cho | Senior Product Manager | Product | `subYears(5)` | Yes | `5y 0m` | false | **Required: active exactly 5y** |
| 8 | Sara Al-Mansoor | Customer Success Lead | Customer Success | `subYears(5)->addDay()` | Yes | `4y 11m` | false | **Required: active 5y - 1 day** |
| 9 | Claire Bennett | People Partner | People | `subYears(3)->subMonthsNoOverflow(8)` | Yes | `3y 8m` | false | Mid-tenure active |
| 10 | Arjun Menon | Senior Mobile Engineer | Engineering | `subYears(2)->subMonthsNoOverflow(10)` | **No** | `2y 10m` | false | Inactive mid-tenure |
| 11 | Sofia Alvarez | Account Executive | Sales | `subYears(2)->subMonthsNoOverflow(2)` | Yes | `2y 2m` | false | Early-mid tenure |
| 12 | Kenji Takahashi | QA Automation Engineer | Engineering | `subYears(1)->subMonthsNoOverflow(5)` | Yes | `1y 5m` | false | Over 1 year active |
| 13 | Hannah Brooks | Financial Analyst | Finance | `subMonthsNoOverflow(11)` | **No** | `0y 11m` | false | Inactive < 1 year |
| 14 | Nikhil Verma | UX Researcher | Design | `subMonthsNoOverflow(7)` | Yes | `0y 7m` | false | Sub-year active |
| 15 | Lina Morales | Junior Frontend Engineer | Engineering | `subMonthNoOverflow()` | Yes | `0y 1m` | false | **Required: joined last month** |

**Resulting header counts:** Total: `15` · Active: `11` · 5+ Year Veterans: `4` (Inactive: `4`).

An `EmployeeFactory` is also included for clean, concise test setup (with an `inactive()` state helper).

---

## 9. UI Design: "Five-Year Line" Editorial Ledger

A stark, high-contrast Swiss ledger aesthetic on pure white paper — bold display headline, monospace metadata, full-bleed flat rows, and an unmistakable black **five-year divider line**.

### Color Palette
| Token | Hex | Usage |
| --- | --- | --- |
| Canvas / Row Surface | `#FFFFFF` | Page canvas and non-highlighted rows |
| Primary Ink | `#111111` | Headline, names, search underline, active tab underline, `+` button border, five-year divider band |
| Muted Year Ink | `#5C5C5C` | Joining year on non-highlighted rows, inactive names, unselected tabs |
| Secondary Ink | `#444444` | Monospace designation & meta copy on white rows |
| Row Hairline | `#E5E5E5` | `1px` bottom border between white rows |
| Green Row Hairline | `#3B9466` | Subtle divider between consecutive green rows |
| **Veteran Fill** | `#0F7A43` | **Solid row fill ONLY when API returns `is_highlighted == true` (plus the headline count `<veterans> of <total>` and veteran details tenure box)** |
| Veteran Subtitle | `#E7F6ED` | Crisp light mint monospace text inside green rows |
| Destructive | `#B42318` | Delete confirmation & form validation errors only |

**Strict green rule:** A row is filled green (`#0F7A43`) **only** when the API returns `is_highlighted == true`. Employees with tenure longer than 5 years who are **inactive** still appear **above** the five-year line (because of their joining date), but stay on a **white** row with `· Inactive`.

### Typography
- **Bricolage Grotesque** (bundled TTFs: 400, 600, 700, 800): Hero headline (`4 of 15 have crossed the five-year line.`), 4-digit joining year column (`2015`), employee names, modal headings, tenure readout in details sheet.
- **IBM Plex Mono** (bundled TTFs: 400, 500, 600, 700): `TENURE LEDGER` eyebrow, search field, uppercase tab labels (`ALL 15`, `VETERANS 4`, `ACTIVE 11`, `INACTIVE 4`), designations & suffixes (`· Inactive`, `· exactly 5 years`, `· 8 months to go`), right-side tenure (`11y 4m`), and the black five-year divider band (`▲ MORE THAN 5 YEARS` / `25 DEC 2021`).

### Layout & Components
1. **Login Screen (`LoginScreen`) — matching attached Swiss green/black/white design**
   - Top solid `#0F7A43` band: `TENURE LEDGER` eyebrow (`IBM Plex Mono`, white) + large headline **`Sign in to your organisation.`** (`Bricolage Grotesque` ExtraBold, white).
   - Full-width `#111111` black strip: **`EVERY YEAR OF SERVICE, ON RECORD`** (`IBM Plex Mono`, uppercase, white).
   - Clean `#FFFFFF` form body (centered `maxWidth: 480px` framed column on desktop):
     - `ORGANISATION CODE` (underline-only field, hint `demo-org`, required).
     - `WORK EMAIL` (underline-only field, hint `admin@demo.example`, required + email check).
     - `PASSWORD` (underline-only obscured field, hint `••••••••`, required).
     - Inline error banner on failed login (`"Invalid login details."`), rate limit (`429`), or network error.
     - Full-width sharp black **`Sign in →`** button (`#111111`, height `52px`, inline loading spinner and disabled inputs while submitting).
     - **No** sign-up link and **no** forgot-password link.
2. **Header (`LedgerHeader`)**
   - Top row: `TENURE LEDGER` (left, `IBM Plex Mono`) + compact `LOG OUT` button + sharp square outlined `+` button (`42×42`, `1.5px` `#111111`, `Key('add_employee_button')`, right).
   - Headline: **`<veterans> of <total>`** (in `#0F7A43`) **`have crossed the five-year line.`** (in `#111111`). Computed strictly from live API records.
3. **Search & Tabs (`FilterToolbar`)**
   - Underline-only `Search by name` field (`1.5px` bottom `#111111` border, clear `×` button when typing).
   - Uppercase tab row with live counts (`ALL N`, `VETERANS N`, `ACTIVE N`, `INACTIVE N`), selected tab rendered bold with a crisp bottom `#111111` indicator bar. Uses `Wrap` so zero overflow at `360px`.
4. **Full-Bleed Rows (`EmployeeCard`) — Oldest First**
   - Sorted by `joining_date ASC, name ASC` (oldest first).
   - Sharp `0px` corners, flat (no drop shadow), hairline divider.
   - Left column: crisp `44×44` **initials avatar** square matching the details sheet (white border on green rows, ink/muted border on white rows).
   - Middle flexible column: bold employee name + monospace subtitle:
     - Inactive: `<designation> · Inactive`
     - Exact 5 years (`joining_date == five_year_cutoff`): `<designation> · exactly 5 years`
     - Active, `1..12` months remaining to 5y: `<designation> · <N> month(s) to go`
     - Other active: `<designation>`
   - Right column: monospace `"{tenure_years}y {tenure_months}m"`.
   - Solid `#0F7A43` green fill with white text **ONLY** when `is_highlighted == true`.
   - Tapping any row opens `EmployeeDetailsSheet`.
5. **Black Five-Year Divider Band (`FiveYearDivider`)**
   - Full-width `#111111` band separating employees with `joining_date < five_year_cutoff` (above) from `joining_date >= five_year_cutoff` (below).
   - Left label: vector triangle + `MORE THAN 5 YEARS`.
   - Right label: formatted cutoff date (e.g., `25 DEC 2021`).
6. **Details Bottom Sheet (`EmployeeDetailsSheet`)**
   - Opens on row tap; retains full details (`initials`, `name`, `designation · department`, status / `5+ Year Veteran` badge, large tenure box `"with the organisation"`, `Email` / `Joined` / `Status` rows, and `Edit` / `Delete` buttons) styled in the crisp sharp-edged Bricolage Grotesque + IBM Plex Mono aesthetic.
7. **Add / Edit Form (`EmployeeFormDialog`) & Delete Confirmation**
   - Preserves auto-capitalization formatter, strong email validation, case-insensitive duplicate blocking, required `*` markers, date picker, and server `422` inline error handling.
8. **Session Persistence, Logout & `401` Handling**
   - Token (plus org `name`/`code`) is stored via `shared_preferences` so refreshing Chrome or restarting Android keeps the user signed in.
   - Logout calls `POST /api/logout`, clears stored token and loaded employees, and returns to `LoginScreen`.
   - Any `401 Unauthorized` response from an employee endpoint clears the stored token, clears in-memory employee data, shows `"Your session expired. Please sign in again."`, and returns to `LoginScreen`.
9. **Responsive Container & States**
   - Full-bleed edge-to-edge on phone (`360px+`); centered `maxWidth: 960px` column on wide desktop screens with generous breathing room and subtle outer border so rows stay effortlessly scannable.
   - Preserves pull-to-refresh (`RefreshIndicator`), loading, empty, filtered-empty (`Clear filters`), and error (`Retry`) states.

---

## 10. Flutter Architecture & Configuration

```text
mobile/lib/
├── main.dart                         # App entry, theme, Provider wiring
├── theme/
│   └── ledger_theme.dart             # Colors, typography, ThemeData tokens
├── models/
│   ├── auth_session.dart             # Token + user + organisation returned by /api/login
│   ├── employee.dart                 # Immutable model + fromJson + initials/labels helpers
│   └── employee_payload.dart         # Form input payload (6 editable fields only) + toJson
├── services/
│   ├── auth_storage.dart             # Persists token & org metadata via shared_preferences
│   └── employee_api_service.dart     # http login/logout + Bearer-authenticated CRUD + 401/422 handling
├── controllers/
│   ├── auth_controller.dart          # ChangeNotifier: restoreSession, login, logout, handleUnauthorized
│   └── employee_controller.dart      # ChangeNotifier: CRUD, loading/error/data, search, filter, KPIs
├── screens/
│   ├── login_screen.dart             # Organisation sign-in screen (green/black/white design)
│   └── employee_list_screen.dart     # Ledger layout, five-year line, state switching, dialogs
└── widgets/
    ├── ledger_header.dart            # Eyebrow, LOG OUT, + button, five-year line headline
    ├── filter_toolbar.dart           # Underline search + ALL/VETERANS/ACTIVE/INACTIVE tabs
    ├── five_year_divider.dart        # Black divider band with vector triangle + cutoff date
    ├── employee_card.dart            # Full-bleed flat row with initials avatar & green veteran fill
    ├── employee_details_sheet.dart   # Modal bottom sheet with Edit / Delete actions
    ├── employee_form_dialog.dart     # Reusable Add/Edit form with auto-capitalize & validation
    └── state_views.dart              # Loading, empty, filtered-empty, error + Retry
```

### API Base URL (`--dart-define`)
- Constant in `EmployeeApiService` (or `main.dart`):
  ```dart
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );
  ```
- **Chrome / Web:** `flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000` (matches default).
- **Android Emulator:** `flutter run -d android --dart-define=API_BASE_URL=http://10.0.2.2:8000` (`10.0.2.2` maps to host loopback from inside the Android emulator; run Laravel with `--host=0.0.0.0 --port=8000` or verify loopback reachability).
- Android manifest will include `<uses-permission android:name="android.permission.INTERNET" />` and `android:usesCleartextTraffic="true"` on the debug/main configuration so local `http://10.0.2.2:8000` works smoothly during review.
- HTTP request uses a sensible timeout (e.g., `10 seconds`) so offline backends fail cleanly to the Retry state.

---

## 11. Edge Cases

| Edge Case | Expected Behavior |
| --- | --- |
| Active, exactly 5 years today (`joining_date == today - 5y`) | `tenure: 5y 0m`, `is_highlighted: false` (no green, no badge) |
| Active, 5 years + 1 day (`joining_date == today - 5y - 1d`) | `tenure: 5y 0m`, `is_highlighted: true` (green, badge, timeline bar crosses `5y` marker) |
| Active, 5 years - 1 day (`joining_date == today - 5y + 1d`) | `tenure: 4y 11m`, `is_highlighted: false` |
| Inactive, 9 years tenure | `tenure: 9y 0m`, `is_highlighted: false` (muted card, no green, no badge) |
| Active, joined last month | `tenure: 0y 1m`, `is_highlighted: false` |
| Leap-day joining date (`2020-02-29`) | Evaluated via `Carbon::today()->subYears(5)`: `false` on `2025-02-28`, `true` on `2025-03-01` |
| Leap-day `today` (`2028-02-29`) | `today->subYears(5)` = `2023-03-01`: `2023-02-28` -> `true` (5y + 1d) |
| Future joining date (defensive) | `tenure_years: 0`, `tenure_months: 0`, `is_highlighted: false` |
| Empty database | API returns `200 OK` `{ "data": [] }`; UI shows friendly empty view with Retry |
| Network error / timeout / HTTP 500 / malformed JSON | UI shows friendly error message with Retry; tapping Retry re-fetches |
| Re-running `db:seed` | Idempotent (`updateOrCreate` by `email`); still 15 employees |
| Long name / designation / department at `360px` | Wraps or ellipsizes cleanly with zero `RenderFlex overflow` |
| Single-word or extra-space name | Initials helper returns 1–2 uppercase chars safely (fallback `?` if empty) |
| Tenure > 10 years (e.g., `11y 4m`) | Text shows exact `11y 4m`; timeline fill clamps cleanly at `100%` |
| Search with leading/trailing spaces or mixed case | Trimmed, case-insensitive match combined with active filter chip |
| Random Chrome dev port | CORS regex allows any `http://localhost:<port>` or `http://127.0.0.1:<port>` |

---

## 12. Acceptance Criteria

- [ ] `/backend`, `/mobile`, `/docs`, `README.md`, and `.gitignore` follow the specified structure.
- [ ] Full CRUD (`GET` list/show, `POST`, `PUT`/`PATCH`, `DELETE`) implemented with Form Request validation, mass-assignment safety, and route model binding.
- [ ] Backend uses SQLite with zero external DB server setup required.
- [ ] `employees` migration, model, factory, seeder, controller, Form Requests, and API Resource are implemented cleanly.
- [ ] `GET /api/employees` returns all fields (`id`, `name`, `email`, `designation`, `department`, `joining_date`, `is_active`, `tenure_years`, `tenure_months`, `is_highlighted`, `created_at`, `updated_at`) with strict booleans for `is_active` and `is_highlighted`.
- [ ] Seeder populates 15 realistic relative-date employees including all 6 required edge cases and runs idempotently.
- [ ] All tenure and highlight calculations happen strictly in the backend using calendar dates (never `days / 365`); Flutter only displays API results (including after Add/Edit).
- [ ] CORS permits local Flutter Web origins on arbitrary localhost ports for all CRUD methods.
- [ ] All Laravel feature tests pass with a frozen clock (`Carbon::setTestNow`).
- [ ] Flutter uses `ChangeNotifier` + `http`, `--dart-define=API_BASE_URL`, full Add/Edit/Delete UI flows with validation & confirmation, and folders `models`, `services`, `controllers`, `screens`, `widgets` (plus `theme`).
- [ ] UI matches "Tenure Ledger": `#F6F3EC` background, `#14213D` ink, Space Grotesk + Inter fonts, white thin-bordered cards, `#E4F4E8` + `#1B7F4B` + `"5+ Year Veteran"` badge ONLY for highlighted employees, muted inactive cards, neutral status labels, horizontal tenure timeline with `5y` marker, header KPI figures, search + filter chips, 1/2/3-column responsive grid, subtle animations, friendly loading/empty/error + Retry states.
- [ ] Zero text/layout overflow at `360px` width.
- [ ] All Flutter widget tests pass and `flutter analyze` reports no issues.
- [ ] `README.md` includes overview, requirements, exact setup/run/test commands, Android `10.0.2.2` instructions, sample API JSON, screenshots in `docs/screenshots/`, and an accurate "How I used AI agents" section.
- [ ] `docs/INTERVIEW_NOTES.md` explains request flow, file responsibilities, key decisions, and 10 likely interview Q&As.
- [ ] Small, meaningful git commit created after each phase.

---

## 13. Test Plan

### A. Backend — Laravel Feature Tests (`php artisan test`)
All time-sensitive tests freeze the clock using `Carbon::setTestNow(Carbon::create(2026, 12, 25))` (and specific leap-year dates where noted). Existing `EmployeeApiTest` authenticates as an organisation user via `Sanctum::actingAs($user)`.

1. **Auth (`AuthApiTest`):**
   - Correct login (`organisation_code`, `email`, `password`) returns `200 OK`, Sanctum token, `user`, and `organisation`.
   - Wrong password, wrong email, wrong organisation code, and user belonging to a different organisation all return `401` with the **same** general `"Invalid login details."` message.
   - Rate limiting blocks repeated failed attempts with `429 Too Many Requests`.
   - `POST /api/logout` returns `204` and revokes the token so reusing it returns `401`.
   - Accessing any employee endpoint or `/api/logout` with **no token** (or invalid token) returns `401`.
   - Tenant isolation: org A cannot list, view (`404`), edit (`404`), or delete (`404`) org B's employee; org A `POST` ignores spoofed `organisation_id`; duplicate employee email is allowed across two different organisations and rejected (`422`) within the same organisation.
2. **Existing API, edge-case, CORS & seeder tests (`EmployeeApiTest`):** All 29 tests preserved and authenticated, with seeder checks verifying `demo-org`, `admin@demo.example`, and all 15 sample employees attached to `demo-org`.

### B. Frontend — Flutter Widget & Unit Tests (`flutter test`)
Uses a fake/mocked `EmployeeApiService` (or `http.testing.MockClient`) so tests run deterministically offline.

1. **Five-year line layout & row colors:** Sorted oldest-first by `joining_date`; employees strictly before `five_year_cutoff` (including inactive long-tenured employees) appear **above** the black `▲ MORE THAN 5 YEARS` divider labelled with formatted cutoff date (`25 DEC 2021`); employees on or after the cutoff appear **below**. Only rows with `is_highlighted == true` fill `#0F7A43` green; inactive long-tenured and exact-5y rows stay `#FFFFFF`.
2. **Headline & tab counts:** `<veterans> of <total> have crossed the five-year line.` and uppercase tab counts (`ALL N`, `VETERANS N`, `ACTIVE N`, `INACTIVE N`) reflect the full loaded dataset even while filtered.
3. **Details bottom sheet:** Tapping any row opens `EmployeeDetailsSheet` with full metadata (`Email`, `Joined`, `Status`, `with the organisation`, veteran badge when highlighted) and `Edit` / `Delete` actions.
4. **Search & filter tabs:** Filtering by `VETERANS`, `ACTIVE`, `INACTIVE`, and `ALL`, case-insensitive trimmed name search, and `"Clear filters"` from the filtered-empty view.
5. **Add / Edit / Delete flows:** Form auto-capitalization (`Bricolage Grotesque` / `IBM Plex Mono` UI), required checks on all fields, strong email + duplicate email checks, server `422` inline error handling, oldest-first placement after Add/Edit, and Cancel/Confirm Delete through the details sheet.
6. **States & narrow viewport (`360px`):** Loading, empty, error + working Retry, and scrolling at `360 x 800` with zero overflow exceptions.
7. **Model & service deserialization:** `Employee.fromJson` reads `tenure_years`, `tenure_months`, `is_highlighted` directly from JSON without recalculating, and `EmployeeApiService` captures optional `meta.five_year_cutoff` and attaches `Authorization: Bearer <token>`.
8. **Auth & login flows (`login_widget_test.dart`):** Login screen renders without sign-up/forgot-password links, validates all 3 fields, shows loading state, displays `"Invalid login details."` on `401`, persists token on success, restores session on restart, logs out via `POST /api/logout`, and returns to login screen on `401` from employee endpoints.

---

## 14. Delivery Phases

1. **Spec (current):** Write `docs/SPEC.md` and pause for approval.
2. **Phase (a) — Backend:** Initialize Git repo (if approved), scaffold `/backend` Laravel API, configure SQLite + CORS, add migration, `Employee` model, factory, seeder, controller, API Resource, and route. Run migrate + seed + live `GET /api/employees` smoke check. Explain & commit; wait for `"continue"`.
3. **Phase (b) — Backend tests:** Write and run Laravel feature tests with frozen dates. Explain & commit; wait for `"continue"`.
4. **Phase (c) — Flutter app:** Scaffold `/mobile` (Chrome & Android), bundle Space Grotesk + Inter fonts, implement "Tenure Ledger" UI, verify `flutter analyze` and run on Chrome (and Android check if emulator/device available). Explain & commit; wait for `"continue"`.
5. **Phase (d) — Flutter tests:** Write and run widget & unit tests. Explain & commit; wait for `"continue"`.
6. **Phase (e) — Docs & screenshots:** Capture real app screenshots in `docs/screenshots/`, write `README.md` and `docs/INTERVIEW_NOTES.md`, finalize `.gitignore`. Explain & commit.

---

## 15. Items to Confirm Before Phase (a)

1. **PHP setup:** PHP is currently not installed on disk (`C:\wamp64\bin\php\php8.2.26` is a stale `PATH` entry). Please confirm whether you will install **PHP 8.3+** (for **Laravel 13**, recommended), point to an existing PHP path I missed, or prefer **PHP 8.2 + Laravel 12**.
2. **Spec defaults:** Confirm you are happy with:
   - Standard Laravel API Resource envelope `{ "data": [ ... ] }`.
   - Default sort order `joining_date ASC, name ASC`.
   - Fixed `0–10y` horizontal timeline scale (`5y` marker centered at `50%`).
   - Bundled local font TTFs (`Space Grotesk`, `Inter`) for reliable offline/test rendering.
   - Keeping header KPI numbers in deep ink (`#14213D`) so green is strictly reserved for highlighted employee cards.
   - Initializing Git (`git init`) on the first commit after your approval.
