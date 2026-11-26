<?php

namespace Tests\Feature;

use App\Models\Enrollment;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CashPaymentCancelTest extends TestCase
{
    use LazilyRefreshDatabase;

    private function pendingCash(): array
    {
        $enrollment = Enrollment::factory()->create();
        $enrollment->course->update(['fee' => 250]);
        $payment = $enrollment->payments()->create([
            'amount' => 250,
            'payment_method' => 'cash',
            'status' => 'pending',
        ]);

        return [$enrollment, $payment];
    }

    public function test_a_student_can_withdraw_pending_cash_and_pay_again(): void
    {
        [$enrollment, $payment] = $this->pendingCash();
        Sanctum::actingAs($enrollment->student);

        $this->postJson("/api/payments/{$payment->id}/cancel")->assertOk()
            ->assertJsonPath('data.status', 'cancelled');
        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'status' => 'cancelled']);

        // The balance is free again, so a new payment can be started.
        $this->postJson('/api/payments', [
            'enrollment_id' => $enrollment->id,
            'amount' => 250,
            'payment_method' => 'cash',
        ])->assertCreated();

        $this->getJson('/api/payments?status=cancelled')->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_only_the_owner_can_cancel_and_only_while_pending_cash(): void
    {
        [$enrollment, $payment] = $this->pendingCash();

        Sanctum::actingAs(User::factory()->create());
        $this->postJson("/api/payments/{$payment->id}/cancel")->assertNotFound();

        Sanctum::actingAs($enrollment->student);
        $payment->update(['status' => 'verified']);
        $this->postJson("/api/payments/{$payment->id}/cancel")->assertConflict();

        $payment->update(['status' => 'pending', 'payment_method' => 'aba_payway']);
        $this->postJson("/api/payments/{$payment->id}/cancel")->assertConflict();
    }

    public function test_teachers_cannot_verify_a_cancelled_cash_payment(): void
    {
        [, $payment] = $this->pendingCash();
        $payment->update(['status' => 'cancelled']);
        Sanctum::actingAs(User::factory()->teacher()->create());

        $this->postJson("/api/admin/payments/{$payment->id}/verify")->assertConflict();
        $this->getJson('/api/admin/payments?status=cancelled')->assertOk();
    }
}
