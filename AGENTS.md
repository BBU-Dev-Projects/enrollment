# AGENTS.md

Repository-wide guidance for AI coding agents working in `/Users/ingvanly/projects/enrollment`.
Subproject instructions in [`enrollment-api/AGENTS.md`](enrollment-api/AGENTS.md) (mirrored in [`enrollment-api/CLAUDE.md`](enrollment-api/CLAUDE.md)) and [`enrollment-app/AGENTS.md`](enrollment-app/AGENTS.md) remain authoritative for their respective directories and are preserved and consolidated below.

---

## 1. Project Architecture & Technology Stack

This repository is a monorepo with two decoupled applications:

| Component | Path | Stack | Responsibility |
| --- | --- | --- | --- |
| Backend API | `enrollment-api/` | Laravel 13 (`^13.17`), PHP `^8.3` (Boost targets PHP 8.4 conventions), Laravel Sanctum 4 (`^4.0`), MySQL (prod/dev) / SQLite in-memory (tests), Vite 8 + Tailwind CSS v4 (Blade return/welcome views) | REST JSON API (`/api/*`), token auth, RBAC, file/receipt storage, ABA PayWay integration |
| Client App | `enrollment-app/` | Flutter (Dart `^3.11.5`), Material 3, Provider (`^6.1.5+1`), `http`, `shared_preferences`, `image_picker`, `file_picker`, `url_launcher`, `device_preview`, `flutter_localizations` | Cross-platform (iOS, Android, Web, Desktop) app for Students, Teachers, and Admins with Khmer (`km`, default) & English (`en`) UI |

### Communication & State Flow

- **API Transport**: `enrollment-app/lib/core/api_client.dart` (`ApiClient.instance`) is the single HTTP client. It sends `Accept: application/json`, `Content-Type: application/json` (or `multipart/form-data` for uploads), and `Authorization: Bearer <token>`.
- **API Base URL**: Configured at build/run time via `--dart-define=API_URL=...` (defaults to `http://127.0.0.1:8001/api` in `enrollment-app/lib/core/constants.dart`; `enrollment-app/AGENTS.md` previously noted `8000`). Always include `/api` when overriding.
- **API Error Handling**: `ForceJsonResponse` middleware + exception configuration in `enrollment-api/bootstrap/app.php` ensure `/api/*` always returns JSON (`{ "success": false, "message": "..." }` or Laravel 422 `{ "message": "...", "errors": {...} }`). `ApiException.fromResponse` extracts the first validation error or `message`, and 401 responses with an active token trigger `ApiClient.onUnauthorized` -> `AuthProvider` logs the user out.
- **Frontend State**: `MultiProvider` in `enrollment-app/lib/main.dart` registers `LanguageProvider`, `AuthProvider`, `CatalogProvider`, `EnrollmentsProvider`, `DashboardProvider`, `AdminEnrollmentsProvider`, and `ManageCoursesProvider`.

---

## 2. Folder Structure

```text
enrollment/
├── README.md                          # Project setup, demo accounts, PayWay, DB overview
├── AGENTS.md                          # This file (root agent instructions)
├── enrollment-api/                    # Laravel 13 REST API
│   ├── AGENTS.md / CLAUDE.md          # Laravel Boost & PHP guidelines
│   ├── boost.json / .mcp.json         # Laravel Boost MCP configuration
│   ├── .claude/skills/ & .grok/skills/# Project-local Laravel/testing/Tailwind/Cloud skills
│   ├── app/
│   │   ├── Exceptions/PayWayException.php
│   │   ├── Http/
│   │   │   ├── Controllers/Api/       # Public & student controllers (Auth, Course, CourseMaterial, Enrollment, Payment, PaymentReceipt, PayWay, Profile, Schedule, Announcement)
│   │   │   ├── Controllers/Api/Admin/ # Management controllers (Dashboard, EnrollmentReview, PaymentReview, CourseManage, CourseLesson, LessonMaterial, TeacherManage, RoomManage, ScheduleManage, AnnouncementManage, CategoryManage, UserManage)
│   │   │   ├── Controllers/Api/Concerns/ApiResponses.php
│   │   │   ├── Middleware/            # CheckRole.php, ForceJsonResponse.php
│   │   │   ├── Requests/              # LoginRequest.php, RegisterRequest.php
│   │   │   └── Resources/             # Eloquent JSON Resources (User, Course, CourseLesson, LessonMaterial, Schedule, Enrollment, Payment, Announcement)
│   │   ├── Models/                    # User, Category, Course, CourseLesson, LessonMaterial, Teacher, Room, Schedule, Enrollment, Payment, Announcement
│   │   ├── Providers/AppServiceProvider.php
│   │   └── Services/PayWayService.php # ABA PayWay purchase, KHQR, checkTransaction, cancel, callback HMAC verification
│   ├── bootstrap/app.php              # Routing, middleware aliases (`role`), JSON exception rendering
│   ├── config/payway.php              # ABA PayWay env config
│   ├── database/
│   │   ├── factories/                 # Model factories for testing
│   │   ├── migrations/                # Schema & data migrations
│   │   └── seeders/                   # DatabaseSeeder, DemoUserSeeder, Demo/* (DemoDatabaseSeeder + Demo/images/)
│   ├── resources/views/               # welcome.blade.php, payway-return.blade.php
│   ├── routes/                        # api.php, web.php, console.php
│   └── tests/                         # Feature/ (20 suites) and Unit/ (PHPUnit 12)
└── enrollment-app/                    # Flutter client application
    ├── AGENTS.md                      # Flutter subproject guidelines
    ├── pubspec.yaml                   # Dependencies & NotoSansKhmer font asset
    ├── analysis_options.yaml          # flutter_lints rules (excludes build/ & platform dirs)
    ├── assets/fonts/                  # NotoSansKhmer.ttf & OFL.txt
    ├── lib/
    │   ├── main.dart                  # MultiProvider & DevicePreview (kIsWeb && kDebugMode)
    │   ├── app.dart                   # MaterialApp, locale, AppTheme.light, home: AuthGate
    │   ├── core/                      # api_client, api_exception, app_colors, app_theme, app_localizations, khmer_translations, constants, local_storage, greeting, payment_style, role_style, shift_style
    │   ├── models/                    # Dart models + fromJson/toJson
    │   ├── providers/                 # ChangeNotifier state classes
    │   ├── services/                  # Domain API services wrapping ApiClient
    │   ├── screens/
    │   │   ├── auth_gate.dart         # Splash -> LoginScreen -> AdminHomeScreen | StudentHomeScreen
    │   │   ├── auth/                  # LoginScreen, RegisterScreen
    │   │   ├── profile/               # EditProfileScreen, ChangePasswordScreen
    │   │   ├── student/               # StudentHomeScreen, CoursesTab, CourseDetailScreen, CourseMaterialsScreen, MyEnrollmentsTab, PayScreen, PayWayCheckoutScreen, PaymentHistoryScreen, AnnouncementsScreen, AnnouncementDetailScreen, ProfileTab
    │   │   └── admin/                 # AdminHomeScreen, DashboardTab, AdminEnrollmentsTab, ManageTab, ManageCoursesScreen, CourseFormScreen, CourseContentScreen, ManageSchedulesScreen, ScheduleFormScreen, ManagePaymentsScreen, PaymentReviewScreen, ManageAnnouncementsScreen, AnnouncementFormScreen, ManageSchoolResourcesScreen, SchoolResourceFormScreen, ManageCategoriesScreen, CategoryFormDialog, ManageUsersScreen, UserFormScreen
    │   └── widgets/                   # Shared UI components (PillNavBar, GradientBackground, GradientScaffold, AppToast, AppDropdownField, AuthField, AuthLayout, CourseCard, ScheduleCard, StatusBadge, PaginatedList, ReceiptViewer, UserAvatar, etc.)
    └── test/                          # Unit & widget tests mirroring lib/ (core/, models/, providers/, screens/, services/, widgets/)
```

---

## 3. Database Structure & Relationships

Defined across `enrollment-api/database/migrations/` and `enrollment-api/app/Models/`:

### Domain Tables

| Table | Key Columns | Relationships & Constraints |
| --- | --- | --- |
| `users` | `id`, `name`, `email` (unique), `phone`, `password` (hashed cast), `role` (`enum`: `student`, `teacher`, `admin`; default `student`), `is_active` (bool, default `true`), `profile_image` | `hasMany(Enrollment, 'student_id')`, `hasMany(Payment, 'verified_by')` |
| `categories` | `id`, `name` (unique), `slug` (unique) | `hasMany(Course, 'category', 'slug')` |
| `courses` | `id`, `title`, `description`, `learning_outcomes` (JSON array), `included_items` (JSON array), `preview_video_url`, `has_certificate` (bool), `category` (FK -> `categories.slug`, `restrictOnDelete`), `level`, `fee` (`decimal(10,2)`), `duration_months`, `thumbnail_image`, `is_active` (bool) | `belongsTo(Category, 'category', 'slug')`, `hasMany(Schedule)`, `hasMany(Enrollment)`, `hasMany(CourseLesson)`, `hasManyThrough(LessonMaterial, CourseLesson)`. `$with = ['categoryDefinition']` |
| `course_lessons` | `id`, `course_id` (FK `cascadeOnDelete`), `position` (int), `title`, `summary` | `belongsTo(Course)`, `hasMany(LessonMaterial)`. Indexed `(course_id, position)` |
| `lesson_materials` | `id`, `course_lesson_id` (FK `cascadeOnDelete`), `type` (`enum`: `file`, `link`), `title`, `file_path` (`local` disk), `original_name`, `mime_type`, `size`, `url` | `belongsTo(CourseLesson)` |
| `teachers` | `id`, `name`, `email` (unique nullable), `phone`, `is_active` (bool), `profile_image` | `hasMany(Schedule)`. Separate directory profile from `users` |
| `rooms` | `id`, `name` (unique, max 20), `capacity` (uint), `location`, `is_active` (bool) | `hasMany(Schedule)` |
| `schedules` | `id`, `course_id` (FK `cascadeOnDelete`), `teacher_id` (FK `restrictOnDelete`, nullable), `room_id` (FK `restrictOnDelete`, nullable), `teacher_name`, `room_number` (denormalized, synced on Teacher/Room update), `shift` (`morning`, `afternoon`, `evening`), `days` (JSON array e.g. `["Mon","Wed","Fri"]`), `start_time`, `end_time`, `max_capacity`, `start_date`, `end_date`, `is_active` (bool) | `belongsTo(Course)`, `belongsTo(Teacher)`, `belongsTo(Room)`, `hasMany(Enrollment)`. Indexed `(course_id, shift)` |
| `enrollments` | `id`, `student_id` (FK -> `users.id`, `cascadeOnDelete`), `course_id` (FK `cascadeOnDelete`), `schedule_id` (FK `cascadeOnDelete`), `status` (`enum`: `pending`, `approved`, `rejected`, `dropped`), `enrolled_date`, `remarks` | `belongsTo(User, 'student_id')`, `belongsTo(Course)`, `belongsTo(Schedule)`, `hasMany(Payment)`. Unique constraint on `(student_id, schedule_id)` |
| `payments` | `id`, `enrollment_id` (FK `cascadeOnDelete`), `amount` (`decimal(10,2)`), `payment_method` (`varchar(30)`: `cash`, `aba_payway`, legacy `aba`/`acleda`/`wing`), `receipt_image` (`local` disk path), `status` (`enum`: `pending`, `verified`, `rejected`, `cancelled`), `verified_by` (FK -> `users.id`, `nullOnDelete`), `paid_at`, `gateway_transaction_id` (unique nullable), `gateway_status`, `gateway_reference`, `gateway_checkout_url`, `gateway_deeplink`, `gateway_qr_string`, `gateway_qr_image` (`mediumText`), `gateway_checked_at`, `checkout_expires_at` | `belongsTo(Enrollment)`, `belongsTo(User, 'verified_by')` |
| `announcements` | `id`, `title`, `content`, `image` (`public` disk path), `is_active` (bool) | Standalone school news items |

Infrastructure tables: `personal_access_tokens` (Sanctum), `sessions`, `cache`, `cache_locks`.

### File Storage Disks (`enrollment-api/config/filesystems.php`)

- **`public` disk** (`storage/app/public`, served via `/storage/...` symlink): User avatars (`profiles/`), teacher avatars (`teachers/`), course thumbnails (`thumbnails/`), announcement images (`announcements/`).
- **`local` (private) disk** (`storage/app/private`): Lesson material files (`materials/`, served via signed URL `GET /api/materials/{id}/download`) and cash payment receipts (`receipts/`, streamed by `GET /api/payments/{id}/receipt` with auth checks).

---

## 4. Existing Features & Business Logic

### Course Catalog & Content
- **Draft-first publishing**: `POST /api/admin/courses` requires `is_active` to be `false`/omitted (`Create the course as a draft, add a schedule, then publish it`). Publishing (`is_active = true` via update) requires `Course::readyForEnrollment()`—at least one schedule that is `is_active`, has `start_date <= end_date` with `end_date >= today()`, and has both a `teacher` and `room`.
- **Public listing**: `GET /api/courses` only returns active courses that pass `readyForEnrollment()`, filterable by `category`, `level`, and `search`.
- **Soft-hiding on delete**: `DELETE /api/admin/courses/{id}` sets `is_active = false` if enrollments exist; otherwise hard-deletes the course, thumbnail, lessons, and private material files.
- **Course outline & materials**: Public `GET /api/courses/{id}` returns lesson titles/summaries (`CourseLessonResource` with `unlocked = false`) without file download URLs or links. `GET /api/courses/{id}/materials` unlocks `url` and 30-minute signed `download_url` for teachers, admins, or students with an `approved` enrollment in that course. Max 100 lessons/course, max 30 materials/lesson. Allowed material files: `pdf,doc,docx,ppt,pptx,xls,xlsx,txt,zip,jpg,jpeg,png,mp4` up to 50 MB.

### Scheduling & Resources
- **Lifecycle status** (`Schedule::lifecycleStatus()`): `closed` (`!is_active`), `needs_dates` (missing `start_date`/`end_date`), `completed` (`end_date < today()`), `upcoming` (`start_date > today()`), `ongoing` (`start_date <= today() <= end_date`). Only `upcoming` and `ongoing` accept enrollments (`acceptsEnrollment()`).
- **Conflict & capacity enforcement** (`ScheduleManageController`): Uses `DB::transaction(..., 3)` with `lockForUpdate()` to enforce: active teacher/room (unless keeping existing assignment), `end_time > start_time`, `end_date >= start_date`, `max_capacity <= room.capacity`, `max_capacity >= seatsTaken()`, no moving a schedule with enrollments to another course, and no overlapping day/time/date-range bookings for the same `teacher_id` or `room_id`.
- **Seat counting**: Both `pending` and `approved` enrollments hold a seat (`seatsTaken()`).
- **Deletion protection**: Teachers, rooms, categories, and schedules cannot be deleted if referenced by schedules/courses/enrollments (returns `409`). Updating a teacher's `name` or room's `name` cascades to denormalized `schedules.teacher_name` / `schedules.room_number`.

### Enrollment Lifecycle
- **Create** (`POST /api/enrollments`, students only): Locks the schedule row. Checks course `is_active`, `schedule.acceptsEnrollment()`, no existing `pending`/`approved` enrollment for the same student + `course_id` (409), and `!schedule.isFull()` (409). If a previous `rejected`/`dropped` row exists for `(student_id, schedule_id)`, reuses and resets that row to `pending` (respecting the unique index).
- **Drop** (`POST /api/enrollments/{id}/drop`): Student can drop only their own `pending` enrollment when no `verified` or `pending` payments exist.
- **Review** (`POST /api/admin/enrollments/{id}/approve|reject`): Approval requires `status === 'pending'` and `paymentSummary()['is_fully_paid']` (`verified >= fee` in cents). Rejection requires `remarks` and marks any non-PayWay `pending` payments as `rejected`.

### Payments (Cash & ABA PayWay)
- **Rules**: Only `pending` or `approved` enrollments accept payments. Only one `pending` payment per enrollment is allowed at a time. `pending + verified` amounts cannot exceed `course.fee`.
- **Cash (`POST /api/payments`)**: Student submits cash payment (with optional receipt image stored on `local` disk). Student can withdraw a `pending` cash payment via `POST /api/payments/{id}/cancel` (`status = 'cancelled'`). Teacher/admin manually verifies (`POST /api/admin/payments/{id}/verify`) or rejects with remarks appended to `enrollment.remarks` (`POST /api/admin/payments/{id}/reject`).
- **Auto-approval**: Whenever a payment is verified (either manually for cash or by PayWay gateway approval) and `enrollment.status === 'pending'` and `is_fully_paid` is true, the enrollment automatically transitions to `approved`.
- **ABA PayWay (`PayWayController` + `PayWayService`)**:
  - Enabled when `ABA_PAYWAY_ENABLED=true` with merchant ID & API key (`GET /api/payments/options`).
  - `POST /api/payments/payway` creates/reuses an `aba_payway` pending payment (`gateway_transaction_id` 20 chars, 15-min `checkout_expires_at`) and calls PayWay `purchase` (`abapay_khqr_deeplink`), saving `gateway_checkout_url`, `gateway_deeplink`, `gateway_qr_string`, `gateway_qr_image`.
  - Flutter's `PayWayCheckoutScreen` displays the KHQR/deeplink/countdown, polls `POST /api/payments/{id}/payway/check` every 5 seconds and on app resume, and supports `POST /api/payments/{id}/payway/cancel`.
  - `POST /api/payway/callback` validates `X-PayWay-HMAC-SHA512` (timing-safe HMAC-SHA512) and refreshes transaction status via PayWay `check-transaction-2`.
  - Admin cannot manually verify/reject `aba_payway` payments (`409`).

### Announcements, Profile & Localization
- **Announcements**: Public `/api/announcements` shows `is_active = true` only; `/api/admin/announcements` manages all.
- **Localization**: Flutter app defaults to Khmer (`Locale('km')`) via `LanguageProvider` and `AppLocalizations` (`context.tr(...)` backed by `lib/core/khmer_translations.dart`) with `NotoSansKhmer` font fallback. Only UI strings are translated; API identifiers and user-generated content stay intact.

---

## 5. Authentication, Roles & Permissions

### Authentication
- **Token auth**: Laravel Sanctum personal access tokens (`Authorization: Bearer <token>`).
- **Active user enforcement**: `AuthController::login` blocks inactive users (`403`), and `AppServiceProvider::boot` registers `Sanctum::authenticateAccessTokensUsing` so tokens belonging to deactivated users (`!is_active`) immediately fail authentication (`401`).
- **Session management**: Updating a user's `is_active` to `false` or resetting another user's password via `UserManageController` revokes all their Sanctum tokens (`$user->tokens()->delete()`).
- **Rate limits**: `POST /api/auth/login` (`10/min`), `POST /api/me/password` (`5/min`), `GET /api/materials/{id}/download` (`signed` + `60/min`), `POST /api/payway/callback` (`120/min`), PayWay store (`20/min`), check (`30/min`), cancel (`10/min`), cash cancel (`10/min`).

### Roles (`users.role`: `student` | `teacher` | `admin`)
*(Note: migration `2026_11_26_154338` replaced legacy `staff` role with `teacher`; Flutter `User.fromJson` still maps `'staff'` -> `'teacher'` defensively.)*

| Capability / Route Group | Public | `student` | `teacher` | `admin` |
| --- | --- | --- | --- | --- |
| Ping, categories, active courses/schedules/announcements, signed material download, PayWay callback | Yes | Yes | Yes | Yes |
| Register (`POST /api/auth/register` always creates `student`) | Yes | — | — | — |
| Profile (`/api/me`, `/api/me/password`), logout | — | Yes | Yes | Yes |
| Enroll (`POST /api/enrollments`), drop, submit/cancel payments, PayWay checkout | — | Yes (own) | Blocked (`403`) | Blocked (`403`) |
| View own enrollments, payments, payment receipts | — | Yes (own) | Own only (receipts: all) | Own only (receipts: all) |
| View unlocked course materials (`/api/courses/{id}/materials`) | — | Approved students only | Yes (all) | Yes (all) |
| School management (`/api/admin/*` with `role:admin,teacher`): dashboard, review enrollments/payments, manage courses/lessons/materials/teachers/rooms/schedules/announcements | — | Blocked (`403`) | Yes | Yes |
| Category & User management (`/api/admin/categories*`, `/api/admin/users*` with `role:admin`) | — | Blocked (`403`) | Blocked (`403`) | Yes |

### Admin Self-Protection Rules (`UserManageController`)
- Admins cannot deactivate themselves, change their own role, delete themselves, or delete/demote any `admin` account (`409`).
- Users with enrollment history cannot be deleted (`409`).
- Resetting a user's password via `UserManageController::update` requires `current_password` verification.

---

## 6. Coding Conventions & UI Design System

### PHP / Laravel Conventions (preserved from `enrollment-api/AGENTS.md`)
- Always use curly braces for control structures, even single-line bodies.
- Use PHP 8 constructor property promotion (e.g., `public function __construct(private PayWayService $payway) {}`). Do not leave empty zero-parameter `__construct()` methods unless private.
- Use explicit return type declarations and parameter type hints on all methods.
- Use TitleCase for Enum keys.
- Prefer PHPDoc blocks over inline comments; use array shape type definitions in PHPDoc where helpful. Only add inline comments for non-obvious invariants.
- Use `php artisan make:... --no-interaction` to scaffold files; use `ApiResponses` trait (`fail()`, `paginated()`, `perPage()`), Eloquent API Resources, and `route()`.
- Cast `User::$casts['password'] = 'hashed'` — never call `Hash::make()` before saving through `User`.
- Multipart updates (file uploads) accept `POST` alongside `PUT`/`PATCH` because PHP does not parse files from `PUT` `multipart/form-data`.
- Stick to existing directory structure and dependencies; check sibling files before creating new ones.
- After modifying PHP files, run `vendor/bin/pint --dirty --format agent` (or `vendor/bin/pint --format agent`). Do not run `pint --test`.

### Dart / Flutter Conventions (preserved from `enrollment-app/AGENTS.md`)
- Two-space indentation (`dart format`), `flutter_lints` (`analysis_options.yaml`).
- File names: `snake_case.dart` with standard suffixes (`_screen.dart`, `_provider.dart`, `_service.dart`, `_tab.dart`).
- Symbols: `UpperCamelCase` classes/enums, `lowerCamelCase` members, `_` prefix for private members.
- Layer separation: UI in `lib/screens/` & `lib/widgets/`, state in `lib/providers/` (`ChangeNotifier` with loading/error handling), HTTP in `lib/services/` -> `ApiClient`, domain JSON models in `lib/models/`, theme/l10n/styles in `lib/core/`.
- Keep reusable styling in `lib/core/` (`payment_style.dart`, `role_style.dart`, `shift_style.dart`) and reusable components in `lib/widgets/`.
- Wrap all user-facing UI strings with `context.tr(...)` (or `context.translations.tr` before async gaps so `BuildContext` is not retained across awaits) and add Khmer translations in `lib/core/khmer_translations.dart`.

### Flutter UI Design System (`AppColors` & `AppTheme.light`)
- **Color Palette** (`lib/core/app_colors.dart`): Neutral light theme with high-contrast charcoal accents:
  - `primary` / `ink`: `#181B22`
  - `muted`: `#717680`
  - `background`: `#FFFFFF` (`Colors.white`)
  - `surface`: `#F6F7F9`
  - `line`: `#E5E7EB`
  - `selected`: `#F0F1F3`
  - Semantic status colors: `success` `#067647`, `error` `#B42318`, `warning` `#C05600`
- **Typography**: Material 3 defaults with `fontFamilyFallback: ['NotoSansKhmer']`; `headlineSmall` (24px w700, -0.5 tracking), `titleLarge` (20px w600, -0.3 tracking), `AppBar` title (18px w600).
- **Components**:
  - Flat white `AppBar` (`elevation: 0`, `scrolledUnderElevation: 0`, `centerTitle: false`).
  - Cards: white background, `elevation: 0`, 1px `AppColors.line` border, `12px` radius.
  - Inputs: filled (`AppColors.surface`), `12px` radius, `FloatingLabelBehavior.always`, `1px` `AppColors.line` border (`1.5px` `primary` when focused).
  - Buttons: `FilledButton` / `OutlinedButton` min height `48px`, `12px` radius.
  - Dialogs: `16px` radius, fixed `480px` width constraint (`800px` for `ReceiptViewer`).
  - Navigation: `PillNavBar` floating pill bottom bar with `NavigationDestinationLabelBehavior.onlyShowSelected`.
  - Feedback: `AppToast` (floating `SnackBar` with status icon and close icon) and `ErrorBanner` / `showConfirmationDialog`.

---

## 7. Testing & Build Commands

### Backend (`enrollment-api/`)
Uses an in-memory SQLite database configured in `enrollment-api/phpunit.xml` (requires PHP SQLite extension).

```bash
# Setup & local server
composer install
cp .env.example .env
php artisan key:generate
php artisan migrate
php artisan storage:link
php artisan serve --port=8001        # or --host=0.0.0.0 --port=8001 for LAN devices
php artisan db:seed --class='Database\Seeders\Demo\DemoDatabaseSeeder'

# Vite frontend assets (Blade views)
npm install --ignore-scripts
npm run build                        # or `npm run dev` / `composer run dev`

# Formatting & Tests
vendor/bin/pint --dirty --format agent
php artisan test --compact
php artisan test --compact tests/Feature/EnrollmentWorkflowTest.php --filter=testName
vendor/bin/phpunit --filter=testName
composer test                        # clears config cache then runs `php artisan test`
```

### Frontend (`enrollment-app/`)
Note: `enrollment-app/test/` contains unit, provider, model, service, and widget/screen tests (an older note in `enrollment-app/AGENTS.md` predates this suite). Keep automated tests independent of a live API.

```bash
# Dependencies & Run
flutter pub get
flutter run -d chrome --dart-define=API_URL=http://127.0.0.1:8001/api
flutter run --dart-define=API_URL=http://10.0.2.2:8001/api    # Android emulator

# Format, Analyze, Test & Build
dart format lib test
flutter analyze
flutter test
flutter test test/screens/payway_flow_test.dart
flutter test --coverage
flutter build web
```

---

## 8. Relevant Installed Agent Skills

### Project-Local Skills (`enrollment-api/.claude/skills/` & `enrollment-api/.grok/skills/`)
Activate these when working in `enrollment-api/`:
- **`laravel-best-practices`**: Laravel 13 architecture, routing, validation, Eloquent, security, and performance patterns.
- **`testing-best-practices`**: PHPUnit feature/unit test design, factories, isolation, and assertions.
- **`tailwindcss-development`**: Tailwind CSS v4 (`@tailwindcss/vite`) conventions for Blade views (`resources/css/app.css`, `resources/views/`).
- **`deploying-to-cloud`**: Laravel Cloud deployment & `./vendor/bin/cloud` CLI workflows.
- **`infer-conventions`**: Sweeping codebase conventions into `.ai/rules` (*only invoke when the user explicitly requests convention inference*).

### Global User / Built-in Skills (`~/.gemini/config/skills/` & `~/.gemini/antigravity-cli/builtin/skills/`)
Activate when applicable:
- **`brainstorming`** / **`writing-plans`** / **`executing-plans`**: Required workflow for designing features, planning multi-step tasks, and executing plans inline.
- **`test-driven-development`**: Follow TDD (write failing test first) when implementing features or bugfixes.
- **`verification-before-completion`**: Run actual verification commands (`php artisan test`, `flutter analyze`, `flutter test`, `pint`) before claiming completion.
- **`requesting-code-review`**: Dispatch a review after major features or before merging.
- **`frontend-design`**: Intentional UI design guidance when creating new screens or reshaping layouts (aligning with existing `AppTheme` / `AppColors`).
- **`run-workflow`**: Python workflow orchestration for large multi-file/parallel agent fan-outs.

---

## 9. Development Guidelines

1. **Preserve Conventions & Structure**: Do not create new top-level directories or add dependencies without user approval. Check sibling controllers/screens/tests before adding new ones.
2. **Use Artisan & Existing Helpers**: Scaffold Laravel classes with `php artisan make:* --no-interaction`. Use `ApiResponses` in admin/API controllers, `ApiClient` in Flutter services, and existing shared widgets in `enrollment-app/lib/widgets/`.
3. **Database & Migration Safety**: Inspect schema before writing migrations. Create model factories/seeders for new models. Use `DB::transaction(..., 3)` with `lockForUpdate()` for seat capacity, schedule conflicts, enrollment state transitions, and payment balances. Never expose private `local` disk files publicly—stream via authorized controllers or temporary signed URLs.
4. **Laravel Boost MCP Tools**: When Boost MCP is active, prefer `database-schema`, `database-query`, `search-docs`, `get-absolute-url`, and `browser-logs` over ad-hoc tinker scripts. If `.ai/rules` is added in the future, read `.ai/rules/index.md` and matching rules before editing.
5. **Security & Secrets**: Never commit `.env`, API keys (`ABA_PAYWAY_API_KEY`), or tokens. Remember `--dart-define` values in Flutter are compiled into client builds and are not secret storage.
6. **Testing & Verification**: Prefer PHPUnit feature tests (`php artisan make:test --phpunit SomeFeatureTest`, without `Feature/` prefix) with factories over tinker scripts. Keep Flutter tests offline/mocked without a live backend, mirroring `lib/` under `test/*_test.dart`. Always run `vendor/bin/pint --dirty --format agent`, `php artisan test --compact`, `flutter analyze`, and `flutter test` relevant to your changes before reporting completion.
7. **Git & PR Hygiene**: Write concise, imperative commit subjects (e.g., `Fix enrollment status refresh`). Document behavior changes, validation output, API/config dependencies, and UI screenshots in PRs. Only create documentation files when explicitly requested by the user.
