<?php

use App\Http\Controllers\Api\Admin\AnnouncementManageController;
use App\Http\Controllers\Api\Admin\CategoryManageController;
use App\Http\Controllers\Api\Admin\CourseLessonController;
use App\Http\Controllers\Api\Admin\CourseManageController;
use App\Http\Controllers\Api\Admin\DashboardController;
use App\Http\Controllers\Api\Admin\EnrollmentReviewController;
use App\Http\Controllers\Api\Admin\LessonMaterialController;
use App\Http\Controllers\Api\Admin\PaymentReviewController;
use App\Http\Controllers\Api\Admin\RoomManageController;
use App\Http\Controllers\Api\Admin\ScheduleManageController;
use App\Http\Controllers\Api\Admin\TeacherManageController;
use App\Http\Controllers\Api\Admin\UserManageController;
use App\Http\Controllers\Api\AnnouncementController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CourseController;
use App\Http\Controllers\Api\CourseMaterialController;
use App\Http\Controllers\Api\EnrollmentController;
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\PaymentReceiptController;
use App\Http\Controllers\Api\PayWayController;
use App\Http\Controllers\Api\ProfileController;
use App\Http\Controllers\Api\ScheduleController;
use Illuminate\Support\Facades\Route;

// {id} must be a number everywhere in this file
Route::pattern('id', '[0-9]+');

Route::get('/ping', fn () => response()->json(['message' => 'API is running']));
Route::post('/payway/callback', [PayWayController::class, 'callback'])->middleware('throttle:120,1')->name('payway.callback');
Route::get('/categories', [CategoryManageController::class, 'index'])->name('categories.index');
// Auth
Route::prefix('auth')->group(function () {
    Route::post('/register', [AuthController::class, 'register']);
    Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:10,1');
    Route::post('/logout', [AuthController::class, 'logout'])->middleware('auth:sanctum');
});

Route::apiResource('courses', CourseController::class)
    ->only(['index', 'show'])
    ->parameters(['courses' => 'id']);
Route::get('/courses/{id}/schedules', [CourseController::class, 'schedules'])
    ->name('courses.schedules');
// Signed, short-lived links handed out by GET /courses/{id}/materials
Route::get('/materials/{id}/download', [CourseMaterialController::class, 'download'])
    ->middleware(['signed', 'throttle:60,1'])
    ->name('materials.download');

Route::apiResource('schedules', ScheduleController::class)
    ->only(['show'])
    ->parameters(['schedules' => 'id']);

Route::apiResource('announcements', AnnouncementController::class)
    ->only(['index', 'show'])
    ->parameters(['announcements' => 'id']);

// | Logged-in users (Authorization: Bearer <token>)
Route::middleware('auth:sanctum')->group(function () {
    Route::get('/me', [ProfileController::class, 'show']);

    // Class materials (approved students, teachers, and admins)
    Route::get('/courses/{id}/materials', [CourseMaterialController::class, 'index'])
        ->name('courses.materials');
    Route::match(['put', 'patch', 'post'], '/me', [ProfileController::class, 'update']);
    Route::post('/me/password', [ProfileController::class, 'changePassword'])->middleware('throttle:5,1');

    // Enrollments (student's own)
    Route::apiResource('enrollments', EnrollmentController::class)
        ->only(['index', 'store', 'show'])
        ->parameters(['enrollments' => 'id']);
    Route::post('/enrollments/{id}/drop', [EnrollmentController::class, 'drop'])
        ->name('enrollments.drop');

    // Payments (student's own)
    Route::get('/payments/options', [PayWayController::class, 'options']);
    Route::post('/payments/payway', [PayWayController::class, 'store'])->middleware('throttle:20,1');
    Route::get('/payments/{id}/payway/session', [PayWayController::class, 'session']);
    Route::post('/payments/{id}/payway/check', [PayWayController::class, 'check'])->middleware('throttle:30,1');
    Route::post('/payments/{id}/payway/cancel', [PayWayController::class, 'cancel'])->middleware('throttle:10,1');
    Route::post('/payments/{id}/cancel', [PaymentController::class, 'cancel'])
        ->middleware('throttle:10,1')
        ->name('payments.cancel');
    Route::get('/payments/{id}/receipt', [PaymentReceiptController::class, 'show'])
        ->name('payments.receipt');
    Route::apiResource('payments', PaymentController::class)
        ->only(['index', 'store', 'show'])
        ->parameters(['payments' => 'id']);
});

Route::middleware(['auth:sanctum', 'role:admin,teacher'])
    ->prefix('admin')
    ->name('admin.')
    ->group(function () {
        Route::get('/ping', fn () => response()->json([
            'success' => true,
            'message' => 'Management area OK',
        ]));

        Route::get('/dashboard', [DashboardController::class, 'index'])->name('dashboard');

        // Enrollment review
        Route::apiResource('enrollments', EnrollmentReviewController::class)
            ->only(['index', 'show'])
            ->parameters(['enrollments' => 'id']);
        Route::post('/enrollments/{id}/approve', [EnrollmentReviewController::class, 'approve'])
            ->name('enrollments.approve');
        Route::post('/enrollments/{id}/reject', [EnrollmentReviewController::class, 'reject'])
            ->name('enrollments.reject');

        // Payment review
        Route::apiResource('payments', PaymentReviewController::class)
            ->only(['index', 'show'])
            ->parameters(['payments' => 'id']);
        Route::post('/payments/{id}/verify', [PaymentReviewController::class, 'verify'])
            ->name('payments.verify');
        Route::post('/payments/{id}/reject', [PaymentReviewController::class, 'reject'])
            ->name('payments.reject');

        // Courses
        Route::apiResource('courses', CourseManageController::class)
            ->only(['index', 'store', 'destroy'])
            ->parameters(['courses' => 'id']);
        Route::match(['put', 'patch', 'post'], '/courses/{id}', [CourseManageController::class, 'update'])
            ->name('courses.update');

        // Course outline and class materials
        Route::get('/courses/{id}/lessons', [CourseLessonController::class, 'index'])
            ->name('courses.lessons.index');
        Route::post('/courses/{id}/lessons', [CourseLessonController::class, 'store'])
            ->name('courses.lessons.store');
        Route::post('/courses/{id}/lessons/order', [CourseLessonController::class, 'reorder'])
            ->name('courses.lessons.order');
        Route::match(['put', 'patch', 'post'], '/lessons/{id}', [CourseLessonController::class, 'update'])
            ->name('lessons.update');
        Route::delete('/lessons/{id}', [CourseLessonController::class, 'destroy'])
            ->name('lessons.destroy');
        Route::post('/lessons/{id}/materials', [LessonMaterialController::class, 'store'])
            ->name('lessons.materials.store');
        Route::delete('/materials/{id}', [LessonMaterialController::class, 'destroy'])
            ->name('materials.destroy');

        Route::apiResource('teachers', TeacherManageController::class)
            ->only(['index', 'store', 'destroy'])->parameters(['teachers' => 'id']);
        Route::match(['put', 'patch', 'post'], '/teachers/{id}', [TeacherManageController::class, 'update'])
            ->name('teachers.update');
        Route::apiResource('rooms', RoomManageController::class)
            ->only(['index', 'store', 'update', 'destroy'])->parameters(['rooms' => 'id']);

        // Schedules
        Route::apiResource('schedules', ScheduleManageController::class)
            ->only(['index', 'store', 'destroy'])
            ->parameters(['schedules' => 'id']);
        Route::match(['put', 'patch', 'post'], '/schedules/{id}', [ScheduleManageController::class, 'update'])
            ->name('schedules.update');

        // Announcements
        Route::apiResource('announcements', AnnouncementManageController::class)
            ->only(['index', 'store', 'destroy'])
            ->parameters(['announcements' => 'id']);
        Route::match(['put', 'patch', 'post'], '/announcements/{id}', [AnnouncementManageController::class, 'update'])
            ->name('announcements.update');
    });
// admin
Route::middleware(['auth:sanctum', 'role:admin'])
    ->prefix('admin')
    ->name('admin.')
    ->group(function () {
        Route::apiResource('categories', CategoryManageController::class)
            ->only(['index', 'store', 'update', 'destroy'])
            ->parameters(['categories' => 'id']);
        Route::apiResource('users', UserManageController::class)
            ->only(['index', 'store', 'destroy'])
            ->parameters(['users' => 'id']);
        Route::match(['put', 'patch', 'post'], '/users/{id}', [UserManageController::class, 'update'])
            ->name('users.update');
    });
