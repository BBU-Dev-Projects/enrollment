<?php

namespace Tests\Feature;

use App\Models\Course;
use App\Models\Enrollment;
use App\Models\Schedule;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class EnrollmentApprovalTest extends TestCase
{
    use LazilyRefreshDatabase;

    public static function unpaidBalances(): array
    {
        return [
            'no payment' => [0, 'pending'],
            'receipt awaiting review' => [100, 'pending'],
            'rejected receipt' => [100, 'rejected'],
            'one cent short' => [99.99, 'verified'],
        ];
    }

    #[DataProvider('unpaidBalances')]
    public function test_manual_approval_returns_409_without_full_verified_payment(float $amount, string $status): void
    {
        $enrollment = $this->enrollment();
        if ($amount > 0) {
            $enrollment->payments()->create(['amount' => $amount, 'status' => $status, 'payment_method' => 'cash']);
        }
        Sanctum::actingAs(User::factory()->teacher()->create());

        $this->postJson("/api/admin/enrollments/{$enrollment->id}/approve", ['remarks' => 'Override'])
            ->assertConflict()->assertJsonPath('message', 'Full verified payment is required before enrollment approval.');

        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'pending', 'remarks' => null]);
    }

    public function test_partial_payment_stays_pending_until_the_verified_balance_is_complete(): void
    {
        $enrollment = $this->enrollment(0.30);
        $teacher = User::factory()->teacher()->create();
        Sanctum::actingAs($enrollment->student);
        $firstId = $this->postJson('/api/payments', [
            'enrollment_id' => $enrollment->id, 'amount' => 0.10, 'payment_method' => 'cash',
        ])->assertCreated()->json('data.id');

        Sanctum::actingAs($teacher);
        $this->postJson("/api/admin/payments/{$firstId}/verify")->assertOk();
        $this->assertDatabaseHas('payments', ['id' => $firstId, 'status' => 'verified']);
        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'pending']);
        $this->getJson("/api/admin/enrollments/{$enrollment->id}")->assertOk()
            ->assertJsonPath('data.payment_summary.is_fully_paid', false);

        Sanctum::actingAs($enrollment->student);
        $secondId = $this->postJson('/api/payments', [
            'enrollment_id' => $enrollment->id, 'amount' => 0.20, 'payment_method' => 'cash',
        ])->assertCreated()->json('data.id');
        Sanctum::actingAs($teacher);
        $this->postJson("/api/admin/payments/{$secondId}/verify")->assertOk();

        $this->assertDatabaseHas('payments', ['id' => $secondId, 'status' => 'verified']);
        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'approved']);
        $this->getJson("/api/admin/enrollments/{$enrollment->id}")->assertOk()
            ->assertJsonPath('data.payment_summary.is_fully_paid', true);
        $this->postJson("/api/admin/payments/{$secondId}/verify")->assertConflict();
    }

    public function test_rejected_payment_can_be_resubmitted_without_approving_the_enrollment_early(): void
    {
        $enrollment = $this->enrollment();
        $teacher = User::factory()->teacher()->create();
        Sanctum::actingAs($enrollment->student);
        $firstId = $this->postJson('/api/payments', [
            'enrollment_id' => $enrollment->id, 'amount' => 100, 'payment_method' => 'cash',
        ])->assertCreated()->json('data.id');
        Sanctum::actingAs($teacher);
        $this->postJson("/api/admin/payments/{$firstId}/reject", ['remarks' => 'Payment not received.'])->assertOk();
        $this->assertDatabaseHas('payments', ['id' => $firstId, 'status' => 'rejected']);
        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'pending']);

        Sanctum::actingAs($enrollment->student);
        $secondId = $this->postJson('/api/payments', [
            'enrollment_id' => $enrollment->id, 'amount' => 100, 'payment_method' => 'cash',
        ])->assertCreated()->json('data.id');
        Sanctum::actingAs($teacher);
        $this->postJson("/api/admin/payments/{$secondId}/verify")->assertOk();

        $this->assertDatabaseHas('payments', ['id' => $secondId, 'status' => 'verified']);
        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'approved']);
    }

    public function test_teachers_can_approve_an_enrollment_with_full_verified_payment(): void
    {
        $enrollment = $this->enrollment();
        $enrollment->payments()->create(['amount' => 100, 'status' => 'verified', 'payment_method' => 'cash']);
        Sanctum::actingAs(User::factory()->teacher()->create());

        $this->postJson("/api/admin/enrollments/{$enrollment->id}/approve")
            ->assertOk()->assertJsonPath('data.status', 'approved');

        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'approved']);
    }

    public function test_free_course_can_be_approved_without_a_payment(): void
    {
        $enrollment = $this->enrollment(0);
        Sanctum::actingAs(User::factory()->teacher()->create());

        $this->postJson("/api/admin/enrollments/{$enrollment->id}/approve")->assertOk();

        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'approved']);
        $this->assertDatabaseCount('payments', 0);
    }

    public function test_student_cannot_approve_enrollment_or_verify_payment(): void
    {
        $enrollment = $this->enrollment();
        $payment = $enrollment->payments()->create(['amount' => 100, 'status' => 'pending', 'payment_method' => 'cash']);
        Sanctum::actingAs($enrollment->student);

        $this->postJson("/api/admin/enrollments/{$enrollment->id}/approve")->assertForbidden();
        $this->postJson("/api/admin/payments/{$payment->id}/verify")->assertForbidden();

        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'pending']);
        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'status' => 'pending']);
    }

    private function enrollment(float $fee = 100): Enrollment
    {
        $schedule = Schedule::factory()->for(Course::factory()->create(['fee' => $fee]))->create();

        return Enrollment::factory()->for($schedule)->create();
    }
}
