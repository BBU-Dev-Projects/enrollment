<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        foreach (['computer' => 'Computer', 'english' => 'English'] as $slug => $name) {
            DB::table('categories')
                ->where('slug', $slug)
                ->where('name', $name)
                ->whereNotIn('slug', DB::table('courses')->select('category'))
                ->delete();
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        // Removed default data is intentionally not recreated on rollback.
    }
};
