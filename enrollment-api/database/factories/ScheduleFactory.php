<?php

namespace Database\Factories;

use App\Models\Course;
use App\Models\Room;
use App\Models\Teacher;
use Illuminate\Database\Eloquent\Factories\Factory;

class ScheduleFactory extends Factory
{
    public function definition(): array
    {
        return [
            'course_id' => Course::factory(), 'teacher_id' => Teacher::factory(), 'room_id' => Room::factory(),
            'teacher_name' => fn (array $attributes) => Teacher::findOrFail($attributes['teacher_id'])->name,
            'room_number' => fn (array $attributes) => Room::findOrFail($attributes['room_id'])->name,
            'shift' => 'morning', 'days' => ['Mon', 'Wed'], 'start_time' => '07:30', 'end_time' => '09:00', 'max_capacity' => 30,
            'start_date' => today()->addWeek()->toDateString(),
            'end_date' => today()->addMonths(3)->toDateString(),
            'is_active' => true,
        ];
    }
}
