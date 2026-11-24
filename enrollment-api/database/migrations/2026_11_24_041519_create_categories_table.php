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
        Schema::create('categories', function (Blueprint $table) {
            $table->id();
            $table->string('name', 100)->unique();
            $table->string('slug')->unique();
            $table->timestamps();
        });

        DB::table('categories')->insert([
            ['name' => 'Computer', 'slug' => 'computer', 'created_at' => now(), 'updated_at' => now()],
            ['name' => 'English', 'slug' => 'english', 'created_at' => now(), 'updated_at' => now()],
        ]);

        Schema::table('courses', function (Blueprint $table) {
            $table->string('category')->change();
        });
        Schema::table('courses', function (Blueprint $table) {
            $table->foreign('category')->references('slug')->on('categories')->restrictOnDelete();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        if (DB::table('courses')->whereNotIn('category', ['computer', 'english'])->exists()) {
            throw new RuntimeException('Reassign courses to Computer or English before rolling back categories.');
        }

        Schema::table('courses', function (Blueprint $table) {
            $table->dropForeign(['category']);
        });
        Schema::table('courses', function (Blueprint $table) {
            $table->enum('category', ['computer', 'english'])->change();
        });
        Schema::dropIfExists('categories');
    }
};
