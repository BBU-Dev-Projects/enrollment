<?php

namespace App\Http\Resources;

use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Payment */
class PaymentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'enrollment_id' => $this->enrollment_id,
            'amount' => (float) $this->amount,
            'payment_method' => $this->payment_method,
            'receipt_image' => $this->receipt_image,
            'receipt_url' => $this->receipt_image
                ? route('payments.receipt', ['id' => $this->id])
                : null,
            'status' => $this->status,
            'verified_by' => $this->verified_by,
            'verifier_name' => $this->payment_method === 'aba_payway' && $this->status === 'verified' ? 'ABA PayWay' : $this->whenLoaded('verifier', fn () => $this->verifier?->name),
            'paid_at' => $this->paid_at?->toDateTimeString(),
            'created_at' => $this->created_at?->toDateTimeString(),
            'gateway_transaction_id' => $this->gateway_transaction_id,
            'gateway_status' => $this->gateway_status,
            'gateway_reference' => $this->gateway_reference,
            'checkout_expires_at' => $this->checkout_expires_at?->toIso8601String(),
            'enrollment' => new EnrollmentResource($this->whenLoaded('enrollment')),
        ];
    }
}
