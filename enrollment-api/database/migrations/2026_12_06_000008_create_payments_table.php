<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('payments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('enrollment_id')->constrained('enrollments')->cascadeOnDelete();
            $table->decimal('amount', 10, 2);
            $table->string('payment_method', 30);
            $table->string('receipt_image')->nullable();
            $table->enum('status', ['pending', 'verified', 'rejected', 'cancelled'])
                ->default('pending')
                ->index();
            $table->foreignId('verified_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('paid_at')->nullable();
            $table->string('gateway_transaction_id', 20)->nullable()->unique();
            $table->string('gateway_status', 30)->nullable();
            $table->string('gateway_reference', 100)->nullable();
            $table->text('gateway_checkout_url')->nullable();
            $table->text('gateway_deeplink')->nullable();
            $table->text('gateway_qr_string')->nullable();
            $table->mediumText('gateway_qr_image')->nullable();
            $table->timestamp('gateway_checked_at')->nullable();
            $table->timestamp('checkout_expires_at')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('payments');
    }
};
