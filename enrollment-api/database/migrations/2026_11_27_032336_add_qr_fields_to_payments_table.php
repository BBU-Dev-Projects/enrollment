<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * PayWay's KHQR response: the QR text and a ready-made PNG (data URI).
     */
    public function up(): void
    {
        Schema::table('payments', function (Blueprint $table) {
            $table->text('gateway_qr_string')->nullable()->after('gateway_deeplink');
            $table->mediumText('gateway_qr_image')->nullable()->after('gateway_qr_string');
        });
    }

    public function down(): void
    {
        Schema::table('payments', function (Blueprint $table) {
            $table->dropColumn(['gateway_qr_string', 'gateway_qr_image']);
        });
    }
};
