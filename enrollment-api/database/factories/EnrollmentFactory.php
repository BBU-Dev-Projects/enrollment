<?php

namespace Database\Factories;

use App\Models\Schedule;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

class EnrollmentFactory extends Factory
{
    public function definition(): array
    {
        return [
            'student_id' => User::factory(),
            'schedule_id' => Schedule::factory(),
            'course_id' => fn (array $attributes) => Schedule::findOrFail($attributes['schedule_id'])->course_id,
            'status' => 'pending',
            'enrolled_date' => '2026-11-22',
        ];
    }
}
