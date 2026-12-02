<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Api\Concerns\ApiResponses;
use App\Http\Controllers\Controller;
use App\Http\Resources\PaymentResource;
use App\Models\Enrollment;
use App\Models\Payment;
use App\Services\PayWayService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class PayWayController extends Controller
{
    use ApiResponses;

    public function __construct(private PayWayService $payway) {}

    public function options(): JsonResponse
    {
        return response()->json(['success' => true, 'data' => ['cash' => true, 'aba_payway' => $this->payway->isConfigured()]]);
    }

    public function store(Request $request): JsonResponse
    {
        if ($request->user()->role !== 'student') {
            $this->fail('Only students can start a payment.', 403);
        }
        $data = $request->validate([
            'enrollment_id' => ['required', 'integer'],
            'amount' => ['required', 'numeric', 'decimal:0,2', 'min:0.01', 'max:99999'],
        ]);
        if (! $this->payway->isConfigured()) {
            $this->fail('ABA PayWay is not available yet. Choose Cash or try later.', 503);
        }
        [$payment, $created] = DB::transaction(function () use ($request, $data) {
            $enrollment = Enrollment::with('course')->where('student_id', $request->user()->id)
                ->lockForUpdate()->find($data['enrollment_id']);
            if (! $enrollment) {
                $this->fail('Enrollment not found.', 404);
            }
            if (! in_array($enrollment->status, ['pending', 'approved'], true)) {
                $this->fail('This enrollment cannot accept payments.', 409);
            }
            $pending = $enrollment->payments()->where('status', 'pending')->first();
            if ($pending) {
                if ($pending->payment_method === 'aba_payway' && (int) round((float) $pending->amount * 100) === (int) round((float) $data['amount'] * 100)) {
                    return [$pending, false];
                }
                $this->fail('Complete or cancel your existing payment before starting another.', 409);
            }
            $paid = (int) round((float) $enrollment->payments()->where('status', 'verified')->sum('amount') * 100);
            $remaining = (int) round((float) $enrollment->course->fee * 100) - $paid;
            $amount = (int) round((float) $data['amount'] * 100);
            if ($remaining <= 0 || $amount > $remaining) {
                $this->fail('Amount exceeds the remaining enrollment balance.', 422);
            }
            $payment = $enrollment->payments()->create([
                'amount' => $amount / 100,
                'payment_method' => 'aba_payway',
                'status' => 'pending',
                'gateway_transaction_id' => Str::upper(Str::random(20)),
                'gateway_status' => 'CREATING',
                'checkout_expires_at' => now()->addMinutes((int) config('payway.lifetime')),
            ]);

            return [$payment, true];
        }, 3);
        if ($created) {
            $payment = $this->payway->initialize($payment);
        }

        return $this->respond($payment, $created ? 201 : 200);
    }

    public function session(Request $request, int $id): JsonResponse
    {
        return $this->respond($this->owned($request, $id));
    }

    public function check(Request $request, int $id): JsonResponse
    {
        return $this->respond($this->payway->refresh($this->owned($request, $id)));
    }

    public function cancel(Request $request, int $id): JsonResponse
    {
        return $this->respond($this->payway->cancel($this->owned($request, $id)));
    }

    public function callback(Request $request): JsonResponse
    {
        $body = $request->json()->all();
        if (! $this->payway->validCallback($body, (string) $request->header('X-PayWay-HMAC-SHA512', ''))) {
            $this->fail('Invalid PayWay callback signature.', 401);
        }
        $request->validate(['tran_id' => ['required', 'string', 'max:20']]);
        $payment = Payment::where('payment_method', 'aba_payway')->where('gateway_transaction_id', $body['tran_id'])->first();
        if (! $payment) {
            $this->fail('Payment not found.', 404);
        }
        $this->payway->refresh($payment);

        return response()->json(['success' => true]);
    }

    private function owned(Request $request, int $id): Payment
    {
        $payment = Payment::where('payment_method', 'aba_payway')
            ->whereHas('enrollment', fn ($query) => $query->where('student_id', $request->user()->id))
            ->find($id);
        if (! $payment) {
            $this->fail('Payment not found.', 404);
        }

        return $payment;
    }

    private function respond(Payment $payment, int $status = 200): JsonResponse
    {
        $open = $payment->status === 'pending' && $payment->checkout_expires_at?->isFuture();

        return response()->json([
            'success' => true,
            'data' => [
                'payment' => (new PaymentResource($payment->load(['enrollment.course', 'verifier'])))->resolve(),
                'checkout_url' => $open ? $payment->gateway_checkout_url : null,
                'aba_deeplink' => $open ? $payment->gateway_deeplink : null,
                'qr_string' => $open ? $payment->gateway_qr_string : null,
                'qr_image' => $open ? $payment->gateway_qr_image : null,
                'expires_at' => $open ? $payment->checkout_expires_at?->toIso8601String() : null,
            ],
        ], $status)->header('Cache-Control', 'no-store');
    }
}
