# Enrollment

A Flutter and Laravel application for course enrollment, class schedules, payments, and announcements. Roles: Admin, Teacher, and Student.

| Part | Stack | Folder |
| --- | --- | --- |
| API | Laravel 13, PHP 8.3+, MySQL | `enrollment-api/` |
| App | Flutter, Dart 3.11.5+, Provider | `enrollment-app/` |

Install Git, Composer, MySQL, Flutter, and Chrome before starting.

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
APP_URL=http://127.0.0.1:8001
```

Then run:

```bash
php artisan migrate
php artisan storage:link
php artisan serve --port=8001
```

Keep this terminal open. Cash payments work by default; configure `ABA_PAYWAY_*` in `.env` to enable PayWay.

### 4. Start the app

Open a second terminal in the repository root:

```bash
cd enrollment-app
flutter pub get
flutter run -d chrome --dart-define=API_URL=http://127.0.0.1:8001/api
```

For an Android emulator, use `http://10.0.2.2:8001/api` as `API_URL`.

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
