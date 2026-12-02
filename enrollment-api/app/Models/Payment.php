<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Payment extends Model
{
    protected $fillable = [
        'enrollment_id',
        'amount',
        'payment_method',
        'receipt_image',
        'status',
        'verified_by',
        'paid_at',
        'gateway_transaction_id',
        'gateway_status',
        'gateway_reference',
        'gateway_checkout_url',
        'gateway_deeplink',
        'gateway_qr_string',
        'gateway_qr_image',
        'gateway_checked_at',
        'checkout_expires_at',
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'decimal:2',
            'paid_at' => 'datetime',
            'gateway_checked_at' => 'datetime',
            'checkout_expires_at' => 'datetime',
        ];
    }

    // ---- Relationships ----

    public function enrollment(): BelongsTo
    {
        return $this->belongsTo(Enrollment::class);
    }

    /** The teacher/admin user who verified or rejected this payment. */
    public function verifier(): BelongsTo
    {
        return $this->belongsTo(User::class, 'verified_by');
    }
}
