<?php

namespace Tests\Feature;

use App\Models\Enrollment;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\TestWith;
use Tests\TestCase;

class EnrollmentLifecycleTest extends TestCase
{
    use LazilyRefreshDatabase;

    #[TestWith([null])]
    #[TestWith(['cancelled'])]
    #[TestWith(['rejected'])]
    public function test_student_can_cancel_an_unpaid_pending_enrollment(?string $paymentStatus): void
    {
        $enrollment = Enrollment::factory()->create();
        if ($paymentStatus !== null) {
            $enrollment->payments()->create(['amount' => 10, 'payment_method' => 'cash', 'status' => $paymentStatus]);
        }
        Sanctum::actingAs($enrollment->student);

        $this->postJson("/api/enrollments/{$enrollment->id}/drop")
            ->assertOk()->assertJsonPath('data.status', 'dropped');

        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'dropped']);
    }

    #[TestWith(['pending', 'cash'])]
    #[TestWith(['pending', 'aba_payway'])]
    #[TestWith(['verified', 'cash'])]
    #[TestWith(['verified', 'aba_payway'])]
    public function test_student_cannot_cancel_an_enrollment_with_committed_payment(string $status, string $method): void
    {
        $enrollment = Enrollment::factory()->create();
        $payment = $enrollment->payments()->create(['amount' => 10, 'payment_method' => $method, 'status' => $status]);
        Sanctum::actingAs($enrollment->student);

        $this->postJson("/api/enrollments/{$enrollment->id}/drop")->assertConflict();

        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'pending']);
        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'status' => $status]);
    }

    #[TestWith(['approved'])]
    #[TestWith(['rejected'])]
    #[TestWith(['dropped'])]
    public function test_student_cannot_cancel_an_already_reviewed_enrollment(string $status): void
    {
        $enrollment = Enrollment::factory()->create(['status' => $status]);
        Sanctum::actingAs($enrollment->student);

        $this->postJson("/api/enrollments/{$enrollment->id}/drop")->assertConflict();

        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => $status]);
    }

    public function test_student_cannot_cancel_another_students_enrollment(): void
    {
        $enrollment = Enrollment::factory()->create();
        Sanctum::actingAs(User::factory()->create());

        $this->postJson("/api/enrollments/{$enrollment->id}/drop")->assertNotFound();

        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'pending']);
    }

    public function test_teachers_cannot_reject_an_approved_paid_enrollment(): void
    {
        $enrollment = Enrollment::factory()->create(['status' => 'approved']);
        $payment = $enrollment->payments()->create(['amount' => 100, 'payment_method' => 'cash', 'status' => 'verified']);
        Sanctum::actingAs(User::factory()->teacher()->create());

        $this->postJson("/api/admin/enrollments/{$enrollment->id}/reject", ['remarks' => 'Changed mind'])
            ->assertConflict();

        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'approved', 'remarks' => null]);
        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'status' => 'verified']);
    }

    public function test_teachers_can_still_reject_a_pending_request(): void
    {
        $enrollment = Enrollment::factory()->create();
        Sanctum::actingAs(User::factory()->teacher()->create());

        $this->postJson("/api/admin/enrollments/{$enrollment->id}/reject", ['remarks' => 'Class unavailable'])
            ->assertOk()->assertJsonPath('data.status', 'rejected');

        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'rejected', 'remarks' => 'Class unavailable']);
    }
}
