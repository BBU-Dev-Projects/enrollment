<?php

namespace Tests\Feature;

use App\Models\Enrollment;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class PaymentReceiptTest extends TestCase
{
    use LazilyRefreshDatabase;

    public static function authorizedRoles(): array
    {
        return ['owner' => ['student'], 'teacher reviewer' => ['teacher'], 'admin reviewer' => ['admin']];
    }

    #[DataProvider('authorizedRoles')]
    public function test_owner_and_reviewers_can_view_the_private_receipt(string $role): void
    {
        Storage::fake('local');
        $enrollment = Enrollment::factory()->create();
        $image = UploadedFile::fake()->image('receipt.png');
        $path = $image->store('receipts', 'local');
        $payment = $enrollment->payments()->create([
            'amount' => 10, 'status' => 'pending', 'payment_method' => 'aba', 'receipt_image' => $path,
        ]);
        $user = $role === 'student' ? $enrollment->student : User::factory()->create(['role' => $role]);
        Sanctum::actingAs($user);

        $response = $this->getJson("/api/payments/{$payment->id}/receipt")
            ->assertOk()->assertHeader('Content-Type', 'image/png');

        $this->assertSame(file_get_contents($image->getRealPath()), $response->streamedContent());
        $this->assertStringContainsString('no-store', $response->headers->get('Cache-Control'));
    }

    public function test_another_student_receives_404_for_someone_elses_receipt(): void
    {
        $enrollment = Enrollment::factory()->create();
        $payment = $enrollment->payments()->create([
            'amount' => 10, 'status' => 'pending', 'payment_method' => 'aba', 'receipt_image' => 'receipts/private.png',
        ]);
        Sanctum::actingAs(User::factory()->create());

        $this->getJson("/api/payments/{$payment->id}/receipt")->assertNotFound();
    }

    public function test_receipt_requires_authentication(): void
    {
        $this->getJson('/api/payments/1/receipt')->assertUnauthorized();
    }

    public function test_missing_receipts_and_missing_payments_return_404(): void
    {
        Storage::fake('local');
        $enrollment = Enrollment::factory()->create();
        $payment = $enrollment->payments()->create([
            'amount' => 10, 'status' => 'pending', 'payment_method' => 'cash',
        ]);
        Sanctum::actingAs($enrollment->student);

        $this->getJson("/api/payments/{$payment->id}/receipt")->assertNotFound();
        $payment->update(['receipt_image' => 'receipts/missing.png']);
        $this->getJson("/api/payments/{$payment->id}/receipt")->assertNotFound();
        $this->getJson('/api/payments/999999/receipt')->assertNotFound();
    }

    public function test_upload_stays_private_and_returns_an_authenticated_receipt_url(): void
    {
        Storage::fake('local');
        Storage::fake('public');
        $enrollment = Enrollment::factory()->create();
        Sanctum::actingAs($enrollment->student);

        $payment = $this->postJson('/api/payments', [
            'enrollment_id' => $enrollment->id, 'amount' => 10, 'payment_method' => 'cash',
            'receipt_image' => UploadedFile::fake()->image('receipt.png'),
        ])->assertCreated()->json('data');

        $this->assertSame(route('payments.receipt', ['id' => $payment['id']]), $payment['receipt_url']);
        Storage::disk('local')->assertExists($payment['receipt_image']);
        Storage::disk('public')->assertMissing($payment['receipt_image']);
        $this->assertDatabaseHas('payments', ['id' => $payment['id'], 'receipt_image' => $payment['receipt_image']]);
    }
}
