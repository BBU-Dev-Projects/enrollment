<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Api\Concerns\ApiResponses;
use App\Http\Controllers\Controller;
use App\Http\Resources\CourseLessonResource;
use App\Models\Course;
use App\Models\CourseLesson;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

class CourseLessonController extends Controller
{
    use ApiResponses;

    private const MAX_LESSONS = 100;

    /** GET /api/admin/courses/{id}/lessons  (with every material, unlocked) */
    public function index(Request $request, int $id): JsonResponse
    {
        $course = $this->course($id);

        return $this->lessons($request, $course);
    }

    /**
     * POST /api/admin/courses/{id}/lessons
     * Body: { "title": "...", "summary": "..." }   New lessons go to the end.
     */
    public function store(Request $request, int $id): JsonResponse
    {
        $course = $this->course($id);
        $data = $request->validate([
            'title' => ['required', 'string', 'max:150'],
            'summary' => ['nullable', 'string', 'max:2000'],
        ]);

        if ($course->lessons()->count() >= self::MAX_LESSONS) {
            $this->fail('A course can have up to '.self::MAX_LESSONS.' lessons.', 422);
        }

        $lesson = $course->lessons()->create($data + [
            'position' => (int) $course->lessons()->max('position') + 1,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Lesson added.',
            'data' => CourseLessonResource::make($lesson->load('materials'))->unlocked()->resolve($request),
        ], 201);
    }

    /** POST|PUT|PATCH /api/admin/lessons/{id}   Body: { "title", "summary" } */
    public function update(Request $request, int $id): JsonResponse
    {
        $lesson = CourseLesson::find($id);

        if (! $lesson) {
            $this->fail('Lesson not found.', 404);
        }

        $lesson->update($request->validate([
            'title' => ['sometimes', 'required', 'string', 'max:150'],
            'summary' => ['sometimes', 'nullable', 'string', 'max:2000'],
        ]));

        return response()->json([
            'success' => true,
            'message' => 'Lesson updated.',
            'data' => CourseLessonResource::make($lesson->load('materials'))->unlocked()->resolve($request),
        ]);
    }

    /** DELETE /api/admin/lessons/{id}   Removes its materials and their files too. */
    public function destroy(int $id): JsonResponse
    {
        $lesson = CourseLesson::with('materials')->find($id);

        if (! $lesson) {
            $this->fail('Lesson not found.', 404);
        }

        $files = $lesson->materials->pluck('file_path')->filter()->all();
        $lesson->delete();
        Storage::disk('local')->delete($files);

        return response()->json([
            'success' => true,
            'message' => 'Lesson deleted.',
        ]);
    }

    /**
     * POST /api/admin/courses/{id}/lessons/order
     * Body: { "lesson_ids": [3, 1, 2] }   Every lesson of the course, in the new order.
     */
    public function reorder(Request $request, int $id): JsonResponse
    {
        $course = $this->course($id);
        $data = $request->validate([
            'lesson_ids' => ['required', 'array', 'max:'.self::MAX_LESSONS],
            'lesson_ids.*' => ['required', 'integer', 'distinct'],
        ]);

        $ids = array_map('intval', $data['lesson_ids']);
        $current = $course->lessons()->pluck('id')->all();
        sort($current);
        $sorted = $ids;
        sort($sorted);
        if ($sorted !== $current) {
            $this->fail('Send every lesson of this course exactly once.', 422);
        }

        DB::transaction(function () use ($ids) {
            foreach ($ids as $index => $lessonId) {
                CourseLesson::whereKey($lessonId)->update(['position' => $index + 1]);
            }
        });

        return $this->lessons($request, $course);
    }

    private function course(int $id): Course
    {
        $course = Course::find($id);

        if (! $course) {
            $this->fail('Course not found.', 404);
        }

        return $course;
    }

    private function lessons(Request $request, Course $course): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => $course->lessons()->with('materials')->get()
                ->map(fn ($lesson) => CourseLessonResource::make($lesson)->unlocked()->resolve($request))
                ->values(),
        ]);
    }
}
