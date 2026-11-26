<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Course;
use App\Models\Enrollment;
use App\Models\Schedule;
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

    public function test_migration_converts_staff_without_changing_credentials_sessions_or_payment_history(): void
    {
        $this->freezeTime();
        $migration = require database_path('migrations/2026_11_26_154338_replace_staff_role_with_teacher_on_users_table.php');
        $migration->down();
        $reviewer = User::factory()->create(['role' => 'staff']);
        $password = $reviewer->password;
        $token = $reviewer->createToken('existing-session')->plainTextToken;
        $category = Category::factory()->create(['name' => 'Computer', 'slug' => 'computer']);
        $course = Course::factory()->create(['category' => $category->slug]);
        $schedule = Schedule::factory()->for($course)->create();
        $enrollment = Enrollment::factory()->for($schedule)->create();
        $payment = $enrollment->payments()->create([
            'amount' => 20, 'payment_method' => 'cash', 'status' => 'verified', 'verified_by' => $reviewer->id,
        ]);

        $migration->up();

        $this->assertDatabaseHas('users', ['id' => $reviewer->id, 'email' => $reviewer->email, 'password' => $password, 'role' => 'teacher']);
        $this->assertDatabaseHas('payments', ['id' => $payment->id, 'verified_by' => $reviewer->id]);
        $this->assertSame(1, $reviewer->tokens()->count());
        $this->withToken($token)->getJson('/api/me')->assertOk()->assertJsonPath('data.role', 'teacher');
        $this->withToken($token)->getJson('/api/admin/ping')->assertOk();
    }

    public function test_role_migration_can_be_rolled_back_and_applied_again(): void
    {
        $teacher = User::factory()->teacher()->create();
        $admin = User::factory()->admin()->create();
        $student = User::factory()->create();
        $migration = require database_path('migrations/2026_11_26_154338_replace_staff_role_with_teacher_on_users_table.php');

        $migration->down();

        $this->assertDatabaseHas('users', ['id' => $teacher->id, 'role' => 'staff']);
        $this->assertDatabaseHas('users', ['id' => $admin->id, 'role' => 'admin']);
        $this->assertDatabaseHas('users', ['id' => $student->id, 'role' => 'student']);

        $migration->up();

        $this->assertDatabaseHas('users', ['id' => $teacher->id, 'role' => 'teacher']);
    }

    public function test_database_rejects_the_removed_staff_role(): void
    {
        $this->expectException(QueryException::class);

        User::factory()->create(['role' => 'staff']);
    }
}
