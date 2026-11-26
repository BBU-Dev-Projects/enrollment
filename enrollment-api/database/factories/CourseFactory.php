<?php

namespace Database\Factories;

use App\Models\Category;
use Illuminate\Database\Eloquent\Factories\Factory;

class CourseFactory extends Factory
{
    public function definition(): array
    {
        return ['title' => 'Computer skills', 'category' => fn (): string => Category::factory()->create()->slug, 'level' => 'Beginner', 'fee' => 100, 'duration_months' => 3, 'is_active' => true];
    }
}
