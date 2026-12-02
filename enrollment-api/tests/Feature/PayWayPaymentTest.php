<?php

namespace Tests\Feature;

use App\Models\Enrollment;
use App\Models\Payment;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\TestWith;
use Tests\TestCase;

class PayWayPaymentTest extends TestCase
{
    use LazilyRefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config(['payway.enabled' => true, 'payway.merchant_id' => 'test-merchant', 'payway.api_key' => 'test-secret']);
        Http::preventStrayRequests();
    }

    public function test_checkout_is_signed_and_repeated_requests_reuse_the_same_payment(): void
    {
        $enrollment = Enrollment::factory()->create();
        Sanctum::actingAs($enrollment->student);
        Http::fake(fn ($request) => Http::response([
            'status' => ['code' => '00', 'tran_id' => collect($request->data())->pluck('contents', 'name')->get('tran_id')],
            'checkout_qr_url' => 'https://checkout-sandbox.payway.com.kh/checkout/test',
            'abapay_deeplink' => 'abamobilebank://ababank.com?type=payway',
        ]));

        $first = $this->postJson('/api/payments/payway', ['enrollment_id' => $enrollment->id, 'amount' => 100])
            ->assertCreated()->assertJsonPath('data.payment.status', 'pending')->assertJsonPath('data.payment.paid_at', null);
        $this->postJson('/api/payments/payway', ['enrollment_id' => $enrollment->id, 'amount' => 100])
            ->assertOk()->assertJsonPath('data.payment.id', $first->json('data.payment.id'));

        $this->assertDatabaseCount('payments', 1);
        Http::assertSentCount(1);
        Http::assertSent(function ($request) use ($enrollment) {
            $fields = collect($request->data())->pluck('contents', 'name');
            $names = explode(' ', trim($enrollment->student->name), 2);
            $expected = $fields['req_time'].'test-merchant'.$fields['tran_id'].'100.00'.$names[0].($names[1] ?? '')
                .$enrollment->student->email.($enrollment->student->phone ?? '').'purchaseabapay_khqr_deeplink'
                .base64_encode(route('payway.callback')).route('payway.return').route('payway.return')
                .base64_encode(json_encode(['ios_scheme' => 'enrollment://payway-return', 'android_scheme' => 'enrollment://payway-return']))
                .'USD15';

            return $fields['amount'] === '100.00' && $fields['currency'] === 'USD'
                && $fields['hash'] === base64_encode(hash_hmac('sha512', $expected, 'test-secret', true));
        });
        $first->assertDontSee('test-secret');
        $this->postJson('/api/payments', ['enrollment_id' => $enrollment->id, 'amount' => 100, 'payment_method' => 'cash'])->assertConflict();
    }

    public function test_the_khqr_response_is_returned_so_the_app_can_show_the_qr(): void
    {
        $enrollment = Enrollment::factory()->create();
        Sanctum::actingAs($enrollment->student);
        $image = 'data:image/png;base64,iVBORw0KGgo=';
        Http::fake(fn ($request) => Http::response([
            'status' => ['code' => '00', 'message' => 'Success!', 'tran_id' => collect($request->data())->pluck('contents', 'name')->get('tran_id')],
            'qrString' => '00020101021230510016abaakhppxxx@abaa',
            'qrImage' => $image,
            'abapay_deeplink' => 'abamobilebank://ababank.com?type=payway&qrcode=abc',
            'app_store' => 'https://itunes.apple.com/al/app/aba-mobile-bank/id968860649?mt=8',
            'play_store' => 'https://play.google.com/store/apps/details?id=com.paygo24.ibank',
        ]));

        $id = $this->postJson('/api/payments/payway', ['enrollment_id' => $enrollment->id, 'amount' => 100])
            ->assertCreated()
            ->assertJsonPath('data.qr_string', '00020101021230510016abaakhppxxx@abaa')
            ->assertJsonPath('data.qr_image', $image)
            ->assertJsonPath('data.aba_deeplink', 'abamobilebank://ababank.com?type=payway&qrcode=abc')
            ->assertJsonPath('data.checkout_url', null)
            ->json('data.payment.id');

        // Reopening the checkout later shows the same QR until it expires.
        $this->getJson("/api/payments/{$id}/payway/session")->assertOk()->assertJsonPath('data.qr_image', $image);
        $this->travel(16)->minutes();
        $this->getJson("/api/payments/{$id}/payway/session")->assertOk()->assertJsonPath('data.qr_image', null);
    }

    public function test_checkout_is_unavailable_until_credentials_are_configured(): void
    {
        config(['payway.api_key' => '']);
        $enrollment = Enrollment::factory()->create();
        Sanctum::actingAs($enrollment->student);

        $this->getJson('/api/payments/options')->assertOk()->assertJsonPath('data.cash', true)->assertJsonPath('data.aba_payway', false);
        $this->postJson('/api/payments/payway', ['enrollment_id' => $enrollment->id, 'amount' => 100])->assertStatus(503);

        $this->assertDatabaseCount('payments', 0);
        Http::assertNothingSent();
    }

    public function test_server_check_confirms_payment_and_approves_only_a_fully_paid_enrollment(): void
    {
        $payment = $this->payment();
        Sanctum::actingAs($payment->enrollment->student);
        Http::fake(fn ($request) => Http::response($this->approved($payment)));

        $this->postJson("/api/payments/{$payment->id}/payway/check")->assertOk()
            ->assertJsonPath('data.payment.status', 'verified')->assertJsonPath('data.payment.verifier_name', 'ABA PayWay');
        $this->postJson("/api/payments/{$payment->id}/payway/check")->assertOk();

        $this->assertDatabaseHas('enrollments', ['id' => $payment->enrollment_id, 'status' => 'approved']);
        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'verified_by' => null, 'gateway_status' => 'APPROVED']);
        Http::assertSentCount(1);
    }

    #[TestWith(['1'])]
    #[TestWith(['21'])]
    #[TestWith(['22'])]
    #[TestWith(['23'])]
    #[TestWith(['26'])]
    public function test_explicit_configuration_rejections_do_not_block_cash_payments(string $code): void
    {
        $enrollment = Enrollment::factory()->create();
        Sanctum::actingAs($enrollment->student);
        Http::fake([
            '*/purchase' => Http::response([
                'status' => ['code' => $code, 'message' => 'Checkout configuration rejected.'],
            ], 403),
        ]);

        $this->postJson('/api/payments/payway', ['enrollment_id' => $enrollment->id, 'amount' => 100])
            ->assertStatus(502)->assertJsonPath('message', 'ABA PayWay could not create checkout. Choose Cash or try again.');

        $this->assertDatabaseHas('payments', [
            'enrollment_id' => $enrollment->id,
            'payment_method' => 'aba_payway',
            'status' => 'rejected',
            'gateway_status' => 'FAILED',
        ]);
        $this->postJson('/api/payments', [
            'enrollment_id' => $enrollment->id,
            'amount' => 100,
            'payment_method' => 'cash',
        ])->assertCreated()->assertJsonPath('data.payment_method', 'cash');
        $this->assertDatabaseHas('enrollments', ['id' => $enrollment->id, 'status' => 'pending']);
        Http::assertSentCount(1);
    }

    public function test_partial_payway_payment_leaves_the_enrollment_pending(): void
    {
        $payment = $this->payment(40);
        Sanctum::actingAs($payment->enrollment->student);
        Http::fake(fn ($request) => Http::response($this->approved($payment)));

        $this->postJson("/api/payments/{$payment->id}/payway/check")->assertOk()->assertJsonPath('data.payment.status', 'verified');

        $this->assertDatabaseHas('enrollments', ['id' => $payment->enrollment_id, 'status' => 'pending']);
    }

    #[TestWith(['original_amount', 99])]
    #[TestWith(['payment_currency', 'KHR'])]
    #[TestWith(['refund_amount', 1])]
    public function test_amount_currency_or_refund_mismatches_cannot_verify_a_payment(string $field, mixed $value): void
    {
        $payment = $this->payment();
        Sanctum::actingAs($payment->enrollment->student);
        $result = $this->approved($payment);
        $result['data'][$field] = $value;
        Http::fake(fn ($request) => Http::response($result));

        $this->postJson("/api/payments/{$payment->id}/payway/check")->assertConflict();

        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'status' => 'pending']);
        $this->assertDatabaseHas('enrollments', ['id' => $payment->enrollment_id, 'status' => 'pending']);
    }

    public function test_a_response_for_a_different_transaction_is_not_accepted(): void
    {
        $payment = $this->payment();
        Sanctum::actingAs($payment->enrollment->student);
        $result = $this->approved($payment);
        $result['status']['tran_id'] = 'another-transaction';
        Http::fake(fn ($request) => Http::response($result));

        $this->postJson("/api/payments/{$payment->id}/payway/check")->assertConflict();

        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'status' => 'pending']);
    }

    public function test_forged_callback_is_rejected_and_valid_callback_is_verified_against_payway(): void
    {
        $payment = $this->payment();
        $body = ['tran_id' => $payment->gateway_transaction_id, 'status' => '0', 'apv' => '123456'];
        Http::fake(fn ($request) => Http::response($this->approved($payment)));

        $this->postJson('/api/payway/callback', $body, ['X-PayWay-HMAC-SHA512' => 'forged'])->assertUnauthorized();
        Http::assertNothingSent();
        ksort($body);
        $signature = base64_encode(hash_hmac('sha512', implode('', $body), 'test-secret', true));
        $this->postJson('/api/payway/callback', $body, ['X-PayWay-HMAC-SHA512' => $signature])->assertOk();
        $this->postJson('/api/payway/callback', $body, ['X-PayWay-HMAC-SHA512' => $signature])->assertOk();

        $this->assertDatabaseCount('payments', 1);
        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'status' => 'verified']);
        Http::assertSentCount(1);
    }

    public function test_cash_remains_available_and_manual_gateway_verification_is_blocked(): void
    {
        $payment = $this->payment();
        Sanctum::actingAs(User::factory()->teacher()->create());

        $this->postJson("/api/admin/payments/{$payment->id}/verify")->assertConflict();
        $this->postJson("/api/admin/payments/{$payment->id}/reject", ['remarks' => 'Not received'])->assertConflict();

        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'status' => 'pending']);
        Http::assertNothingSent();
    }

    public function test_payment_is_released_only_after_payway_confirms_cancellation(): void
    {
        $payment = $this->payment();
        Sanctum::actingAs($payment->enrollment->student);
        Http::fake(fn ($request) => Http::response(['status' => ['code' => '00', 'tran_id' => $payment->gateway_transaction_id]]));

        $this->postJson("/api/payments/{$payment->id}/payway/cancel")->assertOk()
            ->assertJsonPath('data.payment.status', 'rejected')->assertJsonPath('data.payment.gateway_status', 'CANCELLED');
        $this->postJson('/api/payments', ['enrollment_id' => $payment->enrollment_id, 'amount' => 100, 'payment_method' => 'cash'])
            ->assertCreated()->assertJsonPath('data.paid_at', null);

        $this->assertDatabaseCount('payments', 2);
    }

    public function test_timeout_does_not_mark_an_unknown_payment_as_failed_or_allow_duplicate_charges(): void
    {
        $enrollment = Enrollment::factory()->create();
        Sanctum::actingAs($enrollment->student);
        Http::fake(['*' => Http::failedConnection()]);

        $this->postJson('/api/payments/payway', ['enrollment_id' => $enrollment->id, 'amount' => 100])->assertStatus(503);
        $this->postJson('/api/payments/payway', ['enrollment_id' => $enrollment->id, 'amount' => 100])->assertOk();

        $this->assertDatabaseCount('payments', 1);
        $this->assertDatabaseHas('payments', ['enrollment_id' => $enrollment->id, 'status' => 'pending', 'gateway_status' => 'UNKNOWN']);
    }

    public function test_other_students_cannot_view_check_or_cancel_a_payment(): void
    {
        $payment = $this->payment();
        Sanctum::actingAs(User::factory()->create());

        $this->getJson("/api/payments/{$payment->id}/payway/session")->assertNotFound();
        $this->postJson("/api/payments/{$payment->id}/payway/check")->assertNotFound();
        $this->postJson("/api/payments/{$payment->id}/payway/cancel")->assertNotFound();
        $this->postJson('/api/payments/payway', ['enrollment_id' => $payment->enrollment_id, 'amount' => 100])->assertNotFound();

        Http::assertNothingSent();
    }

    public function test_a_late_payment_is_recorded_without_reopening_a_cancelled_enrollment(): void
    {
        $payment = $this->payment();
        $payment->enrollment->update(['status' => 'dropped']);
        Sanctum::actingAs($payment->enrollment->student);
        Http::fake(fn ($request) => Http::response($this->approved($payment)));

        $this->postJson("/api/payments/{$payment->id}/payway/check")->assertOk()->assertJsonPath('data.payment.status', 'verified');

        $this->assertDatabaseHas('enrollments', ['id' => $payment->enrollment_id, 'status' => 'dropped']);
    }

    #[TestWith(['aba'])]
    #[TestWith(['acleda'])]
    #[TestWith(['wing'])]
    #[TestWith(['aba_payway'])]
    public function test_cash_endpoint_cannot_be_used_to_create_unverified_online_payments(string $method): void
    {
        $enrollment = Enrollment::factory()->create();
        Sanctum::actingAs($enrollment->student);

        $this->postJson('/api/payments', ['enrollment_id' => $enrollment->id, 'amount' => 100, 'payment_method' => $method])
            ->assertUnprocessable()->assertJsonValidationErrors('payment_method');

        $this->assertDatabaseCount('payments', 0);
        Http::assertNothingSent();
    }

    public function test_a_declined_purchase_releases_the_reserved_balance(): void
    {
        $enrollment = Enrollment::factory()->create();
        Sanctum::actingAs($enrollment->student);
        Http::fake(fn ($request) => Http::response(['status' => ['code' => '6', 'message' => 'Wrong domain']]));

        $this->postJson('/api/payments/payway', ['enrollment_id' => $enrollment->id, 'amount' => 100])->assertStatus(502);
        $this->assertDatabaseHas('payments', ['enrollment_id' => $enrollment->id, 'status' => 'rejected', 'gateway_status' => 'FAILED']);
    }

    public function test_a_malformed_purchase_response_keeps_the_balance_reserved_until_verified(): void
    {
        $enrollment = Enrollment::factory()->create();
        Sanctum::actingAs($enrollment->student);
        Http::fake(fn ($request) => Http::response(['unexpected' => 'response']));
        $this->postJson('/api/payments/payway', ['enrollment_id' => $enrollment->id, 'amount' => 100])->assertStatus(502);

        $this->assertDatabaseHas('payments', ['enrollment_id' => $enrollment->id, 'status' => 'pending', 'gateway_status' => 'UNKNOWN']);
        $this->assertDatabaseCount('payments', 1);
    }

    #[TestWith(['teacher'])]
    #[TestWith(['admin'])]
    public function test_teachers_and_admin_cannot_start_student_checkouts(string $role): void
    {
        Sanctum::actingAs(User::factory()->create(['role' => $role]));

        $this->postJson('/api/payments/payway', ['enrollment_id' => 1, 'amount' => 100])->assertForbidden();

        $this->assertDatabaseCount('payments', 0);
        Http::assertNothingSent();
    }

    public function test_checkout_requires_authentication(): void
    {
        $this->postJson('/api/payments/payway', ['enrollment_id' => 1, 'amount' => 100])->assertUnauthorized();

        Http::assertNothingSent();
    }

    public function test_khqr_currency_conversion_uses_the_verified_original_usd_order_amount(): void
    {
        $payment = $this->payment();
        Sanctum::actingAs($payment->enrollment->student);
        $check = $this->approved($payment);
        $check['data']['payment_currency'] = 'KHR';
        $check['data']['payment_amount'] = 400000;
        $details = $check;
        $details['data']['original_currency'] = 'USD';
        Http::fake([
            '*/check-transaction-2' => Http::response($check),
            '*/transaction-detail' => Http::response($details),
        ]);

        $this->postJson("/api/payments/{$payment->id}/payway/check")->assertOk()->assertJsonPath('data.payment.status', 'verified');

        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'status' => 'verified', 'amount' => 100]);
        Http::assertSentCount(2);
    }

    public function test_paid_callback_flag_does_not_override_a_pending_or_pre_authorized_bank_response(): void
    {
        $payment = $this->payment();
        Sanctum::actingAs($payment->enrollment->student);
        $result = $this->approved($payment);
        $result['data']['payment_status'] = 'PRE-AUTH';
        Http::fake(fn ($request) => Http::response($result));

        $this->postJson("/api/payments/{$payment->id}/payway/check")->assertOk()->assertJsonPath('data.payment.status', 'pending');

        $this->assertDatabaseHas('enrollments', ['id' => $payment->enrollment_id, 'status' => 'pending']);
    }

    private function payment(float $amount = 100): Payment
    {
        return Enrollment::factory()->create()->payments()->create([
            'amount' => $amount, 'status' => 'pending', 'payment_method' => 'aba_payway',
            'gateway_transaction_id' => Str::upper(Str::random(20)), 'gateway_status' => 'PENDING',
            'checkout_expires_at' => now()->addMinutes(15),
        ]);
    }

    private function approved(Payment $payment): array
    {
        return [
            'status' => ['code' => '00', 'tran_id' => $payment->gateway_transaction_id],
            'data' => [
                'payment_status' => 'APPROVED', 'payment_status_code' => 0,
                'original_amount' => (float) $payment->amount, 'payment_currency' => 'USD',
                'refund_amount' => 0, 'apv' => '123456',
            ],
        ];

    }
}
