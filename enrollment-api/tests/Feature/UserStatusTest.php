<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\TestWith;
use Tests\TestCase;

class UserStatusTest extends TestCase
{
    use LazilyRefreshDatabase;

    #[TestWith([true])]
    #[TestWith([false])]
    public function test_admin_can_create_a_user_with_the_selected_status(bool $active): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson('/api/admin/users', [
            'name' => 'New student',
            'email' => 'new@example.com',
            'role' => 'student',
            'password' => 'password',
            'password_confirmation' => 'password',
            'is_active' => $active,
        ])->assertCreated()->assertJsonPath('data.is_active', $active);

        $this->assertDatabaseHas('users', ['email' => 'new@example.com', 'is_active' => $active]);
    }

    public function test_public_registration_defaults_to_active_and_cannot_set_account_status(): void
    {
        $this->postJson('/api/auth/register', [
            'name' => 'Student',
            'email' => 'student@example.com',
            'password' => 'password',
            'is_active' => false,
        ])->assertCreated()->assertJsonPath('user.is_active', true);

        $this->assertDatabaseHas('users', ['email' => 'student@example.com', 'is_active' => true]);
    }

    public function test_deactivation_preserves_the_account_and_revokes_all_sessions(): void
    {
        $user = User::factory()->create();
        $user->createToken('phone');
        $user->createToken('tablet');
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson("/api/admin/users/{$user->id}", ['is_active' => false])
            ->assertOk()->assertJsonPath('data.is_active', false);

        $this->assertDatabaseHas('users', ['id' => $user->id, 'is_active' => false]);
        $this->assertSame(0, $user->tokens()->count());
        $this->getJson('/api/admin/users?role=student')
            ->assertOk()->assertJsonPath('data.0.is_active', false);
    }

    public function test_reactivation_allows_the_user_to_sign_in_again(): void
    {
        $user = User::factory()->create(['is_active' => false]);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson("/api/admin/users/{$user->id}", ['is_active' => true])
            ->assertOk()->assertJsonPath('data.is_active', true);
        $this->postJson('/api/auth/login', ['email' => $user->email, 'password' => 'password'])
            ->assertOk()->assertJsonPath('user.is_active', true);

        $this->assertDatabaseHas('users', ['id' => $user->id, 'is_active' => true]);
        $this->assertSame(1, $user->tokens()->count());
    }

    public function test_inactive_users_cannot_sign_in_or_receive_a_token(): void
    {
        $user = User::factory()->create(['is_active' => false]);

        $this->postJson('/api/auth/login', ['email' => $user->email, 'password' => 'password'])
            ->assertForbidden()
            ->assertJsonPath('message', 'Your account is inactive. Please contact an administrator.')
            ->assertJsonMissingPath('token');

        $this->assertSame(0, $user->tokens()->count());
    }

    public function test_inactive_users_cannot_use_an_unrevoked_token(): void
    {
        $user = User::factory()->create(['is_active' => false]);
        $token = $user->createToken('old-session')->plainTextToken;

        $this->withToken($token)->getJson('/api/me')->assertUnauthorized();
    }

    public function test_admin_cannot_deactivate_their_own_account(): void
    {
        $admin = User::factory()->admin()->create();
        $token = $admin->createToken('current-session')->accessToken;
        Sanctum::actingAs($admin);

        $this->postJson("/api/admin/users/{$admin->id}", ['is_active' => false])
            ->assertConflict()->assertJsonPath('message', 'You cannot deactivate your own account.');

        $this->assertDatabaseHas('users', ['id' => $admin->id, 'is_active' => true]);
        $this->assertModelExists($token);
    }

    public function test_invalid_status_is_rejected_without_changing_the_user(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson("/api/admin/users/{$user->id}", ['is_active' => 'inactive'])
            ->assertUnprocessable()->assertJsonValidationErrors('is_active');

        $this->assertDatabaseHas('users', ['id' => $user->id, 'is_active' => true]);
    }

    #[TestWith(['student'])]
    #[TestWith(['teacher'])]
    public function test_non_admins_cannot_change_another_users_status(string $role): void
    {
        $target = User::factory()->create();
        Sanctum::actingAs(User::factory()->create(['role' => $role]));

        $this->postJson("/api/admin/users/{$target->id}", ['is_active' => false])->assertForbidden();

        $this->assertDatabaseHas('users', ['id' => $target->id, 'is_active' => true]);
    }

    public function test_guests_cannot_change_user_status(): void
    {
        $user = User::factory()->create();

        $this->postJson("/api/admin/users/{$user->id}", ['is_active' => false])->assertUnauthorized();

        $this->assertDatabaseHas('users', ['id' => $user->id, 'is_active' => true]);
    }

    public function test_profile_edits_cannot_change_account_status(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $this->postJson('/api/me', ['name' => 'Updated', 'is_active' => false])
            ->assertOk()->assertJsonPath('data.is_active', true);

        $this->assertDatabaseHas('users', ['id' => $user->id, 'name' => 'Updated', 'is_active' => true]);
    }
}
