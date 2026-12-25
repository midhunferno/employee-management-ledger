# Employee Management App — Specification ("Tenure Ledger")

> **Status:** Approved with Full CRUD scope update (revised before Phase (a)).  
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
- **Flutter packages (minimal):** `http` for networking (`flutter_test` for tests). Fonts (`Space Grotesk` and `Inter`, OFL 1.1) will be bundled locally in `mobile/assets/fonts/` and declared in `pubspec.yaml` so rendering works offline and inside widget tests with zero extra runtime package dependencies.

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
- Laravel API with SQLite database (`database/database.sqlite`).
- `employees` migration, `Employee` model, `EmployeeFactory`, `EmployeeSeeder` (15 realistic employees with dates relative to today), `EmployeeController`, and `EmployeeResource`.
- Full CRUD REST API endpoints: `GET /api/employees`, `GET /api/employees/{id}`, `POST /api/employees`, `PUT/PATCH /api/employees/{id}`, and `DELETE /api/employees/{id}` with Form Request validation (`StoreEmployeeRequest`, `UpdateEmployeeRequest`).
- CORS configured for local Flutter Web (`localhost` / `127.0.0.1` on any dev port) for `GET`, `POST`, `PUT`, `PATCH`, `DELETE`, `OPTIONS`.
- Laravel feature tests covering full CRUD, validation errors, mass-assignment safety, empty state, CORS, seeder idempotency, and every highlight/tenure edge case using a frozen date (`Carbon::setTestNow`).
- Flutter frontend ("Tenure Ledger") running on Chrome and Android with `ChangeNotifier` state management, `http` client, configurable `--dart-define=API_BASE_URL=...`, search by name, filter chips (`All`, `Veterans`, `Active`, `Inactive`), Add / Edit / Delete flows with validation and confirmation dialogs, responsive 1/2/3-column layout, subtle entrance & timeline animations, and friendly loading/empty/error + Retry states.
- Flutter widget tests covering highlighted vs. non-highlighted vs. inactive cards, header totals, search/filtering, Add/Edit/Delete flows, server validation error display, error/empty states, and `360px` width overflow safety.
- `README.md`, `docs/INTERVIEW_NOTES.md`, and screenshots in `docs/screenshots/`.
- Git commit at the end of each approved phase.

### Out of Scope
- Authentication / login / authorization.
- Server-side pagination, sorting controls, or server-side search/filtering.
- Deployment, Docker, CI/CD pipelines.

---

## 5. Data Model

### Table: `employees`

| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | `integer` | Primary key, auto-increment | Laravel `$table->id()` |
| `name` | `string` | Not null | Full display name |
| `email` | `string` | Unique, not null | Also used as natural key for idempotent seeding |
| `designation` | `string` | Not null | Job title (e.g., `Staff Backend Engineer`) |
| `department` | `string` | Not null | Team/department (e.g., `Engineering`) |
| `joining_date` | `date` | Not null | Stored as `YYYY-MM-DD`; cast to `date` in Eloquent |
| `is_active` | `boolean` | Default `true`, not null | Cast to `boolean` in Eloquent so JSON always returns `true`/`false`, never `1`/`0` |
| `created_at` | `timestamp` | Nullable | Laravel `$table->timestamps()` |
| `updated_at` | `timestamp` | Nullable | Laravel `$table->timestamps()` |

### Ordering
`GET /api/employees` returns employees ordered by `joining_date ASC, name ASC` (longest-tenured employees first, deterministic tie-breaker). This fits the "Tenure Ledger" narrative and places veteran and boundary cases next to each other naturally.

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

RESTful endpoints registered under `/api/employees` (`Route::apiResource('employees', EmployeeController::class)`):

| Method | Endpoint | Success | Description |
| --- | --- | --- | --- |
| `GET` | `/api/employees` | `200 OK` | List all employees ordered by `joining_date ASC, name ASC` (`{ "data": [...] }`) |
| `GET` | `/api/employees/{employee}` | `200 OK` | Fetch a single employee (`{ "data": {...} }`), or `404` if missing |
| `POST` | `/api/employees` | `201 Created` | Validate & create employee; returns created record (`{ "data": {...} }`) |
| `PUT` / `PATCH` | `/api/employees/{employee}` | `200 OK` | Validate & update employee; returns updated record (`{ "data": {...} }`) |
| `DELETE` | `/api/employees/{employee}` | `204 No Content` | Delete employee (empty body), or `404` if missing |

- **Auth:** None (out of scope)
- **Content-Type:** `application/json` (clients send `Accept: application/json` and `Content-Type: application/json` on mutations)
- **Response Envelope:** Standard Laravel API Resource `{ "data": ... }`.

### Request Body & Validation Rules (`POST`, `PUT`, `PATCH`)

Handled by `StoreEmployeeRequest` and `UpdateEmployeeRequest`. On `PATCH`, rules use `sometimes` so partial updates work cleanly; on `POST` and `PUT`, all six fields are required.

| Field | Create (`POST`) / Replace (`PUT`) | Notes |
| --- | --- | --- |
| `name` | `required \| string \| max:120` | Trimmed on input |
| `email` | `required \| email \| max:255 \| unique:employees,email` | On update, ignores current employee's `id` |
| `designation` | `required \| string \| max:120` | Trimmed on input |
| `department` | `required \| string \| max:120` | Trimmed on input |
| `joining_date` | `required \| date_format:Y-m-d \| before_or_equal:today` | Prevents future dates via API; DB read path still clamps defensively |
| `is_active` | `required \| boolean` | Accepts JSON booleans `true`/`false` |

- **Mass-assignment & business-rule safety:** `$fillable` contains only those 6 columns, and the controller passes only `$request->validated()`. Any client-supplied `tenure_years`, `tenure_months`, or `is_highlighted` fields are ignored and always recalculated by the backend.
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

## 8. Seed Data (15 Employees, Relative Dates)

`EmployeeSeeder` creates 15 realistic employees relative to `Carbon::today()`, using `updateOrCreate(['email' => ...], [...])` so re-running the seeder is idempotent. Month arithmetic uses `subMonthsNoOverflow()` / `subMonthNoOverflow()` so month-end dates never spill forward.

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

## 9. UI Design: "Tenure Ledger"

A calm, editorial ledger aesthetic — crisp typography, generous whitespace, thin borders, minimal elevation, and unmistakable visual distinction for 5+ year veterans.

### Color Palette
| Token | Hex | Usage |
| --- | --- | --- |
| Background | `#F6F3EC` | Warm off-white page canvas |
| Primary Ink | `#14213D` | Headings, names, figures, active chip/button, neutral active timeline fill |
| Secondary Ink | `#525C70` | Designations, departments, dates, captions (AA contrast >= 4.5:1 on all surfaces) |
| Card Surface | `#FFFFFF` | Non-highlighted active employee cards & KPI tiles |
| Card Border | `#E2DDD2` | Thin `1px` border on default cards |
| Inactive Card Surface | `#F0EDE6` | Slightly muted surface for inactive employees |
| Inactive Card Border | `#D9D3C7` | Muted border for inactive employees |
| Inactive Accent / Fill | `#8A8F99` | Timeline bar fill for inactive employees |
| **Veteran Surface** | `#E4F4E8` | **Highlighted employee cards ONLY** |
| **Veteran Accent** | `#1B7F4B` | **Highlighted border (`1.5px`), badge pill bg (white text, ~5:1 contrast), timeline fill, avatar accent ONLY** |
| Veteran Track | `#C8DEC9` | Subtle timeline track inside green cards |
| Neutral Track | `#DDD7CA` | Timeline track on white/muted cards |
| Neutral Active Pill | `#EAE6DC` bg / `#14213D` text | `"Active"` status label (NO green) |
| Neutral Inactive Pill | `#E5E1D8` bg / `#525C70` text | `"Inactive"` status label |

**Strict color rule:** Green (`#E4F4E8`, `#1B7F4B`, `#C8DEC9`) is used **ONLY** for highlighted employee cards (`is_highlighted == true`). Header figures, filter chips, primary action buttons (`+ Add Employee`, `Save`), the `Active` toggle/label, and snackbars all stay in neutral ink/paper colors so green immediately means "5+ Year Veteran" at a glance. Destructive confirmation buttons (`Delete`) use muted crimson (`#B42318`).

### Typography
- **Space Grotesk** (bundled TTFs: Regular 400, Medium 500, SemiBold 600, Bold 700): Page title (`Tenure Ledger`), KPI figures (`15`, `11`, `4`), employee card tenure readout (`6y 3m`), badge/avatar initials.
- **Inter** (bundled TTFs: Regular 400, Medium 500, SemiBold 600): Body copy, employee names, designations, departments, joining dates, search input, filter chips, status labels, error/empty copy.

### Layout & Components
1. **Header (`LedgerHeader`)**
   - Title: `Tenure Ledger` with concise subtitle: `Employee roster & 5-year service milestones`.
   - Three large Space Grotesk stat tiles (always reflecting the **full loaded dataset**, independent of search/filter):
     - `Total`
     - `Active`
     - `5+ Year Veterans`
   - Fits cleanly in a compact 3-tile row (or adaptive spacing) with zero overflow at `360px` width.
   - Primary neutral-ink action button: `+ Add Employee` (wraps cleanly below title on narrow `360px` screens).
2. **Toolbar (`FilterToolbar`)**
   - Search input (`Search by name...`) with clear (`×`) button when non-empty. Trims whitespace and performs case-insensitive substring matching on `name`.
   - `Wrap` of neutral filter chips (never overflows horizontally at `360px`): `All`, `Veterans`, `Active`, `Inactive`.
     - Selected chip: `#14213D` fill with `#F6F3EC` text (NOT green).
     - Unselected chip: `#FFFFFF` fill with `#E2DDD2` border and `#14213D` text.
3. **Employee Card (`EmployeeCard`)**
   - Corner radius `12px`, very subtle shadow (near-flat), thin border (`1px` normal, `1.5px` `#1B7F4B` highlighted).
   - **Inactive cards** appear slightly muted (`#F0EDE6` background, muted avatar & text tone while keeping readable contrast).
   - Contents:
     - **Initials avatar** (max 2 uppercase letters derived safely from `name`; `#1B7F4B` fill / white text if highlighted, `#14213D` / `#EAE6DC` if active non-highlighted, `#D8D3C9` / `#525C70` if inactive).
     - **Name** (wraps/ellipsizes gracefully) and **status label** (`Active` or `Inactive` in neutral colors).
     - **Highlighted badge** (`"5+ Year Veteran"`) rendered ONLY when `is_highlighted == true`.
     - **Designation** & **Department** (e.g., `Staff Backend Engineer · Engineering`).
     - **Email** (subtle muted line, ellipsizes cleanly).
     - **Joining date** formatted clearly (e.g., `Joined 25 Sep 2020`, using a tiny month-name helper — no `intl` dependency required).
     - **Tenure readout** in Space Grotesk: `"{tenure_years}y {tenure_months}m"` (e.g., `6y 3m`).
     - **Horizontal Tenure Timeline (`TenureTimeline`)**:
       - Fixed `0y`–`10y` horizontal track so the **5-year marker** sits at exactly `50%`, labeled `5y`.
       - Fill ratio = `((tenure_years + tenure_months / 12.0) / 10.0).clamp(0.0, 1.0)`.
       - Visual clarity edge case: when `is_highlighted == true` and `tenure_years == 5 && tenure_months == 0` (i.e. 5 years + 1 day), nudge fill slightly past `50%` (e.g., `0.515`) so the bar visibly crosses the `5y` marker.
       - Employees over 10 years fill to `100%` cleanly while still showing exact text (e.g., `11y 4m`).
     - **Card Actions:** Subtle `Edit` and `Delete` buttons aligned in the card footer (touch-friendly, neutral styling, never overflow at `360px`).
4. **Create / Edit Form (`EmployeeFormDialog`)**
   - Single reusable modal dialog (or full-width scrollable dialog on narrow phones) supporting both Add and Edit modes.
   - Inputs: Name, Email, Designation, Department, Joining Date (picker capped at today, displayed as `YYYY-MM-DD`), Active switch (neutral ink styling, NO green).
   - Client-side validation matching API rules + renders backend `422` field errors inline without discarding user input.
   - Disables submit button and shows small progress indicator while saving to prevent double submissions.
   - Uses the backend's returned JSON record to update state (never computes tenure or highlight locally).
5. **Delete Confirmation Dialog**
   - Shows the selected employee's name, `Cancel` button (neutral), and `Delete` button (`#B42318` muted crimson) with saving indicator during the request.
   - On success, removes employee from state, updates KPI counts, and shows a calm neutral snackbar.
   - On failure (network error, `404`, `500`), keeps dialog closed/re-shows error snackbar and leaves list consistent (re-syncs on `404` if needed).
4. **Responsive Grid**
   - Centered container (`maxWidth: 1280px`) with `16px` horizontal padding on narrow screens and `24px–32px` on wide screens.
   - `< 700px`: **1 column** (phone, including `360px` width).
   - `700px – 1099px`: **2 columns** (tablet / small browser window).
   - `>= 1100px`: **3 columns** (desktop).
5. **Animations**
   - Subtle staggered card entrance (fade + `10px` upward slide, `360ms`, `Curves.easeOutCubic`, stagger capped so cards appear promptly).
   - Horizontal timeline fill animation (`550ms`, `Curves.easeOutCubic`).
   - Respects `MediaQuery.of(context).disableAnimations` (renders settled state immediately when reduced motion is enabled).
6. **UI States (`StateViews`)**
   - **Loading:** Calm ledger-toned progress indicator + `"Loading employees..."` copy (no jarring default blue spinner).
   - **Empty (no records from API):** Friendly message + `"Retry"` button.
   - **Filtered empty (search/filter returns 0):** Friendly message (`"No employees match your filters."`) + `"Clear filters"` button.
   - **Error (timeout, connection refused, HTTP >= 400, invalid JSON):** Clean, plain-English error message (no raw stack traces) + `"Retry"` button.

---

## 10. Flutter Architecture & Configuration

```text
mobile/lib/
├── main.dart                         # App entry, theme, Provider wiring
├── theme/
│   └── ledger_theme.dart             # Colors, typography, ThemeData tokens
├── models/
│   ├── employee.dart                 # Immutable model + fromJson + initials/labels helpers
│   └── employee_payload.dart         # Form input payload (6 editable fields only) + toJson
├── services/
│   └── employee_api_service.dart     # http GET/POST/PUT/DELETE, timeout, typed exceptions (incl. 422 field errors)
├── controllers/
│   └── employee_controller.dart      # ChangeNotifier: CRUD, loading/error/data, search, filter, KPIs
├── screens/
│   └── employee_list_screen.dart     # Ledger layout, responsive grid, state switching, dialogs
└── widgets/
    ├── ledger_header.dart            # Title + Add button + Total / Active / 5+ Year Veterans
    ├── filter_toolbar.dart           # Search input + All/Veterans/Active/Inactive chips
    ├── employee_card.dart            # Styled card with badge, metadata, tenure readout, Edit/Delete
    ├── employee_form_dialog.dart     # Reusable Add/Edit form with client + server 422 validation
    ├── tenure_timeline.dart          # Animated 0–10y bar with 5y marker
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
All time-sensitive tests freeze the clock using `Carbon::setTestNow(Carbon::create(2026, 12, 25))` (and specific leap-year dates where noted).

1. **API contract & types:** Returns `200 OK`, `{ "data": [...] }`, all required keys present, `is_active` and `is_highlighted` strictly boolean, `joining_date` formatted `YYYY-MM-DD`, ordered `joining_date ASC, name ASC`.
2. **Active 8 years:** `tenure_years: 8`, `tenure_months: 0`, `is_highlighted: true`.
3. **Active 5 years + 1 day:** `tenure_years: 5`, `tenure_months: 0`, `is_highlighted: true`.
4. **Active exactly 5 years:** `tenure_years: 5`, `tenure_months: 0`, `is_highlighted: false`.
5. **Active 5 years - 1 day:** `tenure_years: 4`, `tenure_months: 11`, `is_highlighted: false`.
6. **Inactive 9 years:** `tenure_years: 9`, `tenure_months: 0`, `is_highlighted: false`.
7. **Active joined last month:** `tenure_years: 0`, `tenure_months: 1`, `is_highlighted: false`.
8. **Calendar tenure accuracy (non-365-day math):** Employee spanning leap years (e.g., `2020-09-25` to `2026-12-25` = `6y 3m`).
9. **Leap-day boundary:** Employee joined `2020-02-29` is `false` on `2025-02-28` and `true` on `2025-03-01`; `2023-02-28` is `true` on `2028-02-29`.
10. **Future joining date:** Clamped to `0y 0m`, `is_highlighted: false`.
11. **Empty table:** `200 OK` with `{ "data": [] }`.
12. **CORS preflight:** `OPTIONS /api/employees` with `Origin: http://localhost:54321` and `Access-Control-Request-Method: POST` returns `Access-Control-Allow-Origin: http://localhost:54321` and allows `GET`, `POST`, `PUT`, `PATCH`, `DELETE`.
13. **Seeder verification:** Running `EmployeeSeeder` twice yields exactly 15 rows and includes all 6 required edge cases.
14. **Show single employee:** `GET /api/employees/{id}` returns `200 OK` with computed fields; unknown ID returns `404`.
15. **Create employee (`POST`):** Returns `201 Created`, persists record, computes `tenure_years`/`tenure_months`/`is_highlighted` on the server, ignores client-sent computed fields, and rejects invalid/missing fields, duplicate email, or future `joining_date` with `422`.
16. **Update employee (`PUT` & `PATCH`):** Returns `200 OK`; changing `is_active` or `joining_date` flips `is_highlighted` immediately; keeping the employee's own email succeeds; colliding with another employee's email returns `422`; unknown ID returns `404`.
17. **Delete employee (`DELETE`):** Returns `204 No Content`, removes the row from SQLite, and returns `404` for unknown/already-deleted ID.

### B. Frontend — Flutter Widget & Unit Tests (`flutter test`)
Uses a fake/mocked `EmployeeApiService` (or `http.testing.MockClient`) so tests run deterministically offline.

1. **Highlighted card:** Renders `#E4F4E8` background, `#1B7F4B` border, `"5+ Year Veteran"` badge, `"6y 3m"` tenure, and `5y` timeline marker.
2. **Non-highlighted active card:** Renders `#FFFFFF` background, neutral `#E2DDD2` border, `"Active"` label, and **no** `"5+ Year Veteran"` badge.
3. **Inactive long-tenured card (`is_highlighted: false`):** Renders muted `#F0EDE6` background, `"Inactive"` label, and **no** green / **no** `"5+ Year Veteran"` badge.
4. **Header KPI counts:** Displays accurate `Total`, `Active`, and `5+ Year Veterans` counts from the full dataset even while a filter is active.
5. **Search & filter chips:** Filtering by `Veterans`, `Active`, `Inactive`, and `All`, and searching by name (case-insensitive, trimmed), plus `"Clear filters"` from the filtered-empty view.
6. **Add Employee flow:** Form validates required fields & email, submits payload, inserts server-returned record (preserving backend highlight), and updates KPI counts; server `422` errors render inline under fields without closing the dialog.
7. **Edit Employee flow:** Pre-fills existing data, submits update, replaces card with backend response (verifying highlight updates when returned by server).
8. **Delete Employee flow:** Cancel keeps card intact; Confirm deletes via API, removes card, and updates KPI counts.
9. **States:** Loading state, empty API state (`[]`) with Add button & Retry, error state with working `"Retry"` button that triggers a re-fetch.
10. **Narrow viewport (`360px`):** Renders header, Add button, chips, search bar, and all card variants (with Edit/Delete actions) at `360 x 800` with zero overflow exceptions.
11. **Model deserialization:** `Employee.fromJson` reads `tenure_years`, `tenure_months`, and `is_highlighted` directly from JSON without recalculating.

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
