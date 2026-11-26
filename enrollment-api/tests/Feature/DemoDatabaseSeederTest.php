<?php

namespace Tests\Feature;

use App\Models\Announcement;
use App\Models\Category;
use App\Models\Course;
use App\Models\Room;
use App\Models\Schedule;
use App\Models\Teacher;
use App\Models\User;
use Database\Seeders\Demo\DemoDatabaseSeeder;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\TestWith;
use Tests\TestCase;

class DemoDatabaseSeederTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_demo_courses_are_enrollable_and_include_benefits_lessons_and_youtube_materials(): void
    {
        $this->travelTo(now()->setDate(2026, 11, 26)->startOfDay());

        $this->seed(DemoDatabaseSeeder::class);

        $this->assertDatabaseCount('categories', 4);
        $this->assertDatabaseCount('teachers', 5);
        $this->assertDatabaseCount('rooms', 4);
        $this->assertDatabaseCount('announcements', 4);
        $this->getJson('/api/courses')->assertOk()->assertJsonCount(6, 'data');
        $this->getJson('/api/announcements')->assertOk()->assertJsonCount(4, 'data');

        Sanctum::actingAs(User::where('email', 'admin@example.test')->firstOrFail());

        foreach (Course::with(['lessons.materials', 'schedules.teacher', 'schedules.room'])->get() as $course) {
            $this->assertNotEmpty($course->description);
            $this->assertNotEmpty($course->included_items);
            $this->assertNotEmpty($course->learning_outcomes);
            $this->assertTrue($course->has_certificate);
            $this->assertStringStartsWith('https://www.youtube.com/watch?v=', $course->preview_video_url);
            $this->assertCount(3, $course->lessons);

            $schedule = $course->schedules->sole();
            $this->assertSame('2026-11-30', $schedule->start_date->toDateString());
            $this->assertSame('upcoming', $schedule->lifecycleStatus());
            $this->assertSame($schedule->teacher->name, $schedule->teacher_name);
            $this->assertSame($schedule->room->name, $schedule->room_number);
            $this->assertLessThanOrEqual($schedule->room->capacity, $schedule->max_capacity);

            foreach ($course->lessons as $lesson) {
                $this->assertNotEmpty($lesson->summary);
                $material = $lesson->materials->sole();
                $this->assertSame('link', $material->type);
                $this->assertStringStartsWith('https://www.youtube.com/watch?v=', $material->url);
            }

            $this->getJson('/api/courses/'.$course->id.'/materials')
                ->assertOk()
                ->assertJsonCount(3, 'data')
                ->assertJsonPath('data.0.materials.0.url', $course->lessons->first()->materials->sole()->url);
        }
    }

    public function test_rerunning_the_demo_preserves_edits_and_existing_records_without_duplicates(): void
    {
        $this->freezeTime();
        $this->seed(DemoDatabaseSeeder::class);
        $customCourse = Course::factory()->create();
        $student = User::where('email', 'student01@example.test')->firstOrFail();
        $student->update(['name' => 'Edited student', 'password' => 'updated-demo-password', 'is_active' => false]);
        $studentPassword = $student->password;
        $course = Course::where('title', 'Python Programming')->firstOrFail();
        $course->update(['fee' => 99, 'description' => 'Edited course description', 'is_active' => false]);
        $lesson = $course->lessons()->firstOrFail();
        $lesson->update(['summary' => 'Edited lesson summary']);
        $material = $lesson->materials()->firstOrFail();
        $material->update(['url' => 'https://www.youtube.com/watch?v=rfscVS0vtbw&t=120']);
        $schedule = $course->schedules()->firstOrFail();
        $originalStart = $schedule->start_date->toDateString();
        $this->travel(2)->days();

        $this->seed(DemoDatabaseSeeder::class);

        $this->assertDatabaseCount('users', 18);
        $this->assertSame(12, User::where('role', 'student')->count());
        $this->assertDatabaseCount('teachers', 5);
        $this->assertDatabaseCount('rooms', 4);
        $this->assertDatabaseCount('categories', 5);
        $this->assertDatabaseCount('courses', 7);
        $this->assertDatabaseCount('course_lessons', 18);
        $this->assertDatabaseCount('lesson_materials', 18);
        $this->assertDatabaseCount('schedules', 6);
        $this->assertDatabaseCount('announcements', 4);
        $this->assertModelExists($customCourse);
        $this->assertDatabaseHas('users', ['id' => $student->id, 'name' => 'Edited student', 'password' => $studentPassword, 'is_active' => false]);
        $this->assertDatabaseHas('courses', ['id' => $course->id, 'fee' => 99, 'description' => 'Edited course description', 'is_active' => false]);
        $this->assertDatabaseHas('course_lessons', ['id' => $lesson->id, 'summary' => 'Edited lesson summary']);
        $this->assertDatabaseHas('lesson_materials', ['id' => $material->id, 'url' => 'https://www.youtube.com/watch?v=rfscVS0vtbw&t=120']);
        $this->assertSame($originalStart, $schedule->fresh()->start_date->toDateString());
    }

    #[TestWith(['admin@example.test', 'admin'])]
    #[TestWith(['teacher@example.test', 'teacher'])]
    #[TestWith(['teacher01@example.test', 'teacher'])]
    #[TestWith(['student01@example.test', 'student'])]
    public function test_demo_accounts_can_log_in_with_their_expected_roles(string $email, string $role): void
    {
        $this->freezeTime();
        $this->seed(DemoDatabaseSeeder::class);

        $this->postJson('/api/auth/login', ['email' => $email, 'password' => 'password'])
            ->assertOk()
            ->assertJsonPath('user.role', $role)
            ->assertJsonPath('user.is_active', true);
    }

    public function test_existing_sample_labels_are_cleaned_without_replacing_records_or_passwords(): void
    {
        $this->freezeTime();
        $admin = User::factory()->admin()->create(['name' => 'Demo Administrator', 'email' => 'admin.demo@example.test']);
        $password = $admin->password;
        $student = User::factory()->create(['email' => 'student01.demo@example.test']);
        $teacher = Teacher::factory()->create(['email' => 'teacher01.demo@example.test']);
        $teacherLogin = User::factory()->teacher()->create(['email' => $teacher->email]);
        $formerStaff = User::factory()->teacher()->create(['name' => 'Staff', 'email' => 'staff@example.test']);
        $room = Room::factory()->create(['name' => 'DEMO-LAB1', 'location' => 'Demo building, first floor']);
        $category = Category::factory()->create(['name' => 'Demo Programming', 'slug' => 'demo-programming']);
        $course = Course::factory()->create(['title' => 'Python Programming', 'category' => $category->slug]);
        $schedule = Schedule::factory()->for($course)->for($teacher)->for($room)->create(['room_number' => 'DEMO-LAB1', 'shift' => 'morning']);
        $announcement = Announcement::factory()->create([
            'title' => 'Welcome to the demo school',
            'content' => 'Explore the demo courses, compare class schedules, and choose a subject to learn. All course and student records in this demo are fictional.',
        ]);

        $this->seed(DemoDatabaseSeeder::class);

        $this->assertDatabaseCount('users', 18);
        $this->assertDatabaseCount('teachers', 5);
        $this->assertDatabaseCount('rooms', 4);
        $this->assertDatabaseCount('categories', 4);
        $this->assertDatabaseCount('courses', 6);
        $this->assertDatabaseCount('schedules', 6);
        $this->assertDatabaseCount('announcements', 4);
        $this->assertDatabaseHas('users', ['id' => $admin->id, 'name' => 'Administrator', 'email' => 'admin@example.test', 'password' => $password]);
        $this->assertDatabaseHas('users', ['id' => $student->id, 'email' => 'student01@example.test']);
        $this->assertDatabaseHas('users', ['id' => $teacherLogin->id, 'email' => 'teacher01@example.test']);
        $this->assertDatabaseHas('users', ['id' => $formerStaff->id, 'name' => 'Teacher', 'email' => 'teacher@example.test']);
        $this->assertDatabaseHas('teachers', ['id' => $teacher->id, 'email' => 'teacher01@example.test']);
        $this->assertDatabaseHas('rooms', ['id' => $room->id, 'name' => 'LAB1', 'location' => 'Building A, first floor']);
        $this->assertDatabaseHas('categories', ['id' => $category->id, 'name' => 'Programming']);
        $this->assertDatabaseHas('schedules', ['id' => $schedule->id, 'room_id' => $room->id, 'room_number' => 'LAB1']);
        $this->assertDatabaseHas('announcements', ['id' => $announcement->id, 'title' => 'Welcome to our school', 'content' => 'Explore our courses, compare class schedules, and choose a subject to learn.']);
    }

    public function test_a_seeding_conflict_rolls_back_the_demo_and_preserves_existing_data(): void
    {
        $category = Category::factory()->create(['name' => 'Programming', 'slug' => 'custom-programming']);
        $this->expectException(QueryException::class);

        try {
            $this->seed(DemoDatabaseSeeder::class);
        } finally {
            $this->assertModelExists($category);
            $this->assertDatabaseCount('categories', 1);
            $this->assertDatabaseCount('users', 0);
            $this->assertDatabaseCount('teachers', 0);
            $this->assertDatabaseCount('rooms', 0);
            $this->assertDatabaseCount('courses', 0);
        }
    }
}
