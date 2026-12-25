# Employee Management App — Specification ("Tenure Ledger" — Five-Year Line + Org Auth)

> **Status:** Implemented and verified against the current codebase (PHP `8.4.1+`, Laravel `13.x` + Sanctum, Flutter `3.41.x`, **45** seeded employees, **36/36** backend tests passing, **22/22** Flutter tests passing).  
> **Way of working:** Specification-driven. Any future change that differs from this document should update `docs/SPEC.md` first.

---

## 1. Goal

Build a clean, simple, interview-ready full-stack **Employee Management** application using a **Laravel (PHP)** REST API with **SQLite** and a **Flutter** frontend targeting **Chrome (web)** and **Android**.

The core purpose is to display employees scoped to an authenticated organisation and clearly highlight **active employees with strictly more than 5 years of tenure**, while keeping all tenure and highlight rules exclusively in the backend so every piece of code is easy to read, verify, and explain in an interview.

---

## 2. Environment & Framework Versions

| Tool | Version / Requirement | Notes |
| --- | --- | --- |
| **PHP** | **`8.4.1+`** (`"php": "^8.4.1"` in `backend/composer.json`) | Verified with PHP `8.4.29` |
| **Laravel** | **`13.x`** (`laravel/framework` `v13.49.0`) | Plus `laravel/sanctum` `v4.5.0`, PHPUnit `12.5.50`, Pint `1.33.0` |
| **Composer** | `2.x` | Lockfile synced for `"php": "^8.4.1"` |
| **Flutter / Dart** | **`3.41.5`** (`stable`) / Dart **`3.11.3`** | `http: ^1.7.0`, `shared_preferences: ^2.5.6` |
| **Fonts** | **Bricolage Grotesque** & **IBM Plex Mono** (OFL 1.1) | Static TTFs bundled offline in `mobile/assets/fonts/` |
| **Targets** | Google Chrome (Web) & Android (Emulator / USB device) | SQLite database requires no DB server |

**Required PHP extensions:** `pdo_sqlite`, `sqlite3`, `mbstring`, `openssl`, `curl`, `fileinfo`, `intl`, `zip`.

---

## 3. Repository Structure

```text
/
├── backend/              # Laravel 13 + Sanctum REST API (SQLite)
├── mobile/               # Flutter 3.41 app (Chrome & Android)
├── docs/
│   ├── SPEC.md           # This specification
│   ├── INTERVIEW_NOTES.md# Request flow, file map, decisions, 10 interview Q&As
│   └── screenshots/      # Four real Android phone captures (android-*.jpg)
├── README.md             # Demo login, screenshots, setup, API overview, AI usage
├── RUN_COMMANDS.md       # Quick copy-paste setup, run, USB phone & test commands
└── .gitignore            # Excludes .env, vendor, SQLite DB, build outputs
```

*Note on `.gitignore` and SQLite:* `backend/.env`, `backend/vendor/`, `backend/database/*.sqlite`, `mobile/build/`, `.dart_tool/`, and IDE/OS artifacts are excluded so reviewers create a fresh database via migrations and seeding.

---

## 4. Scope

### In Scope
- Multi-organisation authentication using **Laravel Sanctum** Bearer tokens (`organisations` table, `users` and `employees` scoped to an organisation, rate-limited `POST /api/login`, `POST /api/logout`).
- SQLite database (`database/database.sqlite`).
- Migrations (`organisations`, `employees`, `organisation_id` backfill & scoped unique index, `personal_access_tokens`), `Organisation` / `User` / `Employee` models, factories, seeders (`Demo Organisation`, `admin@demo.example`, and **45** relative-date sample employees), `AuthController`, `EmployeeController`, Form Requests, and `EmployeeResource`.
- Full CRUD REST API endpoints protected by `auth:sanctum` and scoped to the logged-in user's organisation.
- CORS configured for local Flutter Web (`localhost` / `127.0.0.1` on any dev port) for `GET`, `POST`, `PUT`, `PATCH`, `DELETE`, `OPTIONS`.
- Laravel feature tests covering login, field-specific `401` errors, rate limiting, logout, missing token, cross-org isolation, CRUD, weak email checks, leap-day boundaries, CORS, and idempotent seeding.
- Flutter **Login** screen (green/black/white Swiss design, no sign-up or forgot password), persisted session via `shared_preferences` (with in-memory fallback on storage error), logout button, and automatic return to login on `401`.
- Flutter **"Five-Year Line"** employee ledger with initials avatars, highlighted `Active` / `Inactive` row badges, black five-year divider band, search by name, status tabs (`ALL`, `VETERANS`, `ACTIVE`, `INACTIVE`), role & joining date range `FILTER` bottom sheet, details bottom sheet, and Add/Edit/Delete dialogs with auto-capitalization, strong email & duplicate validation.
- Flutter unit & widget tests covering models, API service, login/session flows, five-year line layout, filtering, CRUD + `422`, states, and `360px` overflow safety.

### Out of Scope
- Self-service sign-up / registration.
- Forgot password / password reset emails.
- Role-based permissions / multi-admin management UI.
- Server-side pagination, sorting controls, or server-side search/filtering.
- Deployment, Docker, and CI/CD pipelines.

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
Adds `organisation_id` foreign key (`constrained('organisations')->cascadeOnDelete()`, not null) so every user belongs to exactly one organisation. Uses Sanctum's `HasApiTokens` trait. Pre-existing rows (if any) are backfilled to `demo-org` during migration.

### Table: `personal_access_tokens`
Created by Laravel Sanctum to store hashed Bearer tokens linked to `users`.

### Table: `employees` (updated)

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | `integer` | Primary key, auto-increment | Laravel `$table->id()` |
| `organisation_id` | `integer` | FK -> `organisations.id` (`cascadeOnDelete`), not null | Tenant owner; backfilled to `demo-org` for any pre-existing local rows |
| `name` | `string` | Not null | Full display name |
| `email` | `string` | Unique per organisation (`unique(['organisation_id', 'email'])`), not null | Scoped uniqueness keeps organisations isolated |
| `designation` | `string` | Not null | Job title (e.g., `Staff Backend Engineer`) |
| `department` | `string` | Not null | Team/department (e.g., `Engineering`) |
| `joining_date` | `date` | Not null | Stored as `YYYY-MM-DD`; cast to `date` in Eloquent |
| `is_active` | `boolean` | Default `true`, not null | Cast to `boolean` so JSON always returns `true`/`false`, never `1`/`0` |
| `created_at` | `timestamp` | Nullable | Laravel `$table->timestamps()` |
| `updated_at` | `timestamp` | Nullable | Laravel `$table->timestamps()` |

### Relationships
- `Organisation` `hasMany(User::class)` and `hasMany(Employee::class)`.
- `User` `belongsTo(Organisation::class)`.
- `Employee` `belongsTo(Organisation::class)`.

### Ordering
`GET /api/employees` returns employees ordered by `joining_date ASC, name ASC` (oldest joining date first, deterministic tie-breaker). Flutter maintains the same sort after `POST`/`PUT`.

### Five-Year Cutoff Metadata
`GET /api/employees` returns `meta.five_year_cutoff` (`YYYY-MM-DD`), computed on the backend via `Carbon::today()->subYears(5)->toDateString()` — the exact threshold used by `Employee::isHighlighted()`. Flutter uses this date to label the black divider band (`MORE THAN 5 YEARS` / formatted uppercase date such as `25 DEC 2021`) and split rows above (`joining_date < five_year_cutoff`, regardless of active status) versus below (`joining_date >= five_year_cutoff`), while green row fill is controlled **exclusively** by `is_highlighted == true`. (`EmployeeController.fiveYearCutoff` falls back to `DateTime.now() - 5 years` only if a response omits `meta`.)

---

## 6. Business Rules

All tenure and highlight calculations happen **exclusively in the backend** inside helper methods on the `Employee` model, exposed via `EmployeeResource`. **Flutter never computes tenure or highlight status.**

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
- An employee hired **5 years + 1 day ago** and an employee hired **exactly 5 years ago** both display `5y 0m`, yet only the first has `is_highlighted: true` because highlighting compares exact calendar dates (`<`), not `tenure_years >= 5`.

### Rule 3: Leap-Day Boundary (`Feb 29`)
- If `joining_date` is `2020-02-29`:
  - On `2025-02-28`: `today->subYears(5)` is `2020-02-28`, so `2020-02-29 < 2020-02-28` is `false` (tenure `4y 11m`).
  - On `2025-03-01`: `today->subYears(5)` is `2020-03-01`, so `2020-02-29 < 2020-03-01` is `true` (tenure `5y 0m`).
- On a leap day `today = 2028-02-29`: `today->subYears(5)` resolves to `2023-03-01`, so someone hired on `2023-02-28` (5 years + 1 day earlier) is correctly highlighted (`true`).

### Rule 4: Frontend Display-Only Derivation
- Header and tab counts come purely from counting loaded API records:
  - `totalCount` = `employees.length`
  - `activeCount` = count where `isActive == true`
  - `veteranCount` = count where `isHighlighted == true`
  - `inactiveCount` = `totalCount - activeCount`
- Row subtitles derive only from backend fields (`tenureYears`, `tenureMonths`, `isActive`, `isHighlighted`, and `cutoffDate`):
  - Inactive: `<designation>` (with `Inactive` badge on the right)
  - Active, exact 5y (`!isHighlighted && joiningDate == cutoffDate`): `<designation> · exactly 5 years`
  - Active, `1..12` months remaining (`60 - (years * 12 + months)`): `<designation> · <N> month(s) to go`
  - Other active: `<designation>`

---

## 7. API Contract

### Authentication Endpoints (Laravel Sanctum)

| Method | Endpoint | Auth | Rate Limit | Success | Description |
| --- | --- | --- | --- | --- | --- |
| `POST` | `/api/login` | Public | `5` attempts / min (keyed by `orgCode\|email\|ip`) | `200 OK` | Verifies `organisation_code`, `email`, and `password`; issues Bearer token |
| `POST` | `/api/logout` | `auth:sanctum` | — | `204 No Content` | Revokes the caller's current access token |

- **`POST /api/login` Request Body (`LoginRequest`):**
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
- **`POST /api/login` Failure (`401 Unauthorized`):** Returns field-specific validation-style JSON so Flutter renders a single inline error under the matching input field (and hides the top banner whenever `fieldErrors` is non-empty):
  - Unknown organisation code: `errors.organisation_code` -> `"No organisation found with this code."`
  - Unknown email (or email belonging to another organisation): `errors.email` -> `"No account found with this email for this organisation."`
  - Wrong password: `errors.password` -> `"Incorrect password. Please try again."`
  ```json
  {
    "message": "No organisation found with this code.",
    "errors": {
      "organisation_code": ["No organisation found with this code."]
    }
  }
  ```
  *(Trade-off note: returning field-specific messages prioritizes clear reviewer UX; production systems concerned about account/organisation enumeration can replace them with one generic `401` message.)*
- **Rate limit exceeded (`429 Too Many Requests`):** Standard Laravel JSON throttle response (displayed in Flutter's top banner).

### Employee Endpoints (All require `Authorization: Bearer <token>`)

Registered inside `Route::middleware('auth:sanctum')` (`Route::apiResource('employees', EmployeeController::class)`):

| Method | Endpoint | Success | Description |
| --- | --- | --- | --- |
| `GET` | `/api/employees` | `200 OK` | List only the logged-in organisation's employees ordered by `joining_date ASC, name ASC` (`{ "data": [...], "meta": { "five_year_cutoff": "YYYY-MM-DD" } }`) |
| `GET` | `/api/employees/{employee}` | `200 OK` | Fetch a single employee in the caller's org (`404` if missing or belongs to another org) |
| `POST` | `/api/employees` | `201 Created` | Validate & create employee inside the caller's org (`organisation_id` always set via relationship) |
| `PUT` / `PATCH` | `/api/employees/{employee}` | `200 OK` | Validate & update employee in the caller's org (`404` if missing or belongs to another org) |
| `DELETE` | `/api/employees/{employee}` | `204 No Content` | Delete employee in the caller's org (`404` if missing or belongs to another org) |

- **Tenant isolation:** Cross-organisation `show`/`update`/`destroy` requests return **`404 Not Found`** (not `403`) so employee IDs cannot be probed across organisations. Any client-supplied `organisation_id` is ignored.
- **Unauthenticated access:** Missing, malformed, or revoked Bearer tokens return `401 Unauthorized`.
- **Content-Type:** `application/json` (`Accept: application/json`, `Authorization: Bearer <token>`, `Content-Type: application/json` on mutations).
- **Response Envelope:** `GET /api/employees` returns `{ "data": [...], "meta": { "five_year_cutoff": "YYYY-MM-DD" } }`. Single-record responses return `{ "data": {...} }`.

### Request Body & Validation Rules (`POST`, `PUT`, `PATCH`)

Handled by `StoreEmployeeRequest` and `UpdateEmployeeRequest`. On `PATCH`, rules use `sometimes` + `required` so partial updates work cleanly; on `POST` and `PUT`, all six fields are required.

| Field | Create (`POST`) / Replace (`PUT`) | Notes |
| --- | --- | --- |
| `name` | `required \| string \| max:120` | Trimmed on input |
| `email` | `required \| email:rfc \| max:255 \| regex \| unique (scoped to organisation_id)` | Lowercased & trimmed; rejects invalid local/domain labels and requires alphabetic TLD >= 2 chars; ignores self on update |
| `designation` | `required \| string \| max:120` | Trimmed on input |
| `department` | `required \| string \| max:120` | Trimmed on input |
| `joining_date` | `required \| date_format:Y-m-d \| before_or_equal:Carbon::today()->toDateString()` | Respects `Carbon::setTestNow()` in tests |
| `is_active` | `required \| boolean` | Accepts JSON booleans `true`/`false` |

- **Mass-assignment & business-rule safety:** `Employee::$fillable` contains only those 6 columns. Any client-supplied `id`, `organisation_id`, `tenure_years`, `tenure_months`, or `is_highlighted` fields are ignored.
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
  ],
  "meta": {
    "five_year_cutoff": "2021-12-25"
  }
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

#### CORS (`backend/config/cors.php`)
- Paths: `['api/*']`
- Allowed methods: `['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS']`
- Allowed origins patterns: `['#^http://(localhost|127\.0\.0\.1)(:\d+)?$#']` (permits random local Flutter Web dev ports without wildcard `*`).
- Allowed headers: `['*']`

---

## 8. Seed Data (Demo Organisation, Admin & 45 Employees)

### Demo Organisation & Admin (`OrganisationSeeder` / `DatabaseSeeder`)
- **Organisation:** `name`: `Demo Organisation`, `code`: `demo-org` (idempotent via `updateOrCreate`).
- **Admin User:** `name`: `Demo Admin`, `email`: `admin@demo.example`, `password`: `password` *(demo-only local seed credentials, hashed in DB, linked to `demo-org`)*.

### Sample Employees (`EmployeeSeeder` — 45 Employees, Relative Dates)
`EmployeeSeeder` creates **45** realistic employees belonging to `demo-org` relative to `Carbon::today()`, using `updateOrCreate(['email' => $employee['email']], $employee)` via `$organisation->employees()` so re-running the seeder is idempotent. Month arithmetic uses `subMonthsNoOverflow()` / `subMonthNoOverflow()` so month-end dates never spill forward.

#### Required Boundary Employees (6 of the 45)
| Name | Designation | Department | `joining_date` (relative to `today`) | Active | Expected Tenure | Expected Highlight | Purpose |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Meera Kulkarni | Director of Finance | Finance | `subYears(8)` | Yes | `8y 0m` | **true** | Active 8 years |
| Priya Nair | Product Design Lead | Design | `subYears(5)->subDay()` | Yes | `5y 0m` | **true** | Active 5 years + 1 day |
| Daniel Cho | Senior Product Manager | Product | `subYears(5)` | Yes | `5y 0m` | false | Active exactly 5 years |
| Sara Al-Mansoor | Customer Success Lead | Customer Success | `subYears(5)->addDay()` | Yes | `4y 11m` | false | Active 5 years - 1 day |
| David Okafor | Principal Architect | Engineering | `subYears(9)` | **No** | `9y 0m` | false | Inactive 9 years |
| Lina Morales | Junior Frontend Engineer | Engineering | `subMonthNoOverflow()` | Yes | `0y 1m` | false | Joined last month |

#### Remaining Seeded Cohort (39 of the 45)
The seeder also populates 39 additional employees spanning **12 years 8 months** (`Rajesh Iyer`, CTO, active) down to **4 months** (`Omar Farooq`, Associate QA Engineer, active) across 12 departments: Engineering, Sales, Finance, Design, Product, People, Operations, Customer Success, Security, Data, Marketing, and Legal.

**Resulting counts on a fresh `php artisan migrate --seed`:**
- **Total:** `45`
- **Active:** `33`
- **Inactive:** `12`
- **5+ Year Veterans (`is_highlighted == true`):** `14`
- **Above the five-year divider (`joining_date < today - 5y`):** `20` (`14` active veterans + `6` inactive long-tenure employees)
- **Below the five-year divider (`joining_date >= today - 5y`):** `25` (including `Daniel Cho` at exact `5y 0m`)

An `EmployeeFactory` (plus `OrganisationFactory`) is included for clean test setup.

---

## 9. UI Design: "Five-Year Line" Swiss Editorial Ledger

A stark, high-contrast Swiss ledger aesthetic on pure white paper — bold display headline, monospace metadata, full-bleed flat rows, and an unmistakable black **five-year divider band**.

### Color Palette (`mobile/lib/theme/ledger_theme.dart`)
| Token | Hex | Usage |
| --- | --- | --- |
| `surface` / `background` | `#FFFFFF` | Page canvas, white rows, white text on green/black surfaces |
| `ink` | `#111111` | Headline, active names, borders, active tab underline, `+` button, `Active` badge on white rows, divider band, primary buttons |
| `mutedYear` | `#5C5C5C` | Unselected tabs |
| `inactiveInk` | `#525252` | Inactive names, avatars, and tenure values |
| `secondaryInk` | `#4A4A4A` | Monospace designation & meta copy on white rows |
| `hintInk` | `#707070` | Placeholder hints and subtle labels |
| `hairline` | `#E5E5E5` | `1px` bottom border between white rows & desktop outer frame |
| `subtleSurface` | `#F6F6F6` | Neutral avatars, inactive badges, filter tags, form switch container |
| `border` | `#D4D4D4` | Outlined inputs, inactive badges, sheet drag handle |
| **`veteranFill`** | `#0F7A43` | **Solid row fill ONLY when API returns `is_highlighted == true`** (plus login top band, headline `<veterans> of <total>`, and veteran details avatar/badge/tenure border) |
| `veteranSubtitle` | `#E7F6ED` | Light mint monospace text inside green rows |
| `veteranDivider` | `#3B9466` | Hairline divider between consecutive green rows |
| `veteranTint` | `#EBF6F0` | Soft green background inside veteran details tenure box |
| `destructive` | `#B42318` | Delete confirmation, destructive button border/text, and form/login validation errors |
| `destructiveSoftBg` | `#FAF4F2` | Soft fill for `DELETE` button inside details sheet |
| `destructiveBg` | `#FDF2F2` | Error banner background on login & forms |

**Strict green rule:** A row is filled green (`#0F7A43`) **only** when the API returns `is_highlighted == true`. Inactive employees with tenure longer than 5 years still appear **above** the five-year line (because of their joining date), but stay on a **white** row with an `Inactive` badge.

### Typography (Bundled Offline TTFs)
- **Bricolage Grotesque** (`400`, `600`, `700`, `800`): Hero headline (`14 of 45 have crossed the five-year line.`), login title, square initials avatars, employee names, modal headings, and details tenure readout.
- **IBM Plex Mono** (`400`, `500`, `600`, `700`): `TENURE LEDGER` eyebrow, `LOG OUT`, search field, `FILTER` button & tags, uppercase tab labels (`ALL 45`, `VETERANS 14`, `ACTIVE 33`, `INACTIVE 12`), designations & suffixes (`· exactly 5 years`, `· N month(s) to go`), right-side tenure (`12y 8m`), `Active` / `Inactive` row badges, and the black five-year divider band.

### Layout & Components
1. **Login Screen (`LoginScreen`)**
   - Top `#0F7A43` band: `TENURE LEDGER` eyebrow + **`Sign in to your organisation.`** headline.
   - Full-width `#111111` strip: **`EVERY YEAR OF SERVICE, ON RECORD`**.
   - Clean `#FFFFFF` form (`maxWidth: 480px` framed column on desktop): underline fields for `ORGANISATION CODE`, `WORK EMAIL`, and obscured `PASSWORD` (with visibility toggle), black **`Sign in`** button with `Icons.arrow_forward` and loading spinner.
   - Displays **only one** error message per failure: inline under the matching field when `fieldErrors` is non-empty, or in the top banner (`key: 'login_error_banner'`) for non-field errors (`429`, network, expired session). No sign-up or forgot-password links.
2. **Header (`LedgerHeader`)**
   - Top row: `TENURE LEDGER` (left), `LOG OUT` button, square outlined `+` button (`42×42`, `1.5px` `#111111`, right).
   - Headline: **`<veterans> of <total>`** (`#0F7A43`) **`have crossed the five-year line.`** (`#111111`), responsive `29px` below `360px` width and `34px` otherwise.
3. **Search, Status Tabs & Advanced Filters (`FilterToolbar`)**
   - Underline `Search by name` field with clear `×` button, paired with an outlined `FILTER` button (`FILTER N` inverted black when extra filters are active).
   - `FILTER` opens `_AdvancedFilterSheet` with a **`ROLE`** dropdown (sorted unique designations from loaded employees) and **`JOINING DATE RANGE`** (`FROM` / `TO` date pickers), plus `CLEAR` and `APPLY`.
   - Uppercase wrapping tab row (`ALL N`, `VETERANS N`, `ACTIVE N`, `INACTIVE N`) showing full-dataset counts even while filtered, with a crisp bottom `#111111` indicator.
   - Removable active-filter tags (`Role: ...`, `From: ...`, `To: ...`) appear beneath the tabs when active.
4. **Full-Bleed Rows (`EmployeeCard`) — Oldest First**
   - Sorted by `joining_date ASC, name ASC`. Sharp `0px` corners, flat, `1px` bottom hairline.
   - Left: `44×44` **initials avatar** square.
   - Center: employee name + monospace subtitle (`designation`, `· exactly 5 years`, or `· N month(s) to go`).
   - Right: monospace tenure (`12y 8m`) stacked above a highlighted **`Active` / `Inactive`** badge (white fill / `#0F7A43` text on green rows; `#111111` fill / white text on white active rows; `#F6F6F6` bordered badge on inactive rows).
   - Solid `#0F7A43` green fill **only** when `is_highlighted == true`. Subtle fade-in entrance (respecting `MediaQuery.disableAnimationsOf`).
   - Tapping any row opens `EmployeeDetailsSheet`.
5. **Black Five-Year Divider Band (`FiveYearDivider`)**
   - Full-width `#111111` band splitting `joining_date < five_year_cutoff` (above) from `joining_date >= five_year_cutoff` (below).
   - Left label: vector `_UpTrianglePainter` + `MORE THAN 5 YEARS` (avoids missing-glyph boxes on Web).
   - Right label: formatted uppercase cutoff date (e.g., `25 DEC 2021`).
6. **Details Bottom Sheet (`EmployeeDetailsSheet`)**
   - `72×72` initials avatar, name, `designation · department`, `5+ Year Veteran` or status badge, bordered tenure box (`with the organisation`), `Email` / `Joined` / `Status` rows, and `EDIT` / `DELETE` buttons.
7. **Add / Edit Form (`EmployeeFormDialog`) & Delete Confirmation**
   - `_CapitalizeWordsFormatter` capitalizes the first letter of each word on `Full name`, `Designation`, and `Department` while preserving uppercase acronyms.
   - All fields marked required (`*`), strong RFC + domain/TLD email validation, case-insensitive duplicate blocking, date picker clamped to today, neutral `Active employee` switch, and inline `422` errors without clearing user input.
8. **Session Persistence, Logout & `401` Handling**
   - Token and org/user metadata persist via `shared_preferences`. Save/clear errors are caught so login continues in memory if local storage throws (e.g., restricted browser storage or plugin not yet registered).
   - Logout calls `POST /api/logout`, clears stored credentials and in-memory employees, and returns to `LoginScreen`.
   - Any `401` from an employee endpoint triggers `onUnauthorized`, clears credentials and employees, and returns to `LoginScreen` with `"Your session expired. Please sign in again."`.
9. **Responsive Container & States**
   - Full-bleed edge-to-edge on phone (`360px+`); centered `maxWidth: 960px` column with subtle vertical hairline borders on wider viewports.
   - Pull-to-refresh (`RefreshIndicator`), loading, empty, filtered-empty (`Clear filters`), and error (`Retry`) views.

---

## 10. Flutter Architecture & Configuration

```text
mobile/lib/
├── main.dart                         # App entry, theme, controller & auth wiring
├── theme/
│   └── ledger_theme.dart             # LedgerColors, LedgerFonts, ThemeData
├── models/
│   ├── auth_session.dart             # Token + user + organisation from /api/login
│   ├── employee.dart                 # Immutable model + fromJson + initials/subtitle/date helpers
│   └── employee_payload.dart         # Editable 6-field payload (toJson)
├── services/
│   ├── auth_storage.dart             # AuthStorage interface + SharedPreferencesAuthStorage
│   └── employee_api_service.dart     # http login/logout + Bearer CRUD + 401/422/cutoff handling
├── controllers/
│   ├── auth_controller.dart          # ChangeNotifier: restoreSession, login, logout, fieldErrors
│   └── employee_controller.dart      # ChangeNotifier: CRUD, sort, search, tabs, role/date filters
├── screens/
│   ├── login_screen.dart             # Organisation sign-in screen (green/black/white design)
│   └── employee_list_screen.dart     # Five-year line layout, divider split, dialogs, pull-to-refresh
└── widgets/
    ├── ledger_header.dart            # Eyebrow, LOG OUT, + button, five-year line headline
    ├── filter_toolbar.dart           # Search, FILTER sheet (role + dates), status tabs, tags
    ├── five_year_divider.dart        # Black divider band with vector triangle + cutoff date
    ├── employee_card.dart            # Flat row with initials avatar, tenure & status badge
    ├── employee_details_sheet.dart   # Modal bottom sheet with EDIT / DELETE actions
    ├── employee_form_dialog.dart     # Reusable Add/Edit dialog with auto-capitalize & validation
    └── state_views.dart              # Loading, empty, filtered-empty, error + Retry
```

### API Base URL (`--dart-define`)
- **Chrome / Web:** `flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000`
- **Android Emulator:** `flutter run -d android --dart-define=API_BASE_URL=http://10.0.2.2:8000` (run Laravel with `--host=0.0.0.0 --port=8000`)
- **Physical Android Phone (USB):** `adb reverse tcp:8000 tcp:8000`, then `flutter run -d <device-id> --dart-define=API_BASE_URL=http://127.0.0.1:8000`
- HTTP requests use a `10 second` timeout and avoid `dart:io` so Chrome Web and Android share identical networking code.

---

## 11. Edge Cases

| Edge Case | Expected Behavior |
| --- | --- |
| Active, exactly 5 years today (`joining_date == today - 5y`) | `tenure: 5y 0m`, `is_highlighted: false` (white row, `· exactly 5 years`, below divider) |
| Active, 5 years + 1 day (`joining_date == today - 5y - 1d`) | `tenure: 5y 0m`, `is_highlighted: true` (solid `#0F7A43` green row, above divider) |
| Active, 5 years - 1 day (`joining_date == today - 5y + 1d`) | `tenure: 4y 11m`, `is_highlighted: false` (white row, `· 1 month to go`, below divider) |
| Inactive, 9 years tenure | `tenure: 9y 0m`, `is_highlighted: false` (above divider due to joining date, white row, `Inactive` badge) |
| Active, joined last month | `tenure: 0y 1m`, `is_highlighted: false` (below divider) |
| Leap-day joining date (`2020-02-29`) | `false` on `2025-02-28` (`4y 11m`), `true` on `2025-03-01` (`5y 0m`) |
| Leap-day `today` (`2028-02-29`) | `today->subYears(5)` = `2023-03-01`: `2023-02-28` -> `true` |
| Future joining date (defensive) | API clamps tenure to `0y 0m`, `is_highlighted: false`; Form Requests reject future dates with `422` |
| Empty organisation employee list | API returns `200 OK` `{ "data": [], "meta": { "five_year_cutoff": "..." } }`; UI shows empty state with Retry / Add |
| Network error / timeout / HTTP 500 / malformed JSON | Friendly error message with `Retry` |
| `shared_preferences` throws on save/clear | `AuthController` catches storage error and keeps the session working in memory |
| Cross-org employee access or spoofed `organisation_id` | `404` on show/update/delete; spoofed `organisation_id` ignored on `POST` |
| Duplicate employee email | Rejected (`422`) within same organisation (case-insensitive); allowed across different organisations |
| Re-running `db:seed` | Idempotent (`updateOrCreate`); still `1` org, `1` admin user, `45` employees |
| Long name / designation / tenure (`12y 8m`) at `360px` | Wraps/ellipsizes cleanly with zero `RenderFlex overflow` |
| Single-word or extra-space name | Initials helper returns 1–2 uppercase chars safely (fallback `?` if empty) |
| Search + tabs + role + date range combined | Trimmed case-insensitive name search AND status tab AND exact designation AND inclusive ISO `FROM`/`TO` bounds |
| Random Chrome dev port | CORS regex allows any `http://localhost:<port>` or `http://127.0.0.1:<port>` |

---

## 12. Acceptance Criteria

- [x] `/backend`, `/mobile`, `/docs`, `README.md`, `RUN_COMMANDS.md`, and `.gitignore` follow the repository structure.
- [x] PHP `8.4.1+` required across `backend/composer.json` (`"^8.4.1"`), `composer.lock`, `README.md`, `RUN_COMMANDS.md`, and `docs/SPEC.md`.
- [x] Organisation login with Laravel Sanctum (`POST /api/login` rate-limited `5/min`, `POST /api/logout`), tenant isolation (`404` cross-org, org-scoped unique emails), token persistence, logout, and `401` redirect.
- [x] Full CRUD (`GET` list/show, `POST`, `PUT`/`PATCH`, `DELETE`) with Form Request validation, mass-assignment safety, and route model binding.
- [x] SQLite database requiring no external DB server; idempotent seed populates `demo-org`, `admin@demo.example`, and **45** relative-date employees (`33` active, `14` veterans, `12` inactive).
- [x] All tenure and highlight calculations happen strictly in the backend using calendar dates (never `days / 365`); `GET /api/employees` exposes `meta.five_year_cutoff`.
- [x] CORS permits local Flutter Web origins on arbitrary localhost/127.0.0.1 ports.
- [x] Flutter uses `ChangeNotifier` + `http` + `shared_preferences`, `--dart-define=API_BASE_URL`, bundled `Bricolage Grotesque` & `IBM Plex Mono` fonts, and the Five-Year Line UI (`#FFFFFF`, `#111111`, `#0F7A43` only on highlighted veterans, initials avatars, highlighted `Active`/`Inactive` badges, vector triangle black divider, details sheet, role & date range `FILTER` sheet, auto-capitalize/strong email Add/Edit dialog).
- [x] Zero text/layout overflow at `360px` width; `flutter analyze` clean.
- [x] All backend tests (**36/36 passed, 299 assertions**, Pint **passed**) and Flutter tests (**22/22 passed**) pass.
- [x] `README.md` includes demo credentials near the top, four real Android phone screenshots (`docs/screenshots/android-*.jpg`), setup/run/test commands, auth & employee endpoints, sample JSON, and an accurate AI-agent usage section.
- [x] `docs/INTERVIEW_NOTES.md` explains the current request flow, file map, key decisions, and 10 likely interview Q&As.

---

## 13. Test Summary (Verified)

### A. Backend — Laravel Feature & Unit Tests (`php artisan test` & `vendor/bin/pint --test`)
- **Result:** **36/36 passed (299 assertions)**; Laravel Pint **passed**.
- **`AuthApiTest`:** Valid login (case/whitespace normalization), field-specific `401` messages (`organisation_code`, `email`, cross-org user, `password`), `5/min` rate limiting (`429`), no-token `401` on all protected endpoints, logout token revocation, cross-org isolation (`404` on show/update/patch/delete, spoofed `organisation_id` ignored, same email allowed across separate orgs / `422` within same org), idempotent `DatabaseSeeder` (`1` org, `1` user, `45` employees).
- **`EmployeeApiTest`:** Frozen clock (`2026-12-25` + leap-day dates), JSON structure/types/`meta.five_year_cutoff`, oldest-first sort, empty list, all highlight/tenure boundary cases (8y, 5y+1d, exact 5y, 5y-1d, inactive 9y, last month, 6y 3m across leap year, future date clamp), `Feb 29` boundaries, CRUD (`show`, `store` spoof-ignore, `422` invalid/duplicate/future, `put`, `patch`, `destroy`), 8 weak/malformed email data-provider cases, CORS preflight/blocking, and idempotent `EmployeeSeeder` (`45` total, `33` active, `14` highlighted).

### B. Frontend — Flutter Analyzer, Unit & Widget Tests (`flutter analyze` & `flutter test`)
- **Result:** **`No issues found!`**; **22/22 passed**.
- **`employee_model_and_service_test.dart`:** Model consumes backend tenure/highlight directly without recalculating, initials & subtitle helpers, payload excludes computed fields, `EmployeeApiService` captures `meta.five_year_cutoff`, attaches Bearer tokens, handles `401`/`422`/timeouts.
- **`employee_ledger_widget_test.dart`:** Oldest-first ordering, black five-year divider placement & cutoff label, green `#0F7A43` fill strictly for `is_highlighted == true`, full-dataset counts while filtered, search & status tabs, role & joining date range `FILTER` sheet, details sheet Edit/Delete flows, Add/Edit auto-capitalization + required/strong email/duplicate checks + `422` inline errors, loading/error+Retry/empty states, and `360px` scroll safety with zero overflow.
- **`login_widget_test.dart`:** Swiss green/black/white layout, no sign-up/forgot links, field validation, `360px` fit, loading state, single inline error on `401` (no duplicate top banner), session persistence & restore, logout, and automatic return to login on `401`.

---

## 14. Delivery Milestones (Completed)

| Phase | Key Commits | Summary |
| --- | --- | --- |
| Spec & `.gitignore` | `babd2ba` | Initial spec and repository ignores |
| Backend CRUD API | `329e585` | Laravel 13 + SQLite API, migrations, model rules, Form Requests, Resource, CORS, seeder |
| Backend tests | `7d715c3` | Frozen-date feature tests + Pint |
| Flutter app & tests | `b05e6f0`, `fc005a7`, `0ec3fef` | Full CRUD UI, unit/widget tests, auto-capitalize & strong email validation |
| Five-Year Line redesign | `9c90074`, `9ceaa87`, `bb81b92` | White/black/green Swiss layout, `Bricolage Grotesque` + `IBM Plex Mono`, `meta.five_year_cutoff` divider, initials avatars, `Active`/`Inactive` badges |
| Sanctum org auth | `73fb6a8`, `7e7958a`, `9173990`, `95b3d02` | Organisations, Bearer tokens, tenant isolation, field-specific `401` errors, inline-only display, storage fallback |
| Expanded seed & filters | `732c704`, `7e934e5` | 45 total seeded employees + role & joining date range filter sheet |
| Android screenshots & docs | `7bee5b3`, `21c0be9`, `01a91e3` + docs refresh | `RUN_COMMANDS.md`, four `android-*.jpg` captures, PHP `8.4.1+`, synced docs & real test counts |
