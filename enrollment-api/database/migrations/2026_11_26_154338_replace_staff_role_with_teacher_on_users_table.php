<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /** SQLite must disable foreign keys before rebuilding users outside a transaction. */
    public $withinTransaction = false;

    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::withoutForeignKeyConstraints(function (): void {
            Schema::table('users', function (Blueprint $table) {
                $table->string('role', 20)->default('student')->change();
            });

            DB::table('users')->where('role', 'staff')->update(['role' => 'teacher']);

            Schema::table('users', function (Blueprint $table) {
                $table->enum('role', ['student', 'teacher', 'admin'])->default('student')->change();
            });
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::withoutForeignKeyConstraints(function (): void {
            Schema::table('users', function (Blueprint $table) {
                $table->string('role', 20)->default('student')->change();
            });

            DB::table('users')->where('role', 'teacher')->update(['role' => 'staff']);

            Schema::table('users', function (Blueprint $table) {
                $table->enum('role', ['student', 'staff', 'admin'])->default('student')->change();
            });
        });
    }
};
