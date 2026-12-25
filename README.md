# Tenure Ledger — Employee Management App

A clean, full-stack **Employee Management** application built with **Laravel 13 (Sanctum + PHP + SQLite)** and **Flutter 3.41 (Chrome & Android)**. Every account belongs to an organisation, all employee endpoints require a Sanctum Bearer token, and the app highlights **active employees with strictly more than 5 years of tenure** — with tenure and highlight status calculated strictly on the backend.

## Demo Login

| Field | Value |
| --- | --- |
| **Organisation Code** | `demo-org` |
| **Work Email** | `admin@demo.example` |
| **Password** | `password` |

The seed database creates `Demo Organisation`, the admin user above, and **45 relative-date employees** (`33` active, `14` highlighted 5+ year veterans, `12` inactive).

*(See [RUN_COMMANDS.md](RUN_COMMANDS.md) for a copy-paste quick-start sheet.)*

---

## Screenshots (Android Phone)

| Organisation Login | Five-Year Line Ledger |
| --- | --- |
| ![Android login screen](docs/screenshots/android-login.jpg) | ![Android ledger list](docs/screenshots/android-ledger.jpg) |

| Add Employee Dialog | Employee Details Sheet |
| --- | --- |
| ![Android Add Employee dialog](docs/screenshots/android-add-employee.jpg) | ![Android Employee Details bottom sheet](docs/screenshots/android-employee-details.jpg) |

> Notice how solid green (`#0F7A43`) is used **only** for highlighted active veterans (**Rajesh Iyer**, **Ananya Deshmukh**, **Elena Rostova**, **Marcus Reid**, **Farah Siddiqui**), while inactive long-tenure employees (**Victor Alvarez**, **David Okafor**) stay on white rows with muted styling and an `Inactive` badge.  
> *(Note: the phone screenshots were captured after adding one extra local veteran entry during device testing, so the header shows `15 of 46`; a fresh `php artisan migrate --seed` loads **45** employees: `14` veterans, `33` active, `12` inactive.)*

---

## Key Features

- **Organisation login (Laravel Sanctum):** `organisations` table with unique code, users and employees scoped to one organisation, rate-limited `POST /api/login` (`5` attempts/min), `POST /api/logout`, field-specific `401` validation messages shown inline (no duplicate top banner for field errors), token persistence via `shared_preferences` (with in-memory fallback if storage fails), logout action, and automatic return to login on `401`. No sign-up or forgot-password links.
- **Backend-only business rule:** `is_highlighted = is_active AND joining_date < (today - 5 years)`. Calculated from real calendar dates (never `days / 365`) inside Laravel's `Employee` model and exposed via `EmployeeResource`. `GET /api/employees` also returns `meta.five_year_cutoff` (`YYYY-MM-DD`).
- **Full CRUD REST API:** `auth:sanctum`-protected, organisation-scoped endpoints for list, show, create, update (`PUT`/`PATCH`), and delete. Cross-organisation reads/edits/deletes return `404` to avoid probing IDs. Form Requests trim input, lowercase emails, enforce RFC + domain/TLD checks, and apply organisation-scoped email uniqueness.
- **SQLite out of the box:** No MySQL, Postgres, WAMP, or Apache server required.
- **45 realistic relative-date seed employees:** Stays accurate regardless of when you run it. Includes the core boundary cases (`Meera Kulkarni` active 8y, `Priya Nair` active 5y + 1d, `Daniel Cho` active exact 5y, `Sara Al-Mansoor` active 5y - 1d, `David Okafor` inactive 9y, `Lina Morales` joined last month) plus 30 additional employees across Engineering, Sales, Finance, Design, Product, People, Operations, Customer Success, Security, Data, Marketing, and Legal.
- **"Five-Year Line" Swiss Editorial UI:** Pure white canvas (`#FFFFFF`), ink black (`#111111`), veteran green (`#0F7A43`) reserved for highlighted veterans, bundled offline **Bricolage Grotesque** + **IBM Plex Mono** fonts, oldest-first ordering (`joining_date ASC, name ASC`), full-bleed flat rows with `44×44` initials avatars, highlighted `Active` / `Inactive` badges beneath each tenure readout, a full-width black five-year divider band labelled with the backend cutoff date, and a crisp employee details bottom sheet.
- **Search & filters:** Case-insensitive search by name, uppercase status tabs (`ALL`, `VETERANS`, `ACTIVE`, `INACTIVE`) with full-dataset counts, and a `FILTER` bottom sheet for **role (designation)** and **joining date range (`FROM` / `TO`)** with removable active-filter tags and `Clear filters`.
- **Add / Edit / Delete forms:** Auto-capitalizes words in `Full name`, `Designation`, and `Department` while typing, marks all fields required (`*`), enforces strong email + case-insensitive duplicate checks, uses a date picker (clamped to today), renders inline `422` server errors, and confirms before deleting.

---

## Repository Structure

```text
/
├── backend/              # Laravel 13 + Sanctum REST API (SQLite)
├── mobile/               # Flutter 3.41 app (Chrome & Android)
├── docs/
│   ├── SPEC.md           # Current specification
│   ├── INTERVIEW_NOTES.md# Request flow, file map, decisions & 10 interview Q&As
│   └── screenshots/      # Four real Android phone screenshots (android-*.jpg)
├── README.md
├── RUN_COMMANDS.md       # Quick copy-paste setup, run & test sheet
└── .gitignore
```

---

## Requirements

- **PHP 8.4.1+** *(verified with PHP 8.4.29)* with extensions: `pdo_sqlite`, `sqlite3`, `mbstring`, `openssl`, `curl`, `fileinfo`, `intl`, `zip`
- **Composer 2.x**
- **Flutter 3.41+** *(verified with Flutter 3.41.5 / Dart 3.11.3)*
- **Google Chrome** (for Web) and/or **Android SDK + Emulator / USB Phone** (for Android)

---

## Setup & Run

### 1. Backend (Laravel + SQLite)

```bash
cd backend
composer install
cp .env.example .env           # On PowerShell: Copy-Item .env.example .env
php artisan key:generate
touch database/database.sqlite # On PowerShell: New-Item database/database.sqlite -ItemType File -Force
php artisan migrate --seed
php artisan serve --host=127.0.0.1 --port=8000
```

> **Note for Android emulator:** Start Laravel bound to `0.0.0.0` so the emulator can reach your machine via `10.0.2.2`:
> ```bash
> php artisan serve --host=0.0.0.0 --port=8000
> ```

### 2. Frontend (Flutter — Chrome)

```bash
cd mobile
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

*(Because `shared_preferences` is a native/web plugin, stop and restart `flutter run -d chrome` after `flutter pub get` rather than only hot-reloading.)*

### 3. Frontend (Flutter — Android Emulator)

Inside an Android emulator, `127.0.0.1` points to the emulator itself. Use `10.0.2.2` to reach the host machine's Laravel server:

```bash
cd mobile
flutter pub get
flutter run -d android --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

### 4. Frontend (Flutter — Physical Android Phone via USB)

Keep Laravel listening on `127.0.0.1:8000`, forward the port over USB, and run against `127.0.0.1`:

```bash
adb reverse tcp:8000 tcp:8000
cd mobile
flutter run -d <device-id> --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

---

## Running Tests & Checks

### Backend (PHPUnit + Laravel Pint)

```bash
cd backend
php artisan test
vendor/bin/pint --test
```

Verified result: **36/36 passed (299 assertions)**, Pint **passed**.

### Frontend (Analyzer + Unit & Widget Tests)

```bash
cd mobile
flutter analyze
flutter test
```

Verified result: **`No issues found!`**, **22/22 passed**.

---

## API Overview

### Auth Endpoints

| Method | Endpoint | Auth | Rate Limit | Success | Description |
| --- | --- | --- | --- | --- | --- |
| `POST` | `/api/login` | Public | `5` / min (`org\|email\|ip`) | `200 OK` | Validates `organisation_code`, `email`, and `password`; returns Sanctum `token`, `user`, and `organisation` (field-specific `401` on mismatch, `429` on throttle) |
| `POST` | `/api/logout` | `auth:sanctum` | — | `204 No Content` | Revokes the caller's current Bearer token |

### Employee Endpoints (Require `Authorization: Bearer <token>`)

| Method | Endpoint | Success | Description |
| --- | --- | --- | --- |
| `GET` | `/api/employees` | `200 OK` | List the caller's organisation employees ordered by `joining_date ASC, name ASC`, plus `meta.five_year_cutoff` |
| `GET` | `/api/employees/{id}` | `200 OK` | Fetch a single employee in the caller's organisation (`404` if missing or another org) |
| `POST` | `/api/employees` | `201 Created` | Create employee inside the caller's organisation (returns server-computed tenure & highlight) |
| `PUT` / `PATCH` | `/api/employees/{id}` | `200 OK` | Update employee in the caller's organisation (`PATCH` allows partial fields) |
| `DELETE` | `/api/employees/{id}` | `204 No Content` | Delete employee in the caller's organisation (`404` if missing or another org) |

### Sample `GET /api/employees` Response (excerpt)

```json
{
  "data": [
    {
      "id": 6,
      "name": "Priya Nair",
      "email": "priya.nair@tenureledger.example",
      "designation": "Product Design Lead",
      "department": "Design",
      "joining_date": "2021-12-24",
      "is_active": true,
      "tenure_years": 5,
      "tenure_months": 0,
      "is_highlighted": true,
      "created_at": "2026-12-25T05:22:00.000000Z",
      "updated_at": "2026-12-25T05:22:00.000000Z"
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
      "created_at": "2026-12-25T05:22:00.000000Z",
      "updated_at": "2026-12-25T05:22:00.000000Z"
    }
  ],
  "meta": {
    "five_year_cutoff": "2021-12-25"
  }
}
```

---

## Documentation

- [docs/SPEC.md](docs/SPEC.md) — current specification (rules, auth & CRUD API contract, Five-Year Line UI design, edge cases, acceptance criteria, test plan).
- [docs/INTERVIEW_NOTES.md](docs/INTERVIEW_NOTES.md) — database-to-screen flow, file map, key engineering decisions, and 10 likely interview Q&As.
- [RUN_COMMANDS.md](RUN_COMMANDS.md) — concise setup, run, USB phone, and test commands.

---

## How I Used AI Agents

This project was built iteratively with an AI coding agent following a spec-first workflow:

1. **Environment check & specification:** Checked installed tools first (Flutter `3.41.5`, Chrome, Android SDK, Composer, Git), discovered PHP was missing from disk because `C:\wamp64` no longer existed, installed PHP `8.4.29` via `winget` with the required SQLite/Laravel extensions, and wrote `docs/SPEC.md` before coding.
2. **Phased full-stack build & commits:**
   - **Backend & tests (`329e585`, `7d715c3`):** Laravel 13 CRUD API, SQLite migrations, `Employee` calendar-date rules, Form Requests, `EmployeeResource`, CORS, factory, seeder, and frozen-date feature tests.
   - **Flutter app & tests (`b05e6f0`, `fc005a7`, `0ec3fef`):** Initial Flutter app, unit/widget tests, auto-capitalization word formatter, strong email regex validation, and case-insensitive duplicate email checks.
   - **Five-Year Line redesign (`9c90074`, `9ceaa87`, `bb81b92`):** Switched to the white/black/green Swiss editorial layout with bundled `Bricolage Grotesque` and `IBM Plex Mono` fonts, oldest-first sorting, backend `meta.five_year_cutoff` divider band with a vector triangle painter, square initials avatars, details bottom sheet, and highlighted `Active`/`Inactive` badges.
   - **Organisation login with Sanctum (`73fb6a8`, `7e7958a`, `9173990`, `95b3d02`):** Added `organisations`, `organisation_id` scoping (unique email per organisation, `404` on cross-org access), Sanctum Bearer tokens, rate-limited `POST /api/login`, `POST /api/logout`, `LoginScreen`, `shared_preferences` persistence with in-memory fallback on storage error, field-specific `401` errors shown inline without duplicating the top banner, and `AuthApiTest` + `login_widget_test.dart`.
   - **Expanded seed data & advanced filters (`732c704`, `7e934e5`):** Added 30 more relative-date employees (45 total) and a `FILTER` bottom sheet for role and joining date range filtering with removable tags.
   - **Screenshots & documentation refresh (`7bee5b3`, `21c0be9`, `01a91e3`, current docs commit):** Added `RUN_COMMANDS.md`, replaced older browser PNG captures with the four real Android phone screenshots, raised `backend/composer.json` / `composer.lock` to `"php": "^8.4.1"`, and aligned `README.md`, `RUN_COMMANDS.md`, `docs/SPEC.md`, and `docs/INTERVIEW_NOTES.md` with the current code and fresh test results (**36/36** backend, **22/22** Flutter).
3. **Real issues caught & fixed along the way:** Avoided Laravel's `before_or_equal:today` string rule so Form Requests respect `Carbon::setTestNow()`, tested the leap-year `1,826 / 365 > 5` boundary explicitly, kept `dart:io` out of shared Flutter code for Web compatibility, replaced Unicode `▲` and `→` glyphs with a `CustomPainter` triangle and `Icons.arrow_forward` to prevent missing-glyph boxes in `IBM Plex Mono` on Web, wrapped `AuthStorage.save()` in `try/catch` after catching a Chrome hot-reload `MissingPluginException`, and resolved USB phone connectivity with `adb reverse tcp:8000 tcp:8000`.
