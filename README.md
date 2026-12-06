# Enrollment

A Flutter and Laravel application for course enrollment, class schedules, payments, and announcements. Roles: Admin, Teacher, and Student.

| Part | Stack | Folder |
| --- | --- | --- |
| API | Laravel 13, PHP 8.3+, MySQL | `enrollment-api/` |
| App | Flutter, Dart 3.11.5+, Provider | `enrollment-app/` |

Install Git, PHP 8.3+, Composer, MySQL, a Flutter SDK with Dart 3.11.5+, and Chrome before starting. The API test suite also needs the PHP SQLite extension.

## Features

- Browse courses, learning outcomes, lessons, and available class schedules.
- Request enrollment, track approval, and access class materials after approval.
- Submit cash payments or pay through ABA PayWay, track payment history, and view receipts.
- Manage courses, lessons, materials, teachers, rooms, schedules, announcements, enrollments, and payments as an admin or teacher. User and category management require an admin account.
- Switch the app between English and Khmer.

## Setup

### 1. Clone

```bash
git clone https://github.com/BBU-Dev-Projects/Enrollment.git
cd Enrollment
```

### 2. Create the database

Run in your MySQL client:

```sql
CREATE DATABASE enrollment;
```

### 3. Start the API

```bash
cd enrollment-api
composer install
cp .env.example .env
php artisan key:generate
```

Set your MySQL credentials in `.env`:

```dotenv
DB_DATABASE=enrollment
DB_USERNAME=root
DB_PASSWORD=
APP_URL=http://127.0.0.1:8000
```

Then run:

```bash
php artisan migrate
php artisan storage:link
php artisan serve
```

Keep this terminal open. Cash payments work by default; see [ABA PayWay](#aba-payway) to enable online payments.

To check that the API is running, run this in another terminal:

```bash
curl http://127.0.0.1:8000/api/ping
```

### 4. Start the app

Open a second terminal in the repository root:

```bash
cd enrollment-app
flutter pub get
flutter run -d chrome
```

The default `API_URL` is `http://127.0.0.1:8000/api`. When you do not pass `--dart-define=API_URL=...`, the app probes `/api/ping` on ports `8000`-`8009` and uses the first running API. `php artisan serve` already moves to the next free port when one is busy.

| Target | `API_URL` |
| --- | --- |
| Chrome or iOS simulator on the API host | auto-detected (`127.0.0.1:8000`-`8009`) |
| Android emulator | auto-detected (`10.0.2.2:8000`-`8009`) |
| Physical device on the same network | `http://<computer-LAN-IP>:<port>/api` |

For a physical device, start the API with `php artisan serve --host=0.0.0.0`, allow the printed port through your local firewall, and pass that port to Flutter with `--dart-define=API_URL=http://<computer-LAN-IP>:<port>/api`. Set `APP_URL` in the API's `.env` to the same reachable base URL, without `/api`, so image and download links work on the device.

## Demo data

Run from `enrollment-api/`:

```bash
php artisan db:seed --class='Database\Seeders\Demo\DemoDatabaseSeeder'
```

| Email | Password | Role |
| --- | --- | --- |
| `admin@example.test` | `password` | Admin |
| `teacher@example.test` | `password` | Teacher |
| `student01@example.test` | `password` | Student |

The demo seeder also creates courses, lesson outlines, schedules, rooms, categories, teachers, students, and announcements. It preserves existing account passwords when rerun. Use these accounts for local development only.

## ABA PayWay

PayWay is optional and disabled by default. In `enrollment-api/.env`, set:

```dotenv
ABA_PAYWAY_ENABLED=true
ABA_PAYWAY_MERCHANT_ID=your-sandbox-merchant-id
ABA_PAYWAY_API_KEY=your-sandbox-api-key
ABA_PAYWAY_API_URL=https://checkout-sandbox.payway.com.kh/api/payment-gateway/v1/payments/purchase
ABA_PAYWAY_CALLBACK_URL=https://your-public-api-host/api/payway/callback
```

Use credentials supplied for your PayWay sandbox account. The callback URL must be reachable by PayWay; a localhost URL cannot receive callbacks from the gateway. Set `APP_URL` to the public API base URL when testing hosted return links. Optional `ABA_PAYWAY_IOS_SCHEME` and `ABA_PAYWAY_ANDROID_SCHEME` values configure the mobile return links.

After changing API configuration, run `php artisan config:clear` from `enrollment-api/`. Keep the API key in the backend `.env`; Flutter's `--dart-define` values are not secret storage.

## Database

| Table | Purpose |
| --- | --- |
| `users` | Admin, teacher, and student accounts |
| `teachers` | Teaching profiles |
| `rooms` | Classrooms and capacity |
| `categories` | Course categories |
| `courses` | Course fees, benefits, and learning outcomes |
| `course_lessons` | Ordered course lessons |
| `lesson_materials` | Lesson files and video links |
| `schedules` | Class teachers, rooms, dates, and times |
| `enrollments` | Student enrollment requests and status |
| `payments` | Cash and PayWay payment history |
| `announcements` | School updates |

## Checks

| Folder | Commands |
| --- | --- |
| `enrollment-api/` | `php artisan test --compact` |
| `enrollment-app/` | `flutter analyze` and `flutter test` |

The API tests use an in-memory SQLite database configured in `enrollment-api/phpunit.xml`.

## Updating an existing checkout

After pulling changes, run `composer install` and `php artisan migrate` in `enrollment-api/`, then `flutter pub get` in `enrollment-app/`. Rerun the demo seeder if you want newly added demo content.
