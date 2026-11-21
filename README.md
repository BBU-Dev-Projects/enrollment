# Computer Center & English Language School: Enrollment System

A mobile-first enrollment system for a school that teaches **computer** and **English** courses.
Students browse courses, enroll in a class schedule and pay by uploading a receipt. Staff and
admins review enrollments and payments and manage courses, schedules, announcements and users.

| Part | Technology |
|---|---|
| Backend (REST API) | Laravel (PHP) + MySQL, **Laravel Sanctum** token authentication |
| Mobile / web app | Flutter (Dart), run in Chrome during development, Provider for state management |
| Database | MySQL, database name `enrollment_sys_db` |

---

## Quick start (after cloning)

Follow these steps in order. It takes about 10 minutes the first time.

### 0. What you need installed

| Tool | Check with |
|---|---|
| PHP 8.2 or newer | `php -v` |
| Composer | `composer -V` |
| MySQL (XAMPP, Laragon or MySQL Server) | start it, then open phpMyAdmin or the MySQL shell |
| Flutter SDK (stable) | `flutter doctor` |
| Google Chrome | already installed on most machines |

### 1. Clone the project

```bash
git clone https://github.com/Scheasa/enrollment.git
cd enrollment
```

You will see two folders: `enrollment-sys-api` (backend) and `enrollment_sys_app` (Flutter app).

### 2. Create the database

In MySQL (or phpMyAdmin) create an **empty** database named:

```
enrollment_sys_db
```

### 3. Start the backend (Terminal 1)

```bash
cd enrollment-sys-api
composer install
cp .env.example .env
```

On Windows Command Prompt use `copy .env.example .env` instead of `cp`.
Open `.env` and check these lines match your MySQL (XAMPP default has an empty password):

```
DB_DATABASE=enrollment_sys_db
DB_USERNAME=root
DB_PASSWORD=
APP_URL=http://127.0.0.1:8000
```

Then run:

```bash
php artisan key:generate
php artisan migrate --seed
php artisan storage:link
php artisan serve
```

Leave this terminal open. Test it in the browser: `http://127.0.0.1:8000/api/ping` must show
`{"message":"API is running"}`.

### 4. Start the app (Terminal 2)

```bash
cd enrollment_sys_app
flutter pub get
flutter run -d chrome
```

### 5. Log in with a demo account

| Role | Email | Password |
|---|---|---|
| Admin | `admin@cclang.edu.kh` | `Admin@12345` |
| Staff | `staff@cclang.edu.kh` | `Staff@12345` |
| Student | `student@cclang.edu.kh` | `Student@12345` |

### 6. (Optional) Test the API with Postman

Import `docs/postman/Enrollment-System-API.postman_collection.json`, send the three Login
requests in folder **01 Auth and Profile**, then run any folder. Details are in section 9.

### Something went wrong?

| Symptom | Fix |
|---|---|
| `could not find driver` or `SQLSTATE` error | Enable `pdo_mysql` in `php.ini`, and make sure MySQL is running and the database exists |
| `No application encryption key` | Run `php artisan key:generate` |
| `Access denied for user 'root'` | Fix `DB_USERNAME` / `DB_PASSWORD` in `.env` |
| App says "Cannot reach the server" | `php artisan serve` is not running, or the address is not `127.0.0.1:8000` |
| Images do not show | Run `php artisan storage:link` and keep `APP_URL` the same as the address you serve on |
| Changes to `.env` ignored | Stop and start `php artisan serve` again |
| Want a clean start | `php artisan migrate:fresh --seed` |

More fixes are in section 11.

---

## 1. Features

### Student
- Register, log in and log out (token based)
- Browse courses with category filter and search, open course details and pick a class schedule
- Enroll (one seat is held while the request is pending or approved) and drop a course
- See enrollment status: pending, approved, rejected, dropped, with the staff note
- **Pay for a course**: choose ABA, ACLEDA, Wing or Cash, enter an amount (part payments allowed), attach a receipt screenshot
- See payment progress (paid / fee / balance), payment history and the reason when a payment is rejected
- View announcements, edit profile (name, phone, photo) and change password

### Staff
- Dashboard: pending requests, enrollment counts, revenue, payments waiting for review
- Review enrollments (approve or reject with a note)
- **Verify or reject payments** after checking the receipt image
- Manage courses (with thumbnail, hide or show), schedules and announcements

### Admin (everything staff can do, plus)
- **Manage users**: search, filter by role, create, edit (including role and password reset) and delete accounts

---

## 2. Project folder structure

```
enrollment-sys-api/                  Laravel backend
├── app/
│   ├── Http/
│   │   ├── Controllers/Api/
│   │   │   ├── AuthController.php           register, login, logout
│   │   │   ├── ProfileController.php        /me, edit profile, change password
│   │   │   ├── CourseController.php         public course list and detail
│   │   │   ├── ScheduleController.php       public schedule detail
│   │   │   ├── AnnouncementController.php   public announcements
│   │   │   ├── EnrollmentController.php     student's own enrollments
│   │   │   ├── PaymentController.php        student's own payments (receipt upload)
│   │   │   ├── Admin/
│   │   │   │   ├── DashboardController.php
│   │   │   │   ├── EnrollmentReviewController.php
│   │   │   │   ├── PaymentReviewController.php
│   │   │   │   ├── CourseManageController.php
│   │   │   │   ├── ScheduleManageController.php
│   │   │   │   ├── AnnouncementManageController.php
│   │   │   │   └── UserManageController.php      (admin only)
│   │   │   └── Concerns/ApiResponses.php    shared JSON helpers (fail, paginated)
│   │   ├── Middleware/
│   │   │   ├── ForceJsonResponse.php        every /api answer is JSON
│   │   │   └── CheckRole.php                role:admin,staff / role:admin
│   │   ├── Requests/                        LoginRequest, RegisterRequest
│   │   └── Resources/                       JSON shapes: User, Course, Schedule,
│   │                                        Announcement, Enrollment, Payment
│   └── Models/                              User, Course, Schedule, Enrollment,
│                                            Payment, Announcement
├── bootstrap/app.php                        middleware aliases, JSON error handling
├── database/
│   ├── migrations/                          6 business tables + Sanctum token table
│   └── seeders/                             demo users, courses, schedules, announcements
├── routes/api.php                           all API routes
└── storage/app/public/                      uploaded images (see "Uploaded files")
    ├── profiles/  thumbnails/  announcements/  receipts/

enrollment_sys_app/                  Flutter app
├── lib/
│   ├── main.dart                    app start, providers, device_preview
│   ├── app.dart                     MaterialApp + theme
│   ├── core/                        ApiClient (token + errors), ApiException, constants,
│   │                                colors, theme, local storage, style helpers
│   ├── models/                      User, Course, Schedule, Enrollment, Payment,
│   │                                Announcement, DashboardStats ...
│   ├── services/                    one class per API area (auth, course, enrollment,
│   │                                payment, profile, user/course/schedule/announcement manage ...)
│   ├── providers/                   state: Auth, Catalog, Enrollments, Dashboard,
│   │                                AdminEnrollments, ManageCourses
│   ├── widgets/                     reusable UI: gradient scaffold, pill nav bar,
│   │                                course card, badges, receipt viewer ...
│   └── screens/
│       ├── auth_gate.dart           decides: login, student home or admin home
│       ├── auth/                    login, register
│       ├── student/                 home, courses, course detail, my enrollments,
│       │                            pay, payment history, profile
│       ├── profile/                 edit profile, change password
│       └── admin/                   home, dashboard, enrollments, manage hub,
│                                    payments, courses, schedules, announcements, users
└── pubspec.yaml
```

**How the Flutter code is layered:** `screens` show UI, `providers` hold state, `services`
call the API through the single `ApiClient`, and `models` turn JSON into Dart objects.
Screens never call HTTP directly.

---

## 3. Database

Database: **`enrollment_sys_db`** (MySQL). Full diagram: [`docs/erd.png`](docs/erd.png)

![ERD](docs/erd.png)

### Tables

| Table | Purpose | Key columns |
|---|---|---|
| `users` | Students, staff and admins | `name`, `email` (unique), `phone`, `password` (hashed), `role` = student / staff / admin, `profile_image` |
| `courses` | What the school teaches | `title`, `description`, `category` = computer / english, `level`, `fee` (USD), `duration_months`, `thumbnail_image`, `is_active` |
| `schedules` | A class offering of a course | `course_id`, `teacher_name`, `room_number`, `shift` = morning / afternoon / evening, `days` (JSON, e.g. `["Mon","Wed"]`), `start_time`, `end_time`, `max_capacity` |
| `enrollments` | A student's seat in a schedule | `student_id`, `course_id`, `schedule_id`, `status` = pending / approved / rejected / dropped, `enrolled_date`, `remarks`. Unique on (`student_id`, `schedule_id`) |
| `payments` | Receipts uploaded for an enrollment | `enrollment_id`, `amount`, `payment_method` = aba / acleda / wing / cash, `receipt_image`, `status` = pending / verified / rejected, `verified_by` (a user), `paid_at` |
| `announcements` | News shown to students | `title`, `content`, `image`, `is_active` |
| `personal_access_tokens` | Login tokens (created by Sanctum, not a business table) | token hash, owner, last used |

### Relationships
- A **course** has many **schedules**.
- A **user** (student) has many **enrollments**; an enrollment belongs to one course and one schedule.
- An **enrollment** has many **payments** (part payments are allowed).
- A **payment** can be verified by one **user** (staff or admin).
- Deleting a course, schedule or student cascades to their enrollments and payments at the database level, so the API **blocks** those deletes when history exists (see rules below).

---

## 4. Important business rules (what the system enforces)

**Seats**
- A pending or approved enrollment holds one seat. Rejected and dropped ones free it.
- A schedule that is full cannot be enrolled in. A student cannot enroll in the same schedule twice.
- Capacity cannot be lowered below the seats already taken.

**Payments**
- Payment is **manual bank-transfer verification**, not a live payment gateway: the student uploads a receipt screenshot and staff check it. Cash needs no image.
- The amount must be more than 0 and cannot exceed the remaining balance. Part payments are allowed.
- Only **one pending payment** per enrollment at a time. Rejected payments can be resent.
- Pending and verified amounts both count against the fee. Revenue counts **verified** payments only.
- Verifying a payment also **approves** the enrollment if it was still pending.
- A payment can be reviewed once. Verified or rejected payments cannot be changed.
- Rejecting requires a reason, which the student sees.

**Deleting data**
- A **course** with enrollments is hidden (`is_active = false`) instead of deleted.
- A **schedule** with enrollment history cannot be deleted (409). Lower its capacity or edit it.
- A **user** with enrollment history cannot be deleted (409). You cannot delete yourself or change your own role, so at least one admin always remains.
- Resetting another user's password signs them out of every device.

**Validation**
- Schedule: at least one day, end time later than start time, capacity 1 to 500.
- Images: jpg, jpeg, png or webp, up to 5 MB.

---

## 5. Security and authentication

- Passwords are hashed (`hashed` cast on the `User` model). Never call `Hash::make()` before saving.
- Login returns a **Sanctum token**. The Flutter app stores it and sends
  `Authorization: Bearer <token>` on every request. Logout deletes the token on the server.
- If the server answers 401 while the app holds a token, the app logs out automatically.
- Roles are checked on the server (`role:admin,staff` / `role:admin`), not just hidden in the UI.
- Login is rate limited (10 per minute), and so is the change-password endpoint (5 per minute).

| Area | Student | Staff | Admin |
|---|---|---|---|
| Browse courses, schedules, announcements | yes | yes | yes |
| Enroll, drop, pay, edit own profile | yes | yes | yes |
| Review enrollments and payments, dashboard | no | yes | yes |
| Manage courses, schedules, announcements | no | yes | yes |
| Manage users | no | no | **yes** |

---

## 6. API overview

Base URL: `http://127.0.0.1:8000/api`. Every answer is JSON:
`{ "success": true, "data": ... }` or `{ "success": false, "message": "..." }`
(validation errors, status 422, also include `errors`).

**Public**
`GET /courses` · `GET /courses/{id}` · `GET /courses/{id}/schedules` · `GET /schedules/{id}` ·
`GET /announcements` · `GET /announcements/{id}` · `POST /auth/register` · `POST /auth/login`

**Logged in** (Bearer token)
`POST /auth/logout` · `GET /me` · `POST /me` (edit profile, multipart) · `POST /me/password` ·
`GET|POST /enrollments` · `GET /enrollments/{id}` · `POST /enrollments/{id}/drop` ·
`GET|POST /payments` · `GET /payments/{id}`

**Staff and admin** (`/api/admin/...`)
`GET /dashboard` ·
`GET /enrollments`, `GET /enrollments/{id}`, `POST /enrollments/{id}/approve|reject` ·
`GET /payments`, `GET /payments/{id}`, `POST /payments/{id}/verify|reject` ·
`GET|POST /courses`, `PUT|PATCH|POST /courses/{id}`, `DELETE /courses/{id}` ·
`GET|POST /schedules`, `PUT|PATCH|POST /schedules/{id}`, `DELETE /schedules/{id}` ·
`GET|POST /announcements`, `PUT|PATCH|POST /announcements/{id}`, `DELETE /announcements/{id}`

**Admin only**
`GET|POST /admin/users` · `PUT|PATCH|POST /admin/users/{id}` · `DELETE /admin/users/{id}`

Update routes accept `POST` as well as `PUT/PATCH`, because file uploads (multipart) only
work with POST in PHP.

---

## 7. How to run

### Requirements
PHP 8.2+, Composer, MySQL, Flutter SDK (stable), Google Chrome.

### Backend

```bash
cd enrollment-sys-api
composer install
cp .env.example .env           # then edit .env, see below
php artisan key:generate
php artisan migrate --seed     # creates tables and the demo data
php artisan storage:link       # makes uploaded images reachable
php artisan serve              # http://127.0.0.1:8000
```

In `.env`:

```
DB_DATABASE=enrollment_sys_db
DB_USERNAME=root
DB_PASSWORD=
APP_URL=http://127.0.0.1:8000    # image links are built from this, so keep it identical to the address you serve on
```

Create an empty database named `enrollment_sys_db` in MySQL first.
Check it works: open `http://127.0.0.1:8000/api/ping`.

### Flutter app

```bash
cd enrollment_sys_app
flutter pub get
flutter run -d chrome
```

Options (pass with `--dart-define`):

| Option | Default | Use |
|---|---|---|
| `API_URL` | `http://127.0.0.1:8000/api` | Change when the API runs elsewhere (Android emulator: `http://10.0.2.2:8000/api`) |
| `DEMO_LOGINS` | `true` | `false` hides the one-tap demo login chips on the login screen |

Example for the final demo:
`flutter run -d chrome --dart-define=DEMO_LOGINS=false`

> After changing `main.dart`, `pubspec.yaml` or anything about login, do a **full restart**
> (stop and run again). Hot reload does not re-run `main()`.

### Demo accounts (from the seeder)

| Role | Email | Password |
|---|---|---|
| Admin | `admin@cclang.edu.kh` | `Admin@12345` |
| Staff | `staff@cclang.edu.kh` | `Staff@12345` |
| Student | `student@cclang.edu.kh` | `Student@12345` |

Seeded data: 9 courses, 20 schedules and 3 announcements, plus extra student accounts.

### Reset for a clean demo

```bash
php artisan migrate:fresh --seed
```

This wipes all data (enrollments, payments and new users too) and restores the seed.
Do this just before presenting.

---

## 8. Uploaded files

Images (profile photos, course thumbnails, announcement images, payment receipts) are stored
on the `public` disk under `storage/app/public/` and served from `/storage/...`.

- Run `php artisan storage:link` once, or no image will load.
- Flutter web loads images with `webHtmlElementStrategy: WebHtmlElementStrategy.fallback`,
  because PHP's built-in server does not send CORS headers for `/storage`.
- `migrate:fresh` does **not** delete the files in `storage/`. Old images stay on disk.

---

## 9. Testing with Postman

A ready-made collection is in `docs/postman/Enrollment-System-API.postman_collection.json`
(124 requests, each with automatic tests).

1. Postman: **Import** the file. Check the collection variable `baseUrl` = `http://127.0.0.1:8000/api`.
2. Run `php artisan migrate:fresh --seed` and `php artisan serve`.
3. Send the three **Login** requests in folder **01 Auth and Profile**. They save the admin,
   staff and student tokens automatically, so you never paste a token by hand.
4. Right-click a folder and choose **Run folder** (or run the whole collection). Green means pass.

| Folder | Covers |
|---|---|
| 00 Health | server is up |
| 01 Auth and Profile | register, login, logout, profile, change password |
| 02 Courses | GET, POST, PUT, PATCH, DELETE |
| 03 Schedules | GET, POST, PUT, PATCH, DELETE |
| 04 Announcements | GET, POST, PUT, PATCH, DELETE |
| 05 Enrollments | enroll, approve, reject, drop (run before 06) |
| 06 Payments | pay, verify, reject (needs 05) |
| 07 Users | GET, POST, PUT, PATCH, DELETE (admin only) |
| 08 Dashboard | statistics and access rules |
| 09 Security | requests that must be refused (401, 403, 404) |

Run `php artisan migrate:fresh --seed` again before a demo to remove the test data.

Typical mistakes: pasting the word `Bearer` into the token box, an old `X-User-Id` header
(no longer used, remove it), or `N` / `ID` left in a URL where a number belongs.

---

## 10. Known limitations

- Payments use receipt upload and manual verification. There is no connection to a bank or ABA PayWay.
- Users cannot be deactivated, only deleted (and only without enrollment history).
- A course, announcement or profile **image cannot be removed**, only replaced.
- No email verification and no "forgot password" by email (an admin can reset a password).
- Tokens do not expire by default. Set `expiration` in `config/sanctum.php` for a time limit.
- School bank account details are left empty on purpose: fill `_accountInfo` in
  `lib/screens/student/pay_screen.dart` to show them to students.
- Each schedule stores the teacher's name as text. There is no separate teachers table.
- The pill navigation bar on the admin side may feel tight on very narrow screens (under about 330 px).

---

## 11. Troubleshooting

| Problem | Likely cause and fix |
|---|---|
| Red "Provider not found" screen after editing `main.dart` | Hot reload cannot re-run `main()`. Stop the app and run it again. |
| "Cannot reach the server" in the app | The API is not running, or `API_URL` is wrong. On web this can also be CORS: check `config/cors.php`. |
| Images do not appear | Run `php artisan storage:link` and check that `APP_URL` matches the address you serve on. |
| 401 on every request | The token is missing or revoked. Log out and log in again. |
| 404 in Postman on `/users/N` | `N` must be a real number. |
| 409 "already verified" when rejecting a payment | A payment can only be reviewed while it is pending. |
| Login rejected right after changing seeders | Run `php artisan migrate:fresh --seed`. |

---

## 12. Team

| Name | Role |
|---|---|
| _add member_ | _e.g. Backend_ |
| _add member_ | _e.g. Flutter UI_ |
| _add member_ | _e.g. Testing and documentation_ |

BBU, Year 4, Mobile Programming project.
# Enrollment
