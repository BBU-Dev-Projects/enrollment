<?php

namespace Database\Factories;

use App\Models\Course;
use App\Models\CourseLesson;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<CourseLesson>
 */
class CourseLessonFactory extends Factory
{
    public function definition(): array
    {
        return [
            'course_id' => Course::factory(),
            'position' => fake()->numberBetween(1, 20),
            'title' => fake()->sentence(3),
            'summary' => fake()->sentence(),
        ];
    }
}
