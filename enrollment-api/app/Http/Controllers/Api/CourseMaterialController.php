<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Api\Concerns\ApiResponses;
use App\Http\Controllers\Controller;
use App\Http\Resources\CourseLessonResource;
use App\Models\Course;
use App\Models\LessonMaterial;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

class CourseMaterialController extends Controller
{
    use ApiResponses;

    /**
     * GET /api/courses/{id}/materials
     * The full outline with links and short-lived download URLs. Students need an
     * approved (fully paid) enrollment in the course; teacher can always preview.
     */
    public function index(Request $request, int $id): JsonResponse
    {
        $course = Course::find($id);

        if (! $course) {
            $this->fail('Course not found.', 404);
        }

        if (! $course->materialsUnlockedFor($request->user())) {
            $this->fail('Class materials unlock after your enrollment is approved.', 403);
        }

        $lessons = $course->lessons()->with('materials')->get();

        return response()->json([
            'success' => true,
            'data' => $lessons
                ->map(fn ($lesson) => CourseLessonResource::make($lesson)->unlocked()->resolve($request))
                ->values(),
        ]);
    }

    /**
     * GET /api/materials/{id}/download?signature=...
     * Reached only through the signed URL handed out by index(), so it also works
     * when opened in a browser tab without the app's bearer token.
     */
    public function download(int $id): StreamedResponse
    {
        $material = LessonMaterial::where('type', 'file')->findOrFail($id);

        abort_unless($material->file_path && Storage::disk('local')->exists($material->file_path), 404);

        // PDFs and images open in the browser; everything else downloads.
        $inline = in_array($material->mime_type, ['application/pdf', 'image/jpeg', 'image/png'], true);

        return Storage::disk('local')->response(
            $material->file_path,
            $material->original_name,
            [
                'Cache-Control' => 'private, no-store',
                'X-Content-Type-Options' => 'nosniff',
            ],
            $inline ? 'inline' : 'attachment',
        );
    }
}
