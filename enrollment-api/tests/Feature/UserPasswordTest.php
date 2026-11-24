<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class UserPasswordTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_user_creation_requires_matching_password_confirmation(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());
        $fields = ['name' => 'Student', 'email' => 'new@gmail.com', 'role' => 'student', 'password' => 'password'];
        $this->postJson('/api/admin/users', $fields)->assertUnprocessable()->assertJsonValidationErrors('password');
        $this->postJson('/api/admin/users', $fields + ['password_confirmation' => 'different'])
            ->assertUnprocessable()->assertJsonValidationErrors('password');
        $this->assertDatabaseMissing('users', ['email' => 'new@gmail.com']);
        $this->postJson('/api/admin/users', $fields + ['password_confirmation' => 'password'])->assertCreated();
    }

    public function test_admin_must_supply_the_target_users_old_password_and_confirmation(): void
    {
        $student = User::factory()->create(['password' => 'student-old']);
        $student->createToken('existing-session');
        Sanctum::actingAs(User::factory()->admin()->create());
        $path = "/api/admin/users/{$student->id}";
        $this->postJson($path, ['password' => 'new-password'])->assertUnprocessable()->assertJsonValidationErrors('password');
        $this->assertTrue(Hash::check('student-old', $student->fresh()->password));
        $this->assertSame(1, $student->tokens()->count());
        $fields = ['password' => 'new-password', 'password_confirmation' => 'new-password'];
        $this->postJson($path, $fields)->assertUnprocessable()->assertJsonValidationErrors('current_password');
        $this->postJson($path, $fields + ['current_password' => 'password'])->assertUnprocessable()
            ->assertJsonValidationErrors('current_password');
        $this->assertTrue(Hash::check('student-old', $student->fresh()->password));
        $this->assertSame(1, $student->tokens()->count());
        $this->postJson($path, $fields + ['current_password' => 'student-old'])->assertOk();
        $this->assertTrue(Hash::check('new-password', $student->fresh()->password));
        $this->assertSame(0, $student->tokens()->count());
    }

    public function test_changing_your_own_password_requires_the_correct_current_password(): void
    {
        $admin = User::factory()->admin()->create();
        Sanctum::actingAs($admin);
        $path = "/api/admin/users/{$admin->id}";
        $fields = ['password' => 'new-password', 'password_confirmation' => 'new-password'];
        $this->postJson($path, $fields)->assertUnprocessable()->assertJsonValidationErrors('current_password');
        $this->postJson($path, $fields + ['current_password' => 'wrong-password'])->assertUnprocessable()
            ->assertJsonValidationErrors('current_password');
        $this->assertTrue(Hash::check('password', $admin->fresh()->password));
        $this->postJson($path, $fields + ['current_password' => 'password'])->assertOk();
        $this->assertTrue(Hash::check('new-password', $admin->fresh()->password));
    }

    public function test_name_edits_do_not_require_or_change_passwords(): void
    {
        $admin = User::factory()->admin()->create();
        Sanctum::actingAs($admin);
        $this->postJson("/api/admin/users/{$admin->id}", ['name' => 'Updated', 'password' => ''])
            ->assertOk()->assertJsonPath('data.name', 'Updated');
        $this->assertTrue(Hash::check('password', $admin->fresh()->password));
    }
}
