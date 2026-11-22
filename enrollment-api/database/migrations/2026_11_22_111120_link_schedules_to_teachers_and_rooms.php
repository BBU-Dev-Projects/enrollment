<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('schedules', function (Blueprint $table) {
            $table->foreignId('teacher_id')->nullable()->constrained('teachers')->restrictOnDelete();
            $table->foreignId('room_id')->nullable()->constrained('rooms')->restrictOnDelete();
        });

        // Preserve existing assignments; these records come from real schedules, not demo seeders.
        DB::transaction(function () {
            foreach (DB::table('schedules')->orderBy('id')->get() as $schedule) {
                $teacherId = DB::table('teachers')->where('name', $schedule->teacher_name)->value('id');
                if ($teacherId === null) {
                    $teacherId = DB::table('teachers')->insertGetId([
                        'name' => $schedule->teacher_name,
                        'is_active' => true,
                        'created_at' => now(),
                        'updated_at' => now(),
                    ]);
                }

                $roomId = DB::table('rooms')->where('name', $schedule->room_number)->value('id');
                if ($roomId === null) {
                    $roomId = DB::table('rooms')->insertGetId([
                        'name' => $schedule->room_number,
                        'capacity' => max(1, DB::table('schedules')->where('room_number', $schedule->room_number)->max('max_capacity')),
                        'is_active' => true,
                        'created_at' => now(),
                        'updated_at' => now(),
                    ]);
                }
                DB::table('schedules')->where('id', $schedule->id)->update([
                    'teacher_id' => $teacherId,
                    'room_id' => $roomId,
                ]);
            }
        });
    }

    public function down(): void
    {
        Schema::table('schedules', function (Blueprint $table) {
            $table->dropConstrainedForeignId('teacher_id');
            $table->dropConstrainedForeignId('room_id');
        });
    }
};
