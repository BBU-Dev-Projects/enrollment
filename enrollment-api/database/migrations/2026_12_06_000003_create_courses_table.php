<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('courses', function (Blueprint $table) {
            $table->id();
            $table->string('title');
            $table->text('description')->nullable();
            $table->json('learning_outcomes')->nullable();
            $table->json('included_items')->nullable();
            $table->string('preview_video_url', 2048)->nullable();
            $table->boolean('has_certificate')->default(false);
            $table->string('category');
            $table->foreign('category')->references('slug')->on('categories')->restrictOnDelete();
            $table->string('level', 50)->default('Beginner');
            $table->decimal('fee', 10, 2);
            $table->unsignedTinyInteger('duration_months');
            $table->string('thumbnail_image')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('courses');
    }
};
