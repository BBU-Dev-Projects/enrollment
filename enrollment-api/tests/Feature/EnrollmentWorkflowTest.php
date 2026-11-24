<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class EnrollmentWorkflowTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_course_setup_enrollment_receipt_and_verification_complete_the_student_journey(): void
    {
        Storage::fake('local');
        $staff = User::factory()->staff()->create();
        $student = User::factory()->create();
        Sanctum::actingAs($staff);

        $teacherId = $this->postJson('/api/admin/teachers', ['name' => 'Sok Dara'])
            ->assertCreated()->json('data.id');
        $roomId = $this->postJson('/api/admin/rooms', ['name' => 'A101', 'capacity' => 20])
            ->assertCreated()->json('data.id');
        $courseId = $this->postJson('/api/admin/courses', [
            'title' => 'Computer Basics', 'category' => 'computer', 'level' => 'Beginner',
            'fee' => 100, 'duration_months' => 3,
        ])->assertCreated()->json('data.id');
        $scheduleId = $this->postJson('/api/admin/schedules', [
            'course_id' => $courseId, 'teacher_id' => $teacherId, 'room_id' => $roomId,
            'shift' => 'morning', 'days' => ['Mon', 'Wed', 'Fri'],
            'start_time' => '08:00', 'end_time' => '09:30', 'max_capacity' => 20,
            'start_date' => today()->addWeek()->toDateString(), 'end_date' => today()->addMonths(3)->toDateString(),
        ])->assertCreated()->assertJsonPath('data.teacher_name', 'Sok Dara')
            ->assertJsonPath('data.room_number', 'A101')->json('data.id');
        $this->postJson("/api/admin/courses/{$courseId}", ['is_active' => true])->assertOk();

        Sanctum::actingAs($student);
        $this->getJson('/api/courses')->assertOk()->assertJsonPath('data.0.id', $courseId);
        $this->getJson("/api/courses/{$courseId}/schedules")
            ->assertOk()->assertJsonPath('data.0.seats_available', 20);
        $enrollmentId = $this->postJson('/api/enrollments', ['schedule_id' => $scheduleId])
            ->assertCreated()->assertJsonPath('data.status', 'pending')->json('data.id');
        $this->assertDatabaseHas('enrollments', [
            'id' => $enrollmentId, 'student_id' => $student->id,
            'course_id' => $courseId, 'schedule_id' => $scheduleId, 'status' => 'pending',
        ]);
        $this->postJson('/api/enrollments', ['schedule_id' => $scheduleId])->assertConflict();
        $this->assertDatabaseCount('enrollments', 1);
        $payment = $this->postJson('/api/payments', [
            'enrollment_id' => $enrollmentId, 'amount' => 100, 'payment_method' => 'cash',
            'receipt_image' => UploadedFile::fake()->image('receipt.png'),
        ])->assertCreated()->assertJsonPath('data.status', 'pending')->json('data');
        Storage::disk('local')->assertExists($payment['receipt_image']);
        $this->assertDatabaseHas('payments', ['id' => $payment['id'], 'status' => 'pending']);
        $this->getJson("/api/enrollments/{$enrollmentId}")->assertOk()
            ->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.payment_summary.is_fully_paid', false);

        Sanctum::actingAs($staff);
        $this->getJson('/api/admin/payments?status=pending')
            ->assertOk()->assertJsonPath('data.0.id', $payment['id']);
        $this->postJson("/api/admin/enrollments/{$enrollmentId}/approve")
            ->assertConflict()->assertJsonPath('message', 'Full verified payment is required before enrollment approval.');
        $this->postJson("/api/admin/payments/{$payment['id']}/verify")
            ->assertOk()->assertJsonPath('data.status', 'verified');
        $this->assertDatabaseHas('payments', [
            'id' => $payment['id'], 'status' => 'verified', 'verified_by' => $staff->id,
        ]);
        $this->assertDatabaseHas('enrollments', ['id' => $enrollmentId, 'status' => 'approved']);

        Sanctum::actingAs($student);
        $this->getJson('/api/enrollments')->assertOk()
            ->assertJsonPath('data.0.status', 'approved')
            ->assertJsonPath('data.0.payment_summary.is_fully_paid', true)
            ->assertJsonPath('data.0.schedule.teacher_name', 'Sok Dara');
        $this->getJson("/api/payments?enrollment_id={$enrollmentId}")
            ->assertOk()->assertJsonPath('data.0.status', 'verified');
        $this->getJson("/api/courses/{$courseId}/schedules")
            ->assertOk()->assertJsonPath('data.0.seats_available', 19);
    }
}
