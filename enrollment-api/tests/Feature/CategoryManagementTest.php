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

class CategoryManagementTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_existing_categories_are_available_without_authentication(): void
    {
        Category::factory()->create(['name' => 'Computer', 'slug' => 'computer']);
        Category::factory()->create(['name' => 'English', 'slug' => 'english']);

        $this->getJson('/api/categories')->assertOk()
            ->assertJsonPath('data.0.name', 'Computer')
            ->assertJsonPath('data.1.name', 'English');
    }

    public function test_admin_can_create_a_category_and_use_it_for_a_course(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());

        $response = $this->postJson('/api/admin/categories', ['name' => 'Mathematics']);

        $response->assertCreated()->assertJsonPath('data.name', 'Mathematics');
        $this->assertDatabaseHas('categories', ['name' => 'Mathematics', 'slug' => $response->json('data.slug')]);
        $course = $this->postJson('/api/admin/courses', [
            'title' => 'Algebra', 'category' => $response->json('data.slug'),
            'level' => 'Beginner', 'fee' => 50, 'duration_months' => 2,
        ])->assertCreated()->assertJsonPath('data.category_name', 'Mathematics');
        $this->assertDatabaseHas('courses', ['id' => $course->json('data.id'), 'category' => $response->json('data.slug')]);
        Schedule::factory()->create(['course_id' => $course->json('data.id')]);
        $this->postJson('/api/admin/courses/'.$course->json('data.id'), ['is_active' => true])->assertOk();
        $this->getJson('/api/courses?category='.$response->json('data.slug'))
            ->assertOk()->assertJsonPath('data.0.title', 'Algebra');
        $this->getJson('/api/admin/courses?category='.$response->json('data.slug'))
            ->assertOk()->assertJsonPath('data.0.title', 'Algebra');
    }

    public function test_renaming_a_category_preserves_course_assignments(): void
    {
        $category = Category::factory()->create();
        $course = Course::factory()->create(['category' => $category->slug]);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->putJson("/api/admin/categories/{$category->id}", ['name' => 'Mathematics'])
            ->assertOk()->assertJsonPath('data.slug', $category->slug);

        $this->assertDatabaseHas('categories', ['id' => $category->id, 'name' => 'Mathematics']);
        $this->assertDatabaseHas('courses', ['id' => $course->id, 'category' => $category->slug]);
        $this->getJson("/api/courses/{$course->id}")->assertOk()->assertJsonPath('data.category_name', 'Mathematics');
    }

    public function test_updating_a_course_can_assign_a_new_category(): void
    {
        $category = Category::factory()->create();
        $course = Course::factory()->create();
        Sanctum::actingAs(User::factory()->teacher()->create());

        $this->postJson("/api/admin/courses/{$course->id}", ['category' => $category->slug])
            ->assertOk()->assertJsonPath('data.category_name', $category->name);

        $this->assertDatabaseHas('courses', ['id' => $course->id, 'category' => $category->slug]);
    }

    public function test_deleting_a_category_with_hidden_courses_returns_409(): void
    {
        $category = Category::factory()->create();
        $course = Course::factory()->create(['category' => $category->slug, 'is_active' => false]);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->deleteJson("/api/admin/categories/{$category->id}")->assertConflict()
            ->assertJsonPath('message', 'This category has courses. Reassign them before deleting it.');

        $this->assertModelExists($category);
        $this->assertModelExists($course);
    }

    public function test_admin_can_delete_an_unused_category(): void
    {
        $category = Category::factory()->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->deleteJson("/api/admin/categories/{$category->id}")->assertOk();

        $this->assertModelMissing($category);
    }

    #[TestWith([''])]
    #[TestWith(['Computer'])]
    public function test_empty_or_duplicate_category_names_return_422(string $name): void
    {
        Category::factory()->create(['name' => 'Computer']);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson('/api/admin/categories', ['name' => $name])
            ->assertUnprocessable()->assertJsonValidationErrors('name');

        $this->assertDatabaseCount('categories', 1);
    }

    public function test_renaming_to_an_existing_category_returns_422(): void
    {
        Category::factory()->create(['name' => 'Computer']);
        $category = Category::factory()->create(['name' => 'Mathematics']);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->putJson("/api/admin/categories/{$category->id}", ['name' => 'Computer'])
            ->assertUnprocessable()->assertJsonValidationErrors('name');

        $this->assertDatabaseHas('categories', ['id' => $category->id, 'name' => 'Mathematics']);
    }

    #[TestWith(['student'])]
    #[TestWith(['teacher'])]
    public function test_non_admin_category_mutations_return_403(string $role): void
    {
        $category = Category::factory()->create();
        Sanctum::actingAs(User::factory()->create(['role' => $role]));

        $this->postJson('/api/admin/categories', ['name' => 'Mathematics'])->assertForbidden();
        $this->putJson("/api/admin/categories/{$category->id}", ['name' => 'Changed'])->assertForbidden();
        $this->deleteJson("/api/admin/categories/{$category->id}")->assertForbidden();

        $this->assertModelExists($category);
        $this->assertDatabaseHas('categories', ['id' => $category->id, 'name' => $category->name]);
        $this->assertDatabaseMissing('categories', ['name' => 'Mathematics']);
    }

    public function test_unauthenticated_category_mutations_return_401(): void
    {
        $category = Category::factory()->create();

        $this->postJson('/api/admin/categories', ['name' => 'Mathematics'])->assertUnauthorized();
        $this->putJson("/api/admin/categories/{$category->id}", ['name' => 'Changed'])->assertUnauthorized();
        $this->deleteJson("/api/admin/categories/{$category->id}")->assertUnauthorized();

        $this->assertModelExists($category);
        $this->assertDatabaseMissing('categories', ['name' => 'Mathematics']);
    }

    public function test_course_creation_rejects_unknown_categories(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson('/api/admin/courses', [
            'title' => 'Algebra', 'category' => 'missing',
            'level' => 'Beginner', 'fee' => 50, 'duration_months' => 2,
        ])->assertUnprocessable()->assertJsonValidationErrors('category');

        $this->assertDatabaseCount('courses', 0);
    }

    public function test_missing_categories_return_404(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->putJson('/api/admin/categories/999', ['name' => 'Mathematics'])->assertNotFound();
        $this->deleteJson('/api/admin/categories/999')->assertNotFound();

    }
}
