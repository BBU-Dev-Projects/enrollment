<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Api\Concerns\ApiResponses;
use App\Http\Controllers\Controller;
use App\Models\Teacher;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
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
        $path = $request->hasFile('image') ? $request->file('image')->store('teachers', 'public') : null;
        try {
            $teacher = Teacher::create(Arr::except($data, ['image', 'remove_image']) + ['profile_image' => $path]);
        } catch (\Throwable $error) {
            if ($path) {
                Storage::disk('public')->delete($path);
            }
            throw $error;
        }

        return response()->json(['success' => true, 'data' => $teacher->loadCount('schedules')], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $teacher = Teacher::findOrFail($id);
        $data = $request->validate($this->rules($teacher));
        $path = $request->hasFile('image') ? $request->file('image')->store('teachers', 'public') : null;
        $oldPath = null;
        try {
            DB::transaction(function () use ($id, $data, $request, $path, &$oldPath) {
                $teacher = Teacher::lockForUpdate()->findOrFail($id);
                $oldPath = $teacher->profile_image;
                $values = Arr::except($data, ['image', 'remove_image']);
                if ($path || $request->boolean('remove_image')) {
                    $values['profile_image'] = $path;
                }
                $teacher->update($values);
                $teacher->schedules()->update(['teacher_name' => $teacher->name]);
            }, 3);
        } catch (\Throwable $error) {
            if ($path) {
                Storage::disk('public')->delete($path);
            }
            throw $error;
        }
        if ($oldPath && ($path || $request->boolean('remove_image'))) {
            Storage::disk('public')->delete($oldPath);
        }

        return response()->json(['success' => true, 'data' => $teacher->fresh()->loadCount('schedules')]);
    }

    public function destroy(int $id): JsonResponse
    {
        $path = DB::transaction(function () use ($id) {
            $teacher = Teacher::lockForUpdate()->findOrFail($id);
            if ($teacher->schedules()->exists()) {
                $this->fail('This teacher has schedules. Set them inactive instead.', 409);
            }
            $path = $teacher->profile_image;
            $teacher->delete();

            return $path;
        }, 3);
        if ($path) {
            Storage::disk('public')->delete($path);
        }

        return response()->json(['success' => true, 'message' => 'Teacher deleted.']);
    }

    private function rules(?Teacher $teacher = null): array
    {
        return [
            'name' => ['required', 'string', 'max:100'],
            'email' => ['nullable', 'email', 'max:150', Rule::unique('teachers')->ignore($teacher?->id)],
            'phone' => ['nullable', 'string', 'max:20'],
            'gender' => ['nullable', 'in:male,female'],
            'is_active' => ['sometimes', 'boolean'],
            'image' => ['sometimes', 'nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
            'remove_image' => ['sometimes', 'boolean'],
        ];
    }
}
