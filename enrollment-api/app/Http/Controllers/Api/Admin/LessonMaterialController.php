<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Api\Concerns\ApiResponses;
use App\Http\Controllers\Controller;
use App\Http\Resources\LessonMaterialResource;
use App\Models\CourseLesson;
use App\Models\LessonMaterial;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class LessonMaterialController extends Controller
{
    use ApiResponses;

    /** Documents, slides, spreadsheets, archives, images, and short videos. */
    private const FILE_TYPES = 'pdf,doc,docx,ppt,pptx,xls,xlsx,txt,zip,jpg,jpeg,png,mp4';

    private const MAX_MATERIALS = 30;

    /**
     * POST /api/admin/lessons/{id}/materials
     * File:  multipart { type: "file", title, file }   (up to 50 MB, stored privately)
     * Link:  JSON { type: "link", title, url }          (e.g. a YouTube or Google Drive video)
     */
    public function store(Request $request, int $id): JsonResponse
    {
        $lesson = CourseLesson::find($id);

        if (! $lesson) {
            $this->fail('Lesson not found.', 404);
        }

        $data = $request->validate([
            'type' => ['required', 'in:file,link'],
            'title' => ['required', 'string', 'max:150'],
            'file' => [
                'required_if:type,file',
                'prohibited_unless:type,file',
                'file',
                'mimes:'.self::FILE_TYPES,
                'extensions:'.self::FILE_TYPES,
                'max:51200',
            ],
            'url' => [
                'required_if:type,link',
                'prohibited_unless:type,link',
                'nullable',
                'url:http,https',
                'max:2048',
            ],
        ]);

        if ($lesson->materials()->count() >= self::MAX_MATERIALS) {
            $this->fail('A lesson can have up to '.self::MAX_MATERIALS.' materials.', 422);
        }

        $attributes = ['type' => $data['type'], 'title' => $data['title']];
        if ($data['type'] === 'file') {
            $file = $request->file('file');
            $attributes += [
                'file_path' => $file->store('materials', 'local'),
                'original_name' => Str::limit(basename($file->getClientOriginalName()), 200, ''),
                'mime_type' => $file->getMimeType(),
                'size' => $file->getSize(),
            ];
        } else {
            $attributes['url'] = $data['url'];
        }

        $material = $lesson->materials()->create($attributes);

        return response()->json([
            'success' => true,
            'message' => 'Material added.',
            'data' => LessonMaterialResource::make($material)->unlocked()->resolve($request),
        ], 201);
    }

    /** DELETE /api/admin/materials/{id} */
    public function destroy(int $id): JsonResponse
    {
        $material = LessonMaterial::find($id);

        if (! $material) {
            $this->fail('Material not found.', 404);
        }

        $material->delete();
        if ($material->file_path) {
            Storage::disk('local')->delete($material->file_path);
        }

        return response()->json([
            'success' => true,
            'message' => 'Material deleted.',
        ]);
    }
}
