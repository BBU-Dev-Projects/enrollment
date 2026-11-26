<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Course;
use App\Models\CourseLesson;
use App\Models\Enrollment;
use App\Models\LessonMaterial;
use App\Models\Schedule;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\Attributes\TestWith;
use Tests\TestCase;

class CourseContentTest extends TestCase
{
    use LazilyRefreshDatabase;

    private function publishedCourseWithMaterials(): Course
    {
        $course = Course::factory()->create([
            'is_active' => true,
            'learning_outcomes' => ['Build a web page', 'Style it with CSS'],
            'included_items' => ['Textbook', 'Practice sessions'],
            'preview_video_url' => 'https://www.youtube.com/watch?v=intro',
            'has_certificate' => true,
        ]);
        Schedule::factory()->for($course)->create();
        $lesson = CourseLesson::factory()->for($course)->create(['position' => 1, 'title' => 'HTML basics']);
        LessonMaterial::factory()->for($lesson, 'lesson')->create(['title' => 'Lesson video', 'url' => 'https://youtu.be/secret']);
        LessonMaterial::factory()->for($lesson, 'lesson')->file()->create(['title' => 'Slides']);

        return $course;
    }

    public function test_the_course_page_advertises_the_outline_without_revealing_materials(): void
    {
        $course = $this->publishedCourseWithMaterials();

        $response = $this->getJson("/api/courses/{$course->id}")->assertOk()
            ->assertJsonPath('data.learning_outcomes', ['Build a web page', 'Style it with CSS'])
            ->assertJsonPath('data.included_items', ['Textbook', 'Practice sessions'])
            ->assertJsonPath('data.preview_video_url', 'https://www.youtube.com/watch?v=intro')
            ->assertJsonPath('data.has_certificate', true)
            ->assertJsonPath('data.lessons_count', 1)
            ->assertJsonPath('data.materials_count', 2)
            ->assertJsonPath('data.lessons.0.title', 'HTML basics')
            ->assertJsonPath('data.lessons.0.materials.0.link_host', 'youtu.be')
            ->assertJsonPath('data.lessons.0.materials.1.extension', 'pdf');

        $this->assertStringNotContainsString('secret', $response->getContent());
        $this->assertStringNotContainsString('download_url', $response->getContent());
    }

    #[TestWith([null])]
    #[TestWith(['pending'])]
    #[TestWith(['rejected'])]
    public function test_materials_stay_locked_until_the_enrollment_is_approved(?string $status): void
    {
        $course = $this->publishedCourseWithMaterials();
        $student = User::factory()->create();
        if ($status) {
            Enrollment::factory()->create([
                'student_id' => $student->id,
                'schedule_id' => $course->schedules()->first()->id,
                'status' => $status,
            ]);
        }
        Sanctum::actingAs($student);

        $this->getJson("/api/courses/{$course->id}/materials")->assertForbidden()
            ->assertJsonPath('message', 'Class materials unlock after your enrollment is approved.');
    }

    public function test_an_approved_student_can_open_links_and_download_files(): void
    {
        Storage::fake('local');
        Storage::disk('local')->put('materials/notes.pdf', '%PDF-1.4 slides');
        $course = $this->publishedCourseWithMaterials();
        $student = User::factory()->create();
        Enrollment::factory()->create([
            'student_id' => $student->id,
            'schedule_id' => $course->schedules()->first()->id,
            'status' => 'approved',
        ]);
        Sanctum::actingAs($student);

        $response = $this->getJson("/api/courses/{$course->id}/materials")->assertOk()
            ->assertJsonPath('data.0.materials.0.url', 'https://youtu.be/secret');
        $downloadUrl = $response->json('data.0.materials.1.download_url');

        $this->assertNotNull($downloadUrl);
        $download = $this->get($downloadUrl)->assertOk()->assertHeader('X-Content-Type-Options', 'nosniff');
        $this->assertSame('%PDF-1.4 slides', $download->streamedContent());
        $this->assertStringStartsWith('inline', $download->headers->get('Content-Disposition'));

        $material = LessonMaterial::where('type', 'file')->first();
        $this->get("/api/materials/{$material->id}/download")->assertForbidden();
        $this->get($downloadUrl.'0')->assertForbidden();
    }

    public function test_teachers_can_preview_materials_without_an_enrollment(): void
    {
        $course = $this->publishedCourseWithMaterials();
        Sanctum::actingAs(User::factory()->teacher()->create());

        $this->getJson("/api/courses/{$course->id}/materials")->assertOk()
            ->assertJsonPath('data.0.materials.0.url', 'https://youtu.be/secret');
    }

    public function test_admins_describe_what_students_will_learn(): void
    {
        $course = Course::factory()->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson("/api/admin/courses/{$course->id}", [
            'learning_outcomes' => ['Use spreadsheets', 'Write formulas'],
            'preview_video_url' => 'https://youtu.be/preview',
            'has_certificate' => true,
        ])->assertOk()
            ->assertJsonPath('data.learning_outcomes', ['Use spreadsheets', 'Write formulas'])
            ->assertJsonPath('data.has_certificate', true);

        $this->postJson("/api/admin/courses/{$course->id}", ['preview_video_url' => 'javascript:alert(1)'])
            ->assertUnprocessable()->assertJsonValidationErrors('preview_video_url');
        $this->postJson("/api/admin/courses/{$course->id}", ['learning_outcomes' => array_fill(0, 13, 'Too many')])
            ->assertUnprocessable()->assertJsonValidationErrors('learning_outcomes');
    }

    #[TestWith(['admin'])]
    #[TestWith(['teacher'])]
    public function test_teachers_can_create_edit_and_clear_course_inclusions(string $role): void
    {
        $category = Category::factory()->create();
        Sanctum::actingAs(User::factory()->create(['role' => $role]));

        $id = $this->postJson('/api/admin/courses', [
            'title' => 'Networking',
            'category' => $category->slug,
            'level' => 'Beginner',
            'fee' => 23,
            'duration_months' => 2,
            'included_items' => ['Textbook', 'Practice sessions'],
        ])->assertCreated()->assertJsonPath('data.included_items', ['Textbook', 'Practice sessions'])
            ->json('data.id');
        $course = Course::findOrFail($id);
        $this->assertSame(['Textbook', 'Practice sessions'], $course->included_items);

        $this->getJson('/api/admin/courses')->assertOk()
            ->assertJsonPath('data.0.included_items', ['Textbook', 'Practice sessions']);
        $this->postJson("/api/admin/courses/{$id}", ['included_items' => ['Workbook']])
            ->assertOk()->assertJsonPath('data.included_items', ['Workbook']);
        $this->assertSame(['Workbook'], $course->fresh()->included_items);

        $this->postJson("/api/admin/courses/{$id}", ['title' => 'Updated networking'])
            ->assertOk()->assertJsonPath('data.included_items', ['Workbook']);
        $this->postJson("/api/admin/courses/{$id}", ['included_items' => []])
            ->assertOk()->assertJsonPath('data.included_items', []);
        $this->assertSame([], $course->fresh()->included_items);
        $this->assertDatabaseHas('courses', ['id' => $id, 'duration_months' => 2]);
    }

    #[DataProvider('invalidIncludedItems')]
    public function test_invalid_inclusions_return_422_without_changing_the_course(mixed $value, string $field): void
    {
        $course = Course::factory()->create(['included_items' => ['Existing benefit']]);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson("/api/admin/courses/{$course->id}", ['included_items' => $value])
            ->assertUnprocessable()->assertJsonValidationErrors($field);

        $this->assertSame(['Existing benefit'], $course->fresh()->included_items);
    }

    public static function invalidIncludedItems(): array
    {
        return [
            'not a list' => ['Textbook', 'included_items'],
            'too many items' => [array_fill(0, 13, 'Benefit'), 'included_items'],
            'item too long' => [[str_repeat('a', 201)], 'included_items.0'],
            'empty item' => [[''], 'included_items.0'],
            'not text' => [[42], 'included_items.0'],
        ];
    }

    public function test_students_cannot_change_course_inclusions(): void
    {
        $course = Course::factory()->create(['included_items' => ['Existing benefit']]);
        Sanctum::actingAs(User::factory()->create());

        $this->postJson("/api/admin/courses/{$course->id}", ['included_items' => ['Changed']])->assertForbidden();

        $this->assertSame(['Existing benefit'], $course->fresh()->included_items);
    }

    public function test_guests_cannot_change_course_inclusions(): void
    {
        $course = Course::factory()->create(['included_items' => ['Existing benefit']]);

        $this->postJson("/api/admin/courses/{$course->id}", ['included_items' => []])->assertUnauthorized();

        $this->assertSame(['Existing benefit'], $course->fresh()->included_items);
    }

    public function test_admins_build_and_reorder_the_outline(): void
    {
        $course = Course::factory()->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $first = $this->postJson("/api/admin/courses/{$course->id}/lessons", ['title' => 'Week 1'])
            ->assertCreated()->assertJsonPath('data.position', 1)->json('data.id');
        $second = $this->postJson("/api/admin/courses/{$course->id}/lessons", ['title' => 'Week 2', 'summary' => 'CSS'])
            ->assertCreated()->assertJsonPath('data.position', 2)->json('data.id');

        $this->postJson("/api/admin/lessons/{$second}", ['title' => 'Week 2: CSS'])->assertOk()
            ->assertJsonPath('data.title', 'Week 2: CSS');
        $this->postJson("/api/admin/courses/{$course->id}/lessons/order", ['lesson_ids' => [$second, $first]])
            ->assertOk()->assertJsonPath('data.0.id', $second)->assertJsonPath('data.1.id', $first);
        $this->postJson("/api/admin/courses/{$course->id}/lessons/order", ['lesson_ids' => [$second]])
            ->assertUnprocessable();

        $other = CourseLesson::factory()->create();
        $this->postJson("/api/admin/courses/{$course->id}/lessons/order", ['lesson_ids' => [$second, $other->id]])
            ->assertUnprocessable();
    }

    public function test_admins_attach_files_and_links_and_cleanup_removes_files(): void
    {
        Storage::fake('local');
        $course = Course::factory()->create();
        $lesson = CourseLesson::factory()->for($course)->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $fileId = $this->post("/api/admin/lessons/{$lesson->id}/materials", [
            'type' => 'file',
            'title' => 'Worksheet',
            'file' => UploadedFile::fake()->create('worksheet.pdf', 200, 'application/pdf'),
        ], ['Accept' => 'application/json'])->assertCreated()
            ->assertJsonPath('data.extension', 'pdf')
            ->json('data.id');
        $path = LessonMaterial::findOrFail($fileId)->file_path;
        Storage::disk('local')->assertExists($path);

        $this->postJson("/api/admin/lessons/{$lesson->id}/materials", [
            'type' => 'link',
            'title' => 'Recording',
            'url' => 'https://drive.google.com/file/d/abc',
        ])->assertCreated()->assertJsonPath('data.url', 'https://drive.google.com/file/d/abc');

        $this->post("/api/admin/lessons/{$lesson->id}/materials", [
            'type' => 'file',
            'title' => 'Script',
            'file' => UploadedFile::fake()->create('run.php', 1, 'application/x-php'),
        ], ['Accept' => 'application/json'])->assertUnprocessable()->assertJsonValidationErrors('file');
        $this->postJson("/api/admin/lessons/{$lesson->id}/materials", [
            'type' => 'link',
            'title' => 'Mixed',
            'url' => 'ftp://example.com/file',
        ])->assertUnprocessable()->assertJsonValidationErrors('url');

        $this->deleteJson("/api/admin/materials/{$fileId}")->assertOk();
        Storage::disk('local')->assertMissing($path);

        $again = $this->post("/api/admin/lessons/{$lesson->id}/materials", [
            'type' => 'file',
            'title' => 'Notes',
            'file' => UploadedFile::fake()->create('notes.pdf', 10, 'application/pdf'),
        ], ['Accept' => 'application/json'])->assertCreated()->json('data.id');
        $againPath = LessonMaterial::findOrFail($again)->file_path;

        $this->deleteJson("/api/admin/courses/{$course->id}")->assertOk()->assertJsonPath('hidden', false);
        Storage::disk('local')->assertMissing($againPath);
        $this->assertDatabaseCount('lesson_materials', 0);
    }

    public function test_students_cannot_manage_course_content(): void
    {
        $lesson = CourseLesson::factory()->create();
        Sanctum::actingAs(User::factory()->create());

        $this->postJson("/api/admin/courses/{$lesson->course_id}/lessons", ['title' => 'Nope'])->assertForbidden();
        $this->postJson("/api/admin/lessons/{$lesson->id}/materials", ['type' => 'link', 'title' => 'x', 'url' => 'https://a.b'])
            ->assertForbidden();
    }
}
