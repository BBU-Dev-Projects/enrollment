<?php

namespace Database\Factories;

use Illuminate\Database\Eloquent\Factories\Factory;

class CourseFactory extends Factory
{
    public function definition(): array
    {
        return ['title' => 'Computer skills', 'category' => 'computer', 'level' => 'Beginner', 'fee' => 100, 'duration_months' => 3, 'is_active' => true];
    }
}
