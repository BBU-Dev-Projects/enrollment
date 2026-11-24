<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Api\Concerns\ApiResponses;
use App\Http\Controllers\Controller;
use App\Models\Category;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class CategoryManageController extends Controller
{
    use ApiResponses;

    public function index(): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => Category::withCount('courses')->orderBy('name')->get(),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:100', Rule::unique('categories')],
        ]);
        $category = Category::create([
            ...$data,
            'slug' => (Str::slug($data['name']) ?: 'category').'-'.Str::lower(Str::random(8)),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Category created.',
            'data' => $category->loadCount('courses'),
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $category = Category::find($id);
        if (! $category) {
            $this->fail('Category not found.', 404);
        }
        $data = $request->validate([
            'name' => ['required', 'string', 'max:100', Rule::unique('categories')->ignore($category->id)],
        ]);
        $category->update($data);

        return response()->json([
            'success' => true,
            'message' => 'Category updated.',
            'data' => $category->loadCount('courses'),
        ]);
    }

    public function destroy(int $id): JsonResponse
    {
        $category = Category::find($id);
        if (! $category) {
            $this->fail('Category not found.', 404);
        }
        if ($category->courses()->exists()) {
            $this->fail('This category has courses. Reassign them before deleting it.', 409);
        }
        try {
            $category->delete();
        } catch (QueryException $error) {
            // A course may have been assigned after the check above.
            if ($category->courses()->exists()) {
                $this->fail('This category has courses. Reassign them before deleting it.', 409);
            }
            throw $error;
        }

        return response()->json(['success' => true, 'message' => 'Category deleted.']);
    }
}
