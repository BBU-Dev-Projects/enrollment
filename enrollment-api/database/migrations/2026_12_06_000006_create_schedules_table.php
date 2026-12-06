<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('schedules', function (Blueprint $table) {
            $table->id();
            $table->foreignId('course_id')->constrained('courses')->cascadeOnDelete();
            $table->foreignId('teacher_id')->nullable()->constrained('teachers')->restrictOnDelete();
            $table->foreignId('room_id')->nullable()->constrained('rooms')->restrictOnDelete();
            $table->string('teacher_name');
            $table->string('room_number', 20);
            $table->enum('shift', ['morning', 'afternoon', 'evening']);
            $table->json('days');
            $table->time('start_time');
            $table->time('end_time');
            $table->unsignedSmallInteger('max_capacity')->default(30);
            $table->date('start_date')->nullable();
            $table->date('end_date')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();

            $table->index(['course_id', 'shift']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('schedules');
    }
};
