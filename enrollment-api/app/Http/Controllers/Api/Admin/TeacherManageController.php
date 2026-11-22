<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Api\Concerns\ApiResponses;
use App\Http\Controllers\Controller;
use App\Models\Teacher;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class TeacherManageController extends Controller
{
    use ApiResponses;

    public function index(): JsonResponse
    {
        return response()->json(['success' => true, 'data' => Teacher::withCount('schedules')->orderBy('name')->get()]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate($this->rules());
        $teacher = Teacher::create($data);

        return response()->json(['success' => true, 'data' => $teacher->loadCount('schedules')], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $teacher = Teacher::findOrFail($id);
        $data = $request->validate($this->rules($teacher));
        DB::transaction(function () use ($id, $data) {
            $teacher = Teacher::lockForUpdate()->findOrFail($id);
            $teacher->update($data);
            $teacher->schedules()->update(['teacher_name' => $teacher->name]);
        }, 3);

        return response()->json(['success' => true, 'data' => $teacher->fresh()->loadCount('schedules')]);
    }

    public function destroy(int $id): JsonResponse
    {
        DB::transaction(function () use ($id) {
            $teacher = Teacher::lockForUpdate()->findOrFail($id);
            if ($teacher->schedules()->exists()) {
                $this->fail('This teacher has schedules. Set them inactive instead.', 409);
            }
            $teacher->delete();
        }, 3);

        return response()->json(['success' => true, 'message' => 'Teacher deleted.']);
    }

    private function rules(?Teacher $teacher = null): array
    {
        return [
            'name' => ['required', 'string', 'max:100'],
            'email' => ['nullable', 'email', 'max:150', Rule::unique('teachers')->ignore($teacher?->id)],
            'phone' => ['nullable', 'string', 'max:20'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}
