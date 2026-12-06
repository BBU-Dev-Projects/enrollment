<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\DatabaseMigrations;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\TestWith;
use Tests\TestCase;

class UserRolesTest extends TestCase
{
    /** Schema rebuilds must run outside a wrapping test transaction. */
    use DatabaseMigrations;

    #[TestWith(['admin'])]
    #[TestWith(['student'])]
    #[TestWith(['teacher'])]
    public function test_admin_can_create_and_filter_each_supported_role(string $role): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson('/api/admin/users', [
            'name' => 'New account',
            'email' => 'new@example.test',
            'password' => 'password',
            'password_confirmation' => 'password',
            'role' => $role,
        ])->assertCreated()->assertJsonPath('data.role', $role);

        $this->assertDatabaseHas('users', ['email' => 'new@example.test', 'role' => $role]);
        $users = $this->getJson('/api/admin/users?role='.$role)->assertOk()->json('data');
        foreach ($users as $user) {
            $this->assertSame($role, $user['role']);
        }
    }

    public function test_staff_is_rejected_when_creating_updating_or_filtering_users(): void
    {
        $student = User::factory()->create();
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson('/api/admin/users', [
            'name' => 'Unsupported account',
            'email' => 'unsupported@example.test',
            'password' => 'password',
            'password_confirmation' => 'password',
            'role' => 'staff',
        ])->assertUnprocessable()->assertJsonValidationErrors('role');
        $this->postJson('/api/admin/users/'.$student->id, ['role' => 'staff'])
            ->assertUnprocessable()->assertJsonValidationErrors('role');
        $this->getJson('/api/admin/users?role=staff')
            ->assertUnprocessable()->assertJsonValidationErrors('role');

        $this->assertDatabaseMissing('users', ['email' => 'unsupported@example.test']);
        $this->assertDatabaseHas('users', ['id' => $student->id, 'role' => 'student']);
    }

    public function test_teachers_can_manage_classes_but_cannot_manage_user_accounts(): void
    {
        Sanctum::actingAs(User::factory()->teacher()->create());

        $this->getJson('/api/admin/ping')->assertOk();
        $this->getJson('/api/admin/courses')->assertOk();
        $this->getJson('/api/admin/payments')->assertOk();
        $this->getJson('/api/admin/users')->assertForbidden();
        $this->postJson('/api/admin/users', [])->assertForbidden();
    }

    public function test_public_registration_cannot_choose_a_teacher_role(): void
    {
        $this->postJson('/api/auth/register', [
            'name' => 'New student',
            'email' => 'student@example.test',
            'password' => 'password',
            'role' => 'teacher',
        ])->assertCreated()->assertJsonPath('user.role', 'student');

        $this->assertDatabaseHas('users', ['email' => 'student@example.test', 'role' => 'student']);
    }

    public function test_database_rejects_the_removed_staff_role(): void
    {
        $this->expectException(QueryException::class);

        User::factory()->create(['role' => 'staff']);
    }
}
