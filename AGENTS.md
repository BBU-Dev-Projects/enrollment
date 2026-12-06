# AGENTS.md

Two independent apps in one repo. There is no root package manifest, workspace task runner, or CI config: `cd` into the app directory before running commands.

- `enrollment-api/` — Laravel 13 REST API (`/api/*`), Sanctum bearer tokens, MySQL in dev, in-memory SQLite in tests.
- `enrollment-app/` — Flutter client (Dart `^3.11.5`, Provider, Material 3), Khmer by default.
- `README.md` — setup, demo accounts, device networking, and PayWay sandbox configuration.
- `enrollment-api/AGENTS.md` / `enrollment-app/AGENTS.md` — subproject conventions; read them before editing there. The Flutter file predates the current test suite; trust the commands below.

## Where things live

- API entrypoint: `enrollment-api/public/index.php` → `bootstrap/app.php` → `routes/api.php`. Controllers split between `app/Http/Controllers/Api/` (public/student) and `Api/Admin/` (management); JSON resources live in `app/Http/Resources/`; shared response helpers are in `Api/Concerns/ApiResponses.php`.
- Flutter entrypoint: `lib/main.dart` (providers) → `lib/app.dart` (theme/locale) → `lib/screens/auth_gate.dart` (admin vs student home). Screens call providers, providers call services, services call `ApiClient.instance`.
- Tests: `enrollment-api/tests/Feature/` (most coverage) and `tests/Unit/`; `enrollment-app/test/` mirrors `lib/`.

## Commands

### API (`cd enrollment-api`)

```bash
composer install
cp .env.example .env && php artisan key:generate
php artisan migrate
php artisan storage:link
php artisan serve                     # 8000, or next free port; add --host=0.0.0.0 for LAN
php artisan db:seed --class='Database\Seeders\Demo\DemoDatabaseSeeder'

npm install --ignore-scripts           # only for the Blade/Vite views
npm run build

vendor/bin/pint --dirty --format agent # after PHP edits; never run `pint --test`
php artisan test --compact
php artisan test --compact tests/Feature/EnrollmentWorkflowTest.php --filter=test_name
vendor/bin/phpunit --filter=test_name
composer test                          # config:clear + full suite
```

`DemoDatabaseSeeder` creates `admin@example.test`, `teacher@example.test`, and `student01@example.test` (password `password`). Plain `php artisan db:seed` runs only `DemoUserSeeder` (`admin@gmail.com`, etc.) and is not the full demo dataset.

`composer run dev` starts `artisan serve` on `8000` (plus queue, logs, and Vite). The app probes ports `8000`-`8009`, so it follows whichever port Laravel chooses.

### App (`cd enrollment-app`)

```bash
flutter pub get
flutter run -d chrome
flutter run                                                   # Android emulator uses 10.0.2.2
flutter run --dart-define=API_URL=http://<LAN-IP>:8000/api   # physical device

dart format lib test
flutter analyze
flutter test
flutter test test/screens/payway_flow_test.dart
flutter test --coverage
flutter build web
```

## How the apps connect

- `AppConstants.baseUrl` reads `API_URL` and defaults to `http://127.0.0.1:8000/api`. With no override, `ApiClient.resolveBaseUrl()` probes `/api/ping` on ports `8000`-`8009` (`10.0.2.2` on Android) before the first frame and uses the first answer. An explicit `API_URL` disables probing; always include `/api`. For a physical device, serve with `--host=0.0.0.0`, pass the LAN URL, and set the API `.env` `APP_URL` to the same base URL without `/api`.
- `ApiClient.instance` is the only HTTP client. It adds the bearer token, sends JSON or multipart, and turns failures into `ApiException`. A 401 triggers `onUnauthorized` (logout) only when a token was sent, so a failed login does not log out.
- `/api/*` always returns JSON: success responses use `{success, data}` (often with a `message`); paginated lists add `meta` (`per_page` defaults to 20, capped at 100); validation errors are Laravel-style 422 JSON. Prefer the `ApiResponses` trait (`fail()`, `paginated()`, `perPage()`) over ad-hoc response shapes. Route IDs are numeric (`Route::pattern('id', '[0-9]+')`).
- After changing API `.env` values, run `php artisan config:clear`. PayWay credentials stay in the backend; Flutter `--dart-define` values are compiled into the client and are not secret storage.

## Backend invariants

- **Roles**: `student`, `teacher`, `admin`. Public registration always creates a student. `/api/admin/*` school management is `role:admin,teacher`; categories and users are `role:admin`. Inactive users cannot log in, and their existing Sanctum tokens fail immediately (`AppServiceProvider`); deactivation or another user's password reset revokes tokens.
- **Course publishing**: creation is draft-only (`is_active` must be false or omitted). Publishing requires at least one active schedule with valid dates, a teacher, and a room (the `openForEnrollment` / `readyForEnrollment` scopes). `GET /api/courses` only returns active, ready courses. Deleting a course with enrollments hides it instead of deleting history.
- **Schedule lifecycle**: `Schedule::lifecycleStatus()` returns `closed`, `needs_dates`, `completed`, `upcoming`, or `ongoing`; only `upcoming`/`ongoing` accept enrollments. Pending and approved enrollments both hold seats (`seatsTaken()`).
- **Scheduling writes**: `ScheduleManageController` uses `DB::transaction(..., 3)` with `lockForUpdate()` and rejects newly assigning an inactive teacher/room, invalid times or dates, capacity above the room or below seats taken, moving a schedule with enrollment history, and overlapping teacher/room bookings. Preserve these checks.
- **Enrollment**: only students; one active (`pending`/`approved`) enrollment per course across all schedules; the schedule must be open and not full; unique `(student_id, schedule_id)`. A rejected/dropped row for the same schedule is reused, not duplicated. Drop is only allowed for a pending enrollment with no pending or verified payments.
- **Approval**: approving an enrollment requires status `pending` and `paymentSummary()['is_fully_paid']` (verified amount >= fee). Rejection requires `remarks` and marks non-PayWay pending payments as rejected.
- **Payments**: only pending/approved enrollments; one pending payment at a time; `pending + verified` cannot exceed the course fee. Verifying the final payment auto-approves a pending enrollment. Cash uses `POST /api/payments`; PayWay uses `/api/payments/payway*`. Admins cannot manually verify or reject `aba_payway` payments.
- **PayWay**: disabled unless `ABA_PAYWAY_ENABLED=true` plus merchant ID and API key. Checkout lifetime is 15 minutes; the callback requires a valid `X-PayWay-HMAC-SHA512` and a publicly reachable URL (localhost will not work).
- **Protection rules**: referenced teachers/rooms/categories/schedules return 409 on delete. Admins cannot deactivate, demote, or delete themselves, delete/demote another admin, or delete a user with enrollment history. Resetting another user's password requires the admin's `current_password`.

## Data and files

- `teachers` is a directory table separate from `users`; schedules denormalize `teacher_name`/`room_number`, and the Teacher/Room controllers sync them on rename.
- `courses.category` references `categories.slug`, not `categories.id`. `users.password` uses the `hashed` cast; never call `Hash::make()` before saving.
- `payments.payment_method` is a string: current flows use `cash` or `aba_payway`; older rows may contain `aba`, `acleda`, or `wing`.
- `public` disk (`storage/app/public`, exposed by `storage:link`): avatars, thumbnails, announcement images. Private `local` disk (`storage/app/private`): lesson materials and cash receipts. Never expose the private disk; use the 30-minute signed `materials.download` URL or the authorized receipt stream.
- Lesson materials: max 100 lessons/course, 30 materials/lesson, 50 MB, allowed types `pdf,doc,docx,ppt,pptx,xls,xlsx,txt,zip,jpg,jpeg,png,mp4`.
- Materials unlock only for teachers/admins or students with an `approved` enrollment; public course detail intentionally omits links and download URLs.

## Frontend conventions

- Keep layers: UI in `screens/`, state in `providers/` (`ChangeNotifier`), HTTP in `services/`, domain JSON in `models/`, theme/l10n/styles in `core/`, reusable components in `widgets/`. Do not call HTTP from widgets.
- Default locale is Khmer. Wrap all user-facing strings in `context.tr(...)` and add the Khmer entry in `core/khmer_translations.dart`; before an `await`, take `context.translations` so a `BuildContext` is not retained. API identifiers and user content stay untranslated.
- Match the existing design system: white cards with a 1px `AppColors.line` border and 12px radius, filled inputs, 48px minimum buttons, flat `AppBar`. Reuse `AppColors`/`AppTheme` and shared widgets (`AppToast`, `PillNavBar`, `StatusBadge`, `PaginatedList`, `ReceiptViewer`, etc.) instead of one-off styles.
- Register app-wide providers in `main.dart`; `DevicePreview` is enabled only for web debug builds.

## Testing notes

- API feature tests typically use `LazilyRefreshDatabase`, factories, `Sanctum::actingAs()`, and fakes (`Storage::fake('local')`, `Http::fake()`). The suite runs on in-memory SQLite (PHP SQLite extension required), so no MySQL server is needed. PayWay tests enable config and call `Http::preventStrayRequests()`.
- Flutter HTTP/widget tests are offline: use `http.runWithClient` + `MockClient` from `package:http/testing.dart`, call `SharedPreferences.setMockInitialValues({})`, and reset `ApiClient.instance` token/`onUnauthorized` between tests. Do not point tests at a live API.
- No CI workflow is checked in. Before reporting done, run the narrowest test first, then `php artisan test --compact` / `flutter analyze` / `flutter test` as relevant.

## Working agreements

- Scaffold with `php artisan make:* --no-interaction`; create factories and seeders for new models. Tests: `php artisan make:test --phpunit SomeFeatureTest` (no `Feature/` prefix).
- Multipart update endpoints must accept `POST` alongside `PUT`/`PATCH` because PHP does not parse files from `PUT` multipart. Flutter's `postMultipart` always uses POST.
- Do not add top-level directories, dependencies, or documentation files without explicit approval.
- Keep code PHP 8.3-compatible: Composer allows `^8.3` even though local Boost guidelines assume PHP 8.4.
- Never commit `.env`, PayWay credentials, or tokens. Keep commit subjects concise and imperative; describe behavior, API, and configuration changes in the PR.
