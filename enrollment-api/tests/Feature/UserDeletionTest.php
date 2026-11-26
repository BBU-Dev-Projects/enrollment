<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\TestWith;
use Tests\TestCase;

class UserDeletionTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_admin_role_cannot_be_removed_to_bypass_deletion_protection(): void
    {
        $admin = User::factory()->admin()->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson("/api/admin/users/{$admin->id}", ['role' => 'student'])
            ->assertConflict()->assertJsonPath('message', 'The Admin role cannot be removed from this account.');

        $this->assertDatabaseHas('users', ['id' => $admin->id, 'role' => 'admin']);
    }

    public function test_deleting_another_admin_returns_409_and_preserves_the_account(): void
    {
        $admin = User::factory()->admin()->create();
        $token = $admin->createToken('existing-session')->accessToken;
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->deleteJson("/api/admin/users/{$admin->id}")
            ->assertConflict()
            ->assertJsonPath('message', 'Admin accounts cannot be deleted.');

        $this->assertModelExists($admin);
        $this->assertModelExists($token);
    }

    public function test_deleting_your_own_admin_account_returns_409(): void
    {
        $admin = User::factory()->admin()->create();
        Sanctum::actingAs($admin);

        $this->deleteJson("/api/admin/users/{$admin->id}")
            ->assertConflict()
            ->assertJsonPath('message', 'You cannot delete your own account.');

        $this->assertModelExists($admin);
    }

    #[TestWith(['student'])]
    #[TestWith(['teacher'])]
    public function test_admin_can_delete_non_admin_accounts_without_enrollments(string $role): void
    {
        $user = User::factory()->create(['role' => $role]);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->deleteJson("/api/admin/users/{$user->id}")
            ->assertOk()
            ->assertJsonPath('message', 'User deleted.');

        $this->assertModelMissing($user);
    }
}
