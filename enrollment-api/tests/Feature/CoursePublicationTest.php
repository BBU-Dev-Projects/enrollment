<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Course;
use App\Models\Schedule;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\TestWith;
use Tests\TestCase;

class CoursePublicationTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_a_course_must_be_created_as_a_draft_before_adding_classes(): void
    {
        Category::factory()->create(['name' => 'Computer', 'slug' => 'computer']);
        Sanctum::actingAs(User::factory()->admin()->create());
        $fields = ['title' => 'Computer basics', 'category' => 'computer', 'level' => 'Beginner', 'fee' => 100, 'duration_months' => 3];

        $this->postJson('/api/admin/courses', $fields + ['is_active' => true])->assertUnprocessable();
        $this->postJson('/api/admin/courses', $fields)->assertCreated()->assertJsonPath('data.is_active', false);

        $this->assertDatabaseCount('courses', 1);
        $this->assertDatabaseHas('courses', ['title' => 'Computer basics', 'is_active' => false]);
    }

    #[TestWith(['missing'])]
    #[TestWith(['undated'])]
    #[TestWith(['closed'])]
    #[TestWith(['ended'])]
    public function test_students_cannot_browse_or_publish_courses_without_usable_classes(string $condition): void
    {
        $course = Course::factory()->create(['is_active' => false]);
        $attributes = match ($condition) {
            'undated' => ['start_date' => null, 'end_date' => null],
            'closed' => ['is_active' => false],
            'ended' => ['start_date' => today()->subMonths(3), 'end_date' => today()->subDay()],
            default => null,
        };
        if ($attributes !== null) {
            Schedule::factory()->for($course)->create($attributes);
        }
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->getJson('/api/courses')->assertOk()->assertJsonCount(0, 'data');
        $this->postJson("/api/admin/courses/{$course->id}", ['is_active' => true])->assertUnprocessable()
            ->assertJsonPath('message', 'Add an open schedule with a teacher, room, and class dates before publishing.');
    }

    public function test_a_draft_with_a_ready_class_can_be_published_and_enrolled_in(): void
    {
        $course = Course::factory()->create(['is_active' => false]);
        $schedule = Schedule::factory()->for($course)->create();
        Schedule::factory()->for($course)->create(['is_active' => false]);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->getJson('/api/courses')->assertOk()->assertJsonCount(0, 'data');
        $this->postJson("/api/admin/courses/{$course->id}", ['is_active' => true])->assertOk();
        $this->getJson('/api/courses')->assertOk()->assertJsonPath('data.0.id', $course->id)->assertJsonPath('data.0.schedules_count', 1);
        $this->getJson("/api/courses/{$course->id}")->assertOk()->assertJsonCount(1, 'data.schedules');
        Sanctum::actingAs(User::factory()->create());
        $this->postJson('/api/enrollments', ['schedule_id' => $schedule->id])->assertCreated();

        $this->assertDatabaseHas('courses', ['id' => $course->id, 'is_active' => true]);
        $this->assertDatabaseHas('enrollments', ['schedule_id' => $schedule->id, 'status' => 'pending']);
    }

    public function test_an_existing_published_course_can_be_corrected_before_a_class_is_added(): void
    {
        $course = Course::factory()->create(['is_active' => true]);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson("/api/admin/courses/{$course->id}", [
            'title' => 'Updated course',
            'duration_months' => 2,
            'is_active' => true,
        ])->assertOk()->assertJsonPath('data.title', 'Updated course')
            ->assertJsonPath('data.duration_months', 2);

        $this->getJson('/api/courses')->assertOk()->assertJsonCount(0, 'data');
        Schedule::factory()->for($course)->create();
        $this->getJson('/api/courses')->assertOk()->assertJsonPath('data.0.id', $course->id);
    }
}
