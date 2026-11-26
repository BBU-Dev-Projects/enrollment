<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Details shown on the course page so students know what they are paying for.
     */
    public function up(): void
    {
        Schema::table('courses', function (Blueprint $table) {
            $table->json('learning_outcomes')->nullable()->after('description');
            $table->string('preview_video_url', 2048)->nullable()->after('learning_outcomes');
            $table->boolean('has_certificate')->default(false)->after('preview_video_url');
        });
    }

    public function down(): void
    {
        Schema::table('courses', function (Blueprint $table) {
            $table->dropColumn(['learning_outcomes', 'preview_video_url', 'has_certificate']);
        });
    }
};
