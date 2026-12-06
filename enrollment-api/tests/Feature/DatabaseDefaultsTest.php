<?php

namespace Tests\Feature;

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

    public function test_full_demo_seeding_is_idempotent_and_creates_all_accounts(): void
    {
        $this->seed();
        $this->seed();

        $login = $this->postJson('/api/auth/login', [
            'email' => 'teacher01@gmail.com',
            'password' => 'password',
        ])->assertOk()->assertJsonPath('user.name', 'Sok Dara')->assertJsonPath('user.role', 'teacher');

        $this->assertDatabaseCount('users', 17);
        $this->assertTrue(User::where('email', 'teacher01@gmail.com')->firstOrFail()->is_active);
        $this->assertDatabaseHas('users', ['email' => 'admin@gmail.com', 'role' => 'admin']);
        $this->assertDatabaseHas('users', ['email' => 'student01@gmail.com', 'role' => 'student']);
        $this->assertDatabaseHas('users', ['email' => 'teacher04@gmail.com', 'role' => 'teacher']);
        $this->assertDatabaseCount('categories', 4);
        $this->assertDatabaseCount('teachers', 4);
        $this->assertDatabaseCount('rooms', 4);
        $this->assertDatabaseCount('courses', 6);
        $this->assertDatabaseCount('schedules', 6);
        $this->assertDatabaseCount('announcements', 4);
        $this->withToken($login->json('token'))->getJson('/api/admin/teachers')
            ->assertOk()
            ->assertJsonCount(4, 'data')
            ->assertJsonFragment([
                'email' => 'teacher01@gmail.com',
                'name' => 'Sok Dara',
                'is_active' => true,
            ]);
    }
}
