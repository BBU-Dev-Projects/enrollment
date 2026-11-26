<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Course;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Tests\TestCase;

class DatabaseDefaultsTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_a_fresh_database_has_no_default_categories(): void
    {
        $this->getJson('/api/categories')->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_cleanup_removes_unused_defaults_and_preserves_used_or_customized_categories(): void
    {
        Category::factory()->create(['name' => 'English', 'slug' => 'english']);
        $used = Category::factory()->create(['name' => 'Computer', 'slug' => 'computer']);
        $custom = Category::factory()->create(['name' => 'Mathematics']);
        $course = Course::factory()->create(['category' => $used->slug]);
        $migration = require database_path('migrations/2026_11_26_041108_remove_unused_default_categories.php');

        $migration->up();

        $this->assertDatabaseMissing('categories', ['slug' => 'english']);
        $this->assertModelExists($used);
        $this->assertModelExists($custom);
        $this->assertModelExists($course);

        $used->update(['name' => 'Computer Science']);
        $course->delete();

        $migration->up();

        $this->assertModelExists($used);
    }

    public function test_seeding_creates_a_teacher_login_without_duplicates(): void
    {
        $this->seed();
        $this->seed();

        $login = $this->postJson('/api/auth/login', [
            'email' => 'teacher@gmail.com',
            'password' => 'password',
        ])->assertOk()->assertJsonPath('user.name', 'Teacher')->assertJsonPath('user.role', 'teacher');

        $this->assertDatabaseCount('users', 3);
        $this->assertTrue(User::where('email', 'teacher@gmail.com')->firstOrFail()->is_active);
        $this->assertDatabaseCount('categories', 0);
        $this->assertDatabaseCount('teachers', 1);
        $this->withToken($login->json('token'))->getJson('/api/admin/teachers')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Teacher')
            ->assertJsonPath('data.0.email', 'teacher@gmail.com')
            ->assertJsonPath('data.0.is_active', true);
    }
}
