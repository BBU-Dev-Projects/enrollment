<?php

namespace Database\Seeders\Demo;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class DemoDatabaseSeeder extends Seeder
{
    public function run(): void
    {
        DB::transaction(function (): void {
            $this->normalizeLabels();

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

    /** Update the earlier sample labels without replacing records or passwords. */
    private function normalizeLabels(): void
    {
        $emails = [
            'admin.demo@example.test' => 'admin@example.test',
            'staff.demo@example.test' => 'teacher@example.test',
            'staff@example.test' => 'teacher@example.test',
        ];

        foreach (['student' => 12, 'teacher' => 4] as $role => $count) {
            for ($number = 1; $number <= $count; $number++) {
                $emails[sprintf('%s%02d.demo@example.test', $role, $number)] = sprintf('%s%02d@example.test', $role, $number);
            }
        }

        $rooms = ['DEMO-A101' => 'A101', 'DEMO-A102' => 'A102', 'DEMO-LAB1' => 'LAB1', 'DEMO-LAB2' => 'LAB2'];

        foreach ([
            ['table' => 'users', 'column' => 'email', 'values' => $emails],
            ['table' => 'teachers', 'column' => 'email', 'values' => $emails],
            ['table' => 'users', 'column' => 'name', 'values' => ['Demo Administrator' => 'Administrator', 'Demo Staff' => 'Teacher']],
            ['table' => 'categories', 'column' => 'name', 'values' => [
                'Demo Programming' => 'Programming',
                'Demo Web Development' => 'Web Development',
                'Demo Mobile Development' => 'Mobile Development',
                'Demo Databases' => 'Databases',
            ]],
            ['table' => 'rooms', 'column' => 'name', 'values' => $rooms],
            ['table' => 'schedules', 'column' => 'room_number', 'values' => $rooms],
            ['table' => 'rooms', 'column' => 'location', 'values' => [
                'Demo building, ground floor' => 'Building A, ground floor',
                'Demo building, first floor' => 'Building A, first floor',
            ]],
            ['table' => 'announcements', 'column' => 'title', 'values' => [
                'Welcome to the demo school' => 'Welcome to our school',
                'Demo enrollment is open' => 'Enrollment is open',
            ]],
            ['table' => 'announcements', 'column' => 'content', 'values' => [
                'Explore the demo courses, compare class schedules, and choose a subject to learn. All course and student records in this demo are fictional.' => 'Explore our courses, compare class schedules, and choose a subject to learn.',
                'Bring a notebook and arrive a few minutes before your class starts. For programming classes, bring a laptop if you have one. Demo computer labs also have practice seats.' => 'Bring a notebook and arrive a few minutes before your class starts. For programming classes, bring a laptop if you have one. Our computer labs also have practice seats.',
            ]],
        ] as $replacement) {
            foreach ($replacement['values'] as $before => $after) {
                DB::table($replacement['table'])->where($replacement['column'], $before)->update([$replacement['column'] => $after]);
            }
        }

        DB::table('users')->where('email', 'teacher@example.test')->where('name', 'Staff')->update(['name' => 'Teacher']);
    }
}
