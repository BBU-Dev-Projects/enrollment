<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * A student can withdraw a cash payment they have not handed over yet,
     * which is different from staff rejecting it.
     */
    public function up(): void
    {
        Schema::table('payments', function (Blueprint $table) {
            $table->enum('status', ['pending', 'verified', 'rejected', 'cancelled'])->default('pending')->change();
        });
    }

    public function down(): void
    {
        DB::table('payments')->where('status', 'cancelled')->update(['status' => 'rejected']);
        Schema::table('payments', function (Blueprint $table) {
            $table->enum('status', ['pending', 'verified', 'rejected'])->default('pending')->change();
        });
    }
};
