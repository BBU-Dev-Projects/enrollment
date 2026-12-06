<?php

namespace Database\Seeders\Demo;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class DemoDatabaseSeeder extends Seeder
{
    public function run(): void
    {
        DB::transaction(function (): void {
            $this->call([
                UserSeeder::class,
                StudentSeeder::class,
                TeacherSeeder::class,
                RoomSeeder::class,
                CategorySeeder::class,
                CourseSeeder::class,
                ScheduleSeeder::class,
                AnnouncementSeeder::class,
            ]);
        });
    }
}
