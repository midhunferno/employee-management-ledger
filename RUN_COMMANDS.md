# Project Running Commands — Tenure Ledger

Quick copy-paste commands for reviewers to set up, run, and test the **Laravel 13 (Sanctum + SQLite)** backend and **Flutter 3.41** frontend (Chrome & Android).

---

## Requirements

- **PHP 8.3+** with extensions: `pdo_sqlite`, `sqlite3`, `mbstring`, `openssl`, `curl`, `fileinfo`, `intl`, `zip`
- **Composer 2.x**
- **Flutter 3.41+** (Dart 3.11+)
- **Google Chrome** (for Web) and/or **Android Emulator** (for Android)

*(No MySQL, Postgres, WAMP, or Apache server is required — the backend uses SQLite.)*

---

## Demo Login Credentials

- **Organisation Code:** `demo-org`
- **Work Email:** `admin@demo.example`
- **Password:** `password`

*(Seeded with **45 employees**: `33` active, `14` highlighted 5+ year veterans, `12` inactive.)*

---

## 1. Backend Setup & Run (Terminal 1)

### Windows (PowerShell)

```powershell
cd backend
composer install
Copy-Item .env.example .env
php artisan key:generate
New-Item -Path database/database.sqlite -ItemType File -Force
php artisan migrate --seed
php artisan serve --host=127.0.0.1 --port=8000
```

### macOS / Linux (Bash)

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate
touch database/database.sqlite
php artisan migrate --seed
php artisan serve --host=127.0.0.1 --port=8000
```

### If testing with an Android Emulator

Bind Laravel to `0.0.0.0` so the emulator can reach your host via `10.0.2.2`:

```bash
php artisan serve --host=0.0.0.0 --port=8000
```

### Optional: Reset & Re-seed Local SQLite Database

```bash
cd backend
php artisan migrate:fresh --seed
```

---

## 2. Frontend Setup & Run (Terminal 2)

### Chrome (Web)

```bash
cd mobile
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

*(The default `API_BASE_URL` is `http://127.0.0.1:8000`, so omitting `--dart-define` on Chrome also works.)*

### Android Emulator

```bash
cd mobile
flutter pub get
flutter run -d android --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

---

## 3. Run Tests & Static Checks

### Backend (PHPUnit + Laravel Pint)

```bash
cd backend
php artisan test
vendor/bin/pint --test
```

### Frontend (Flutter Analyzer + Unit & Widget Tests)

```bash
cd mobile
flutter analyze
flutter test
```

---

## 4. Production Web Build Check (Optional)

```bash
cd mobile
flutter build web
```

---

## Quick Troubleshooting

- **`php` not recognized after installing PHP:** Open a **new terminal** so Windows reloads `PATH`.
- **Token persistence / `shared_preferences` on Chrome:** Stop and restart `flutter run -d chrome` after `flutter pub get` (hot reload does not register newly added plugins).
- **Android cannot connect to API:** Confirm Laravel was started with `--host=0.0.0.0 --port=8000` and Flutter uses `--dart-define=API_BASE_URL=http://10.0.2.2:8000`.
- **Reset API routes or config cache if needed:** `php artisan optimize:clear` inside `backend/`.
