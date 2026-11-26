<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Api\Concerns\ApiResponses;
use App\Http\Controllers\Controller;
use App\Http\Resources\CourseResource;
use App\Models\Course;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class CourseManageController extends Controller
{
    use ApiResponses;

    /** GET /api/admin/courses  (all courses, including hidden ones) */
    public function index(Request $request): JsonResponse
    {
        $request->validate([
            'category' => ['nullable', 'exists:categories,slug'],
            'is_active' => ['nullable', 'boolean'],
        ]);

        $courses = Course::withCount(['schedules', 'lessons', 'materials'])
            ->when($request->query('category'), fn ($q, $v) => $q->where('category', $v))
            ->when($request->has('is_active'), fn ($q) => $q->where('is_active', $request->boolean('is_active')))
            ->orderBy('category')
            ->orderBy('title')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $courses->map(fn ($c) => (new CourseResource($c))->resolve())->values(),
        ]);
    }

    /**
     * POST /api/admin/courses   (JSON, or multipart when sending a thumbnail)
     */
    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'title' => ['required', 'string', 'max:150'],
            'description' => ['nullable', 'string', 'max:5000'],
            ...self::learningRules(),
            'category' => ['required', 'exists:categories,slug'],
            'level' => ['required', 'string', 'max:50'],
            'fee' => ['required', 'numeric', 'min:0', 'max:99999'],
            'duration_months' => ['required', 'integer', 'min:1', 'max:60'],
            'thumbnail_image' => ['nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
            'is_active' => ['nullable', 'boolean'],
        ]);

        unset($data['thumbnail_image']);
        $data['is_active'] ??= false;
        if ($data['is_active']) {
            $this->fail('Create the course as a draft, add a schedule, then publish it.', 422);
        }

        if ($request->hasFile('thumbnail_image')) {
            $data['thumbnail_image'] = $request->file('thumbnail_image')->store('thumbnails', 'public');
        }

        $course = Course::create($data)->refresh();

        return response()->json([
            'success' => true,
            'message' => 'Course created.',
            'data' => (new CourseResource($course))->resolve(),
        ], 201);
    }

    /**
     * POST|PUT|PATCH /api/admin/courses/{id}
     * Send only the fields you want to change. When uploading a thumbnail use POST
     * (PHP does not read files from a PUT form-data request).
     */
    public function update(Request $request, int $id): JsonResponse
    {
        $course = Course::find($id);

        if (! $course) {
            $this->fail('Course not found.', 404);
        }

        $data = $request->validate([
            'title' => ['sometimes', 'required', 'string', 'max:150'],
            'description' => ['sometimes', 'nullable', 'string', 'max:5000'],
            ...self::learningRules(),
            'category' => ['sometimes', 'required', 'exists:categories,slug'],
            'level' => ['sometimes', 'required', 'string', 'max:50'],
            'fee' => ['sometimes', 'required', 'numeric', 'min:0', 'max:99999'],
            'duration_months' => ['sometimes', 'required', 'integer', 'min:1', 'max:60'],
            'thumbnail_image' => ['sometimes', 'nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
            'is_active' => ['sometimes', 'required', 'boolean'],
        ]);

        unset($data['thumbnail_image']);
        if (! $course->is_active && ($data['is_active'] ?? false) && ! Course::whereKey($course->id)->readyForEnrollment()->exists()) {
            $this->fail('Add an open schedule with a teacher, room, and class dates before publishing.', 422);
        }

        if ($request->hasFile('thumbnail_image')) {
            if ($course->thumbnail_image) {
                Storage::disk('public')->delete($course->thumbnail_image);
            }
            $data['thumbnail_image'] = $request->file('thumbnail_image')->store('thumbnails', 'public');
        }

        $course->update($data);

        return response()->json([
            'success' => true,
            'message' => 'Course updated.',
            'data' => (new CourseResource($course->fresh()->loadCount(['schedules', 'lessons', 'materials'])))->resolve(),
        ]);
    }

    /** What students get: inclusions, outcomes, preview video, and certificate. */
    private static function learningRules(): array
    {
        return [
            'learning_outcomes' => ['sometimes', 'nullable', 'array', 'max:12'],
            'learning_outcomes.*' => ['required', 'string', 'max:200'],
            'included_items' => ['sometimes', 'nullable', 'array', 'max:12'],
            'included_items.*' => ['required', 'string', 'max:200'],
            'preview_video_url' => ['sometimes', 'nullable', 'url:http,https', 'max:2048'],
            'has_certificate' => ['sometimes', 'boolean'],
        ];
    }

    /**
     * DELETE /api/admin/courses/{id}
     * A course that already has enrollments is hidden (is_active = false) instead of
     * deleted, so student history and payments are never lost.
     */
    public function destroy(int $id): JsonResponse
    {
        $course = Course::find($id);

        if (! $course) {
            $this->fail('Course not found.', 404);
        }

        if ($course->enrollments()->exists()) {
            $course->update(['is_active' => false]);

            return response()->json([
                'success' => true,
                'message' => 'This course has enrollments, so it was hidden instead of deleted.',
                'hidden' => true,
            ]);
        }

        if ($course->thumbnail_image) {
            Storage::disk('public')->delete($course->thumbnail_image);
        }
        $materialFiles = $course->materials()->whereNotNull('file_path')->pluck('file_path')->all();

        $course->delete();   // schedules, lessons, and materials go with the foreign key cascade
        Storage::disk('local')->delete($materialFiles);

        return response()->json([
            'success' => true,
            'message' => 'Course deleted.',
            'hidden' => false,
        ]);
    }
}
