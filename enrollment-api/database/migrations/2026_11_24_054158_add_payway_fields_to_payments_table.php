<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('payments', function (Blueprint $table) {
            $table->string('payment_method', 30)->change();
            $table->string('gateway_transaction_id', 20)->nullable()->unique();
            $table->string('gateway_status', 30)->nullable();
            $table->string('gateway_reference', 100)->nullable();
            $table->text('gateway_checkout_url')->nullable();
            $table->text('gateway_deeplink')->nullable();
            $table->timestamp('gateway_checked_at')->nullable();
            $table->timestamp('checkout_expires_at')->nullable();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        if (DB::table('payments')->where('payment_method', 'aba_payway')->exists()) {
            throw new RuntimeException('PayWay payment history must be preserved. Use a forward migration.');
        }
        Schema::table('payments', function (Blueprint $table) {
            $table->dropUnique(['gateway_transaction_id']);
            $table->dropColumn(['gateway_transaction_id', 'gateway_status', 'gateway_reference', 'gateway_checkout_url', 'gateway_deeplink', 'gateway_checked_at', 'checkout_expires_at']);
            $table->enum('payment_method', ['aba', 'acleda', 'wing', 'cash'])->change();
        });
    }
};
