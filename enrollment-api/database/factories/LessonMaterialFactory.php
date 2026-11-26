<?php

namespace Database\Factories;

use App\Models\CourseLesson;
use App\Models\LessonMaterial;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<LessonMaterial>
 */
class LessonMaterialFactory extends Factory
{
    public function definition(): array
    {
        return [
            'course_lesson_id' => CourseLesson::factory(),
            'type' => 'link',
            'title' => fake()->sentence(3),
            'url' => 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        ];
    }

    public function file(string $path = 'materials/notes.pdf'): static
    {
        return $this->state(fn () => [
            'type' => 'file',
            'url' => null,
            'file_path' => $path,
            'original_name' => 'notes.pdf',
            'mime_type' => 'application/pdf',
            'size' => 1024,
        ]);
    }
}
