<?php

namespace Database\Seeders\Demo;

use App\Models\Course;
use App\Models\Room;
use App\Models\Schedule;
use App\Models\Teacher;
use Illuminate\Database\Seeder;

class ScheduleSeeder extends Seeder
{
    public function run(): void
    {
        $startDate = today()->addWeek()->startOfWeek();

        foreach ([
            ['course' => 'Python Programming', 'teacher' => 'teacher01@example.test', 'room' => 'LAB1', 'shift' => 'morning', 'days' => ['Mon', 'Wed', 'Fri'], 'start_time' => '08:00:00', 'end_time' => '09:30:00'],
            ['course' => 'HTML & CSS', 'teacher' => 'teacher02@example.test', 'room' => 'LAB2', 'shift' => 'morning', 'days' => ['Mon', 'Wed', 'Fri'], 'start_time' => '08:00:00', 'end_time' => '09:30:00'],
            ['course' => 'JavaScript Essentials', 'teacher' => 'teacher02@example.test', 'room' => 'LAB2', 'shift' => 'afternoon', 'days' => ['Tue', 'Thu', 'Sat'], 'start_time' => '13:00:00', 'end_time' => '14:30:00'],
            ['course' => 'Flutter App Development', 'teacher' => 'teacher03@example.test', 'room' => 'A101', 'shift' => 'evening', 'days' => ['Mon', 'Wed', 'Fri'], 'start_time' => '17:30:00', 'end_time' => '19:00:00'],
            ['course' => 'SQL Fundamentals', 'teacher' => 'teacher04@example.test', 'room' => 'A102', 'shift' => 'afternoon', 'days' => ['Mon', 'Wed', 'Fri'], 'start_time' => '13:30:00', 'end_time' => '15:00:00'],
            ['course' => 'Git & GitHub', 'teacher' => 'teacher01@example.test', 'room' => 'LAB1', 'shift' => 'morning', 'days' => ['Tue', 'Thu', 'Sat'], 'start_time' => '08:00:00', 'end_time' => '09:30:00'],
        ] as $definition) {
            $course = Course::where('title', $definition['course'])->where('category', 'like', 'demo-%')->firstOrFail();
            $teacher = Teacher::where('email', $definition['teacher'])->firstOrFail();
            $room = Room::where('name', $definition['room'])->firstOrFail();

            Schedule::firstOrCreate(
                ['course_id' => $course->id, 'teacher_id' => $teacher->id, 'room_id' => $room->id, 'shift' => $definition['shift']],
                [
                    'teacher_name' => $teacher->name,
                    'room_number' => $room->name,
                    'days' => $definition['days'],
                    'start_time' => $definition['start_time'],
                    'end_time' => $definition['end_time'],
                    'max_capacity' => $room->capacity,
                    'start_date' => $startDate,
                    'end_date' => $startDate->copy()->addMonthsNoOverflow($course->duration_months)->subDay(),
                    'is_active' => true,
                ],
            );
        }
    }
}
