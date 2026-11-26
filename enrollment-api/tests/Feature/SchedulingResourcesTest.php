<?php

namespace Tests\Feature;

use App\Models\Course;
use App\Models\Enrollment;
use App\Models\Room;
use App\Models\Schedule;
use App\Models\Teacher;
use App\Models\User;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class SchedulingResourcesTest extends TestCase
{
    use LazilyRefreshDatabase;

    public static function resources(): array
    {
        return [['teachers'], ['rooms']];
    }

    #[DataProvider('resources')]
    public function test_resources_require_authentication_and_staff_access(string $resource): void
    {
        $this->getJson("/api/admin/{$resource}")->assertUnauthorized();
        Sanctum::actingAs(User::factory()->create());
        $this->getJson("/api/admin/{$resource}")->assertForbidden();
        $this->postJson("/api/admin/{$resource}", [])->assertForbidden();
    }

    public function test_teachers_can_manage_a_teacher_and_renames_are_reflected_in_schedules(): void
    {
        Sanctum::actingAs(User::factory()->teacher()->create());
        $id = $this->postJson('/api/admin/teachers', ['name' => 'Teacher', 'email' => 'teacher@example.com'])
            ->assertCreated()->assertJsonPath('data.is_active', true)->assertJsonPath('data.schedules_count', 0)->json('data.id');
        $this->assertDatabaseHas('teachers', ['id' => $id, 'name' => 'Teacher']);
        $teacher = Teacher::findOrFail($id);
        $schedule = Schedule::factory()->for($teacher)->create();
        $this->putJson("/api/admin/teachers/{$id}", ['name' => 'Updated teacher', 'email' => 'teacher@example.com'])
            ->assertOk()->assertJsonPath('data.name', 'Updated teacher');
        $this->assertDatabaseHas('schedules', ['id' => $schedule->id, 'teacher_name' => 'Updated teacher']);
        $this->getJson('/api/admin/teachers')->assertOk()->assertJsonPath('data.0.schedules_count', 1);
        $this->deleteJson("/api/admin/teachers/{$id}")->assertConflict();
        $this->assertDatabaseHas('teachers', ['id' => $id]);
    }

    public function test_room_management_preserves_assigned_capacity_and_names(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());
        $id = $this->postJson('/api/admin/rooms', ['name' => 'A101', 'capacity' => 30])->assertCreated()->json('data.id');
        $schedule = Schedule::factory()->for(Room::findOrFail($id))->create();
        $this->putJson("/api/admin/rooms/{$id}", ['name' => 'A102', 'capacity' => 20])
            ->assertUnprocessable()->assertJsonPath('message', 'Room capacity cannot be lower than an assigned schedule capacity.');
        $this->assertDatabaseHas('rooms', ['id' => $id, 'name' => 'A101', 'capacity' => 30]);
        $this->putJson("/api/admin/rooms/{$id}", ['name' => 'A102', 'capacity' => 35])->assertOk();
        $this->assertDatabaseHas('schedules', ['id' => $schedule->id, 'room_number' => 'A102']);
        $this->deleteJson("/api/admin/rooms/{$id}")->assertConflict();
    }

    public function test_unassigned_resources_can_be_deleted_and_invalid_values_are_rejected(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());
        $teacher = Teacher::factory()->create();
        $room = Room::factory()->create();
        $this->postJson('/api/admin/teachers', ['name' => 'Other', 'email' => $teacher->email])
            ->assertUnprocessable()->assertJsonValidationErrors('email');
        $this->postJson('/api/admin/rooms', ['name' => $room->name, 'capacity' => 0])
            ->assertUnprocessable()->assertJsonValidationErrors(['name', 'capacity']);
        $this->deleteJson("/api/admin/teachers/{$teacher->id}")->assertOk();
        $this->deleteJson("/api/admin/rooms/{$room->id}")->assertOk();
        $this->assertDatabaseMissing('teachers', ['id' => $teacher->id]);
        $this->assertDatabaseMissing('rooms', ['id' => $room->id]);
    }

    public function test_a_schedule_saves_managed_resource_ids_and_labels(): void
    {
        Sanctum::actingAs(User::factory()->teacher()->create());
        $payload = $this->scheduleData();
        $id = $this->postJson('/api/admin/schedules', $payload)->assertCreated()
            ->assertJsonPath('data.teacher_id', $payload['teacher_id'])
            ->assertJsonPath('data.room_id', $payload['room_id'])->json('data.id');
        $this->assertDatabaseHas('schedules', ['id' => $id, 'teacher_id' => $payload['teacher_id'], 'room_id' => $payload['room_id']]);
        $this->patchJson("/api/admin/schedules/{$id}", ['max_capacity' => 20])->assertOk();
        $this->assertDatabaseHas('schedules', ['id' => $id, 'max_capacity' => 20]);
    }

    public function test_inactive_resources_and_excessive_room_capacity_are_rejected(): void
    {
        Sanctum::actingAs(User::factory()->teacher()->create());
        $payload = $this->scheduleData();
        $teacher = Teacher::findOrFail($payload['teacher_id']);
        $teacher->update(['is_active' => false]);
        $this->postJson('/api/admin/schedules', $payload)->assertUnprocessable()
            ->assertJsonPath('message', 'Choose an active teacher and room.');
        $teacher->update(['is_active' => true]);
        $this->postJson('/api/admin/schedules', array_replace($payload, ['max_capacity' => 41]))
            ->assertUnprocessable()->assertJsonPath('message', 'This room supports at most 40 students.');
        Room::findOrFail($payload['room_id'])->update(['is_active' => false]);
        $this->postJson('/api/admin/schedules', $payload)->assertUnprocessable();
        $this->assertDatabaseCount('schedules', 0);
    }

    public function test_overlapping_teacher_and_room_bookings_are_rejected_but_adjacent_times_are_allowed(): void
    {
        Sanctum::actingAs(User::factory()->teacher()->create());
        $payload = $this->scheduleData();
        $this->postJson('/api/admin/schedules', $payload)->assertCreated();
        $this->postJson('/api/admin/schedules', array_replace($payload, ['room_id' => Room::factory()->create()->id]))
            ->assertConflict()->assertJsonPath('message', 'This teacher already has a class at that time.');
        $this->postJson('/api/admin/schedules', array_replace($payload, ['teacher_id' => Teacher::factory()->create()->id]))
            ->assertConflict()->assertJsonPath('message', 'This room is already booked at that time.');
        $this->postJson('/api/admin/schedules', array_replace($payload, ['start_time' => '09:00', 'end_time' => '10:30']))->assertCreated();
        $this->postJson('/api/admin/schedules', array_replace($payload, ['days' => ['Tue']]))->assertCreated();
        $this->assertDatabaseCount('schedules', 3);
    }

    public function test_partial_updates_check_resource_conflicts_and_invalid_times(): void
    {
        Sanctum::actingAs(User::factory()->teacher()->create());
        $first = Schedule::factory()->create();
        $second = Schedule::factory()->for($first->teacher)->create(['days' => ['Tue']]);
        $this->patchJson("/api/admin/schedules/{$second->id}", ['days' => ['Mon']])->assertConflict();
        $this->patchJson("/api/admin/schedules/{$first->id}", ['end_time' => '06:00'])->assertUnprocessable();
        $this->patchJson("/api/admin/schedules/{$first->id}", ['start_time' => '09:00'])->assertUnprocessable();
        $this->assertDatabaseHas('schedules', ['id' => $second->id, 'days' => json_encode(['Tue'])]);
        $this->postJson('/api/admin/schedules', [])->assertUnprocessable()->assertJsonValidationErrors(['teacher_id', 'room_id', 'course_id']);
    }

    public function test_existing_enrollments_preserve_capacity_and_course_assignment(): void
    {
        Sanctum::actingAs(User::factory()->teacher()->create());
        $schedule = Schedule::factory()->create();
        Enrollment::factory()->for($schedule)->create();
        $this->patchJson("/api/admin/schedules/{$schedule->id}", ['course_id' => Course::factory()->create()->id])
            ->assertConflict()->assertJsonPath('message', 'A schedule with enrollment history cannot be moved to another course.');
        $teacher = $schedule->teacher;
        $teacher->update(['is_active' => false]);
        $this->patchJson("/api/admin/schedules/{$schedule->id}", ['max_capacity' => 20])->assertOk();
        $this->deleteJson("/api/admin/schedules/{$schedule->id}")->assertConflict();
        $this->assertDatabaseHas('schedules', ['id' => $schedule->id, 'course_id' => $schedule->course_id]);
    }

    public function test_resource_migration_carries_existing_schedule_assignments_forward(): void
    {
        config(['database.connections.migration_test' => ['driver' => 'sqlite', 'database' => ':memory:', 'foreign_key_constraints' => true]]);
        $originalConnection = DB::getDefaultConnection();
        DB::setDefaultConnection('migration_test');
        try {
            Schema::create('schedules', function (Blueprint $table) {
                $table->id();
                $table->string('teacher_name');
                $table->string('room_number');
                $table->integer('max_capacity');
            });
            DB::table('schedules')->insert([
                ['teacher_name' => 'Existing teacher', 'room_number' => 'A101', 'max_capacity' => 20],
                ['teacher_name' => 'Existing teacher', 'room_number' => 'A101', 'max_capacity' => 35],
            ]);
            (require database_path('migrations/2026_11_22_111119_create_teachers_and_rooms_tables.php'))->up();
            $link = require database_path('migrations/2026_11_22_111120_link_schedules_to_teachers_and_rooms.php');
            $link->up();
            $this->assertSame(1, DB::table('teachers')->count());
            $this->assertSame(1, DB::table('rooms')->count());
            $this->assertSame(35, DB::table('rooms')->value('capacity'));
            $this->assertSame(2, DB::table('schedules')->whereNotNull('teacher_id')->whereNotNull('room_id')->count());
            $link->down();
            $this->assertSame(2, DB::table('schedules')->where('teacher_name', 'Existing teacher')->count());
        } finally {
            DB::setDefaultConnection($originalConnection);
            DB::purge('migration_test');
        }

    }

    private function scheduleData(): array
    {
        return [
            'course_id' => Course::factory()->create()->id,
            'teacher_id' => Teacher::factory()->create()->id,
            'room_id' => Room::factory()->create()->id,
            'shift' => 'morning', 'days' => ['Mon', 'Wed'], 'start_time' => '07:30', 'end_time' => '09:00', 'max_capacity' => 30,
            'start_date' => today()->addWeek()->toDateString(), 'end_date' => today()->addMonths(3)->toDateString(),
        ];
    }
}
