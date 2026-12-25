# Tenure Ledger — Employee Management App

A clean, full-stack **Employee Management** application built with **Laravel 13 (PHP + SQLite)** and **Flutter 3.41 (Chrome & Android)**. It provides **full CRUD** (Create, Read, Update, Delete) and visually highlights **active employees with strictly more than 5 years of tenure** — with all tenure and highlight rules calculated strictly on the backend.

## Screenshots

### Desktop (3 columns — 1440px)
![Tenure Ledger desktop view](docs/screenshots/desktop-ledger.png)

### Tablet (2 columns — 860px)
![Tenure Ledger tablet view](docs/screenshots/tablet-two-columns.png)

### Phone (1 column — 360px)
![Tenure Ledger mobile 360px view](docs/screenshots/mobile-360.png)

> Notice how green (`#E4F4E8` surface, `#1B7F4B` border & timeline, `"5+ Year Veteran"` badge) appears **only** on highlighted veterans: **Priya Nair** (`5y 0m` + 1 day) is highlighted, while **Daniel Cho** (exact `5y 0m`), **Sara Al-Mansoor** (`4y 11m`), and **David Okafor** (inactive `9y 0m`) are not.

---

## Key Features

- **Backend-only business rule:** `is_highlighted = is_active AND joining_date < (today - 5 years)`. Calculated from real calendar dates (never `days / 365`) inside Laravel's `Employee` model and exposed via `EmployeeResource`.
- **Full CRUD REST API:** `GET /api/employees`, `GET /api/employees/{id}`, `POST /api/employees`, `PUT/PATCH /api/employees/{id}`, `DELETE /api/employees/{id}` with Form Request validation, email normalization, mass-assignment safety, and CORS for local Flutter Web.
- **SQLite out of the box:** No MySQL or Postgres server required.
- **15 realistic relative-date seed employees:** Stays accurate regardless of the date you run it, including active 8y, active 5y + 1d, active exact 5y, active 5y - 1d, inactive 9y, and joined last month.
- **"Tenure Ledger" Flutter UI:** Warm off-white (`#F6F3EC`), deep ink (`#14213D`), bundled offline `Space Grotesk` + `Inter` fonts, KPI header (`Total`, `Active`, `5+ Year Veterans`), search by name, neutral filter chips (`All`, `Veterans`, `Active`, `Inactive`), animated `0–10y` tenure timelines with centered `5y` marker, Add/Edit/Delete dialogs with inline `422` validation errors, responsive 1/2/3-column equal-height layout, and friendly loading/empty/error + Retry states.

---

## Repository Structure

```text
/
├── backend/              # Laravel 13 REST API (SQLite)
├── mobile/               # Flutter 3.41 app (Chrome & Android)
├── docs/
│   ├── SPEC.md           # Specification (updated for full CRUD before coding)
│   ├── INTERVIEW_NOTES.md# Request flow, file map, decisions & 10 interview Q&As
│   └── screenshots/      # Live Chrome screenshots (desktop, tablet, 360px phone)
├── README.md
└── .gitignore
```

---

## Requirements

- **PHP 8.3+** *(verified with PHP 8.4.29)* with extensions: `pdo_sqlite`, `sqlite3`, `mbstring`, `openssl`, `curl`, `fileinfo`, `intl`, `zip`
- **Composer 2.x**
- **Flutter 3.41+** *(verified with Flutter 3.41.5 / Dart 3.11.3)*
- **Google Chrome** (for Web) and/or **Android SDK + Emulator** (for Android)

---

## Setup & Run

### 1. Backend (Laravel + SQLite)

```bash
cd backend
composer install
cp .env.example .env          # On PowerShell: Copy-Item .env.example .env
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

*(The default `API_BASE_URL` is `http://127.0.0.1:8000`, so omitting `--dart-define` on Chrome also works.)*

### 3. Frontend (Flutter — Android Emulator)

Inside an Android emulator, `127.0.0.1` points to the emulator itself. Use `10.0.2.2` to reach the host machine's Laravel server:

```bash
cd mobile
flutter pub get
flutter run -d android --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

---

## Running Tests & Checks

### Backend (PHPUnit + Laravel Pint)
```bash
cd backend
php artisan test
vendor/bin/pint --test
```
Verified result: **21/21 passed (186 assertions)**, Pint **passed**.

### Frontend (Analyzer + Unit & Widget Tests)
```bash
cd mobile
flutter analyze
flutter test
```
Verified result: **`No issues found!`**, **13/13 passed**.

---

## API Overview

| Method | Endpoint | Success | Description |
| --- | --- | --- | --- |
| `GET` | `/api/employees` | `200 OK` | List all employees ordered by `joining_date ASC, name ASC` |
| `GET` | `/api/employees/{id}` | `200 OK` | Fetch a single employee (`404` if missing) |
| `POST` | `/api/employees` | `201 Created` | Create employee (returns server-computed tenure & highlight) |
| `PUT` / `PATCH` | `/api/employees/{id}` | `200 OK` | Update employee (`PATCH` allows partial fields) |
| `DELETE` | `/api/employees/{id}` | `204 No Content` | Delete employee (`404` if missing) |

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
  ]
}
```

---

## Documentation

- [docs/SPEC.md](docs/SPEC.md) — full specification (goal, rules, CRUD API contract, UI design, edge cases, acceptance criteria, test plan).
- [docs/INTERVIEW_NOTES.md](docs/INTERVIEW_NOTES.md) — database-to-screen flow, file map, key trade-offs, and 10 likely interview Q&As.

---

## How I Used AI Agents

This project was built iteratively with an AI coding agent following a spec-first workflow:

1. **Environment check & specification:** The agent checked installed tools first (finding Flutter `3.41.5`, Chrome, Android SDK, Composer, and Git, and discovering PHP was missing because `C:\wamp64` no longer existed on disk), checked Laravel's current stable release (`13.x`, PHP `8.3+`), and drafted `docs/SPEC.md` before writing any code.
2. **Scope update before coding:** When I requested full CRUD, the agent updated `docs/SPEC.md` first rather than silently diverging from the spec.
3. **Phased build & commits:** The agent installed PHP `8.4.29` via `winget`, enabled required extensions in `php.ini`, then built and committed each phase separately after verifying it:
   - **Backend (`329e585`):** Laravel 13 CRUD API, SQLite migration, `Employee` model rules, Form Requests, Resource, CORS, factory, and 15-row relative-date seeder; smoke-tested against a live local server.
   - **Backend tests (`7d715c3`):** 19 frozen-date feature tests + Pint check (`21/21` passing).
   - **Flutter app (`b05e6f0`):** "Tenure Ledger" UI with bundled `Space Grotesk` and `Inter` fonts, `ChangeNotifier`, `http`, CRUD dialogs, `flutter analyze` clean, and Web release build verified.
   - **Flutter tests (`fc005a7`):** Unit and widget tests covering backend-trust rules, highlighting, filtering, CRUD + `422`, states, and `360px` layout (`13/13` passing).
   - **Docs & screenshots:** Captured real headless Chrome screenshots against the running Laravel API and wrote `README.md` and `docs/INTERVIEW_NOTES.md`.
4. **Real issues caught during verification:** Avoiding `before_or_equal:today` so Form Requests honor `Carbon::setTestNow()`, explicitly testing the leap-year `1826 / 365 > 5` boundary, keeping `dart:io` out of shared Flutter code for Web compatibility, adjusting Windows Chrome's ~`500px` minimum window width using a local `360px` iframe to capture an unclipped `360px` screenshot, and increasing desktop capture height from `1080px` to `1200px` so row 3's footer buttons were not cropped.
