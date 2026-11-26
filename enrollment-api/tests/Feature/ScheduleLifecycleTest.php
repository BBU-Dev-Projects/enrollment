<?php

namespace Tests\Feature;

use App\Models\Schedule;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\TestWith;
use Tests\TestCase;

class ScheduleLifecycleTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_new_classes_require_dates_and_partial_updates_validate_the_effective_date_range(): void
    {
        $this->travelTo(now()->setDate(2026, 11, 24));
        $schedule = Schedule::factory()->create(['start_date' => '2026-12-01', 'end_date' => '2027-02-28']);
        Sanctum::actingAs(User::factory()->teacher()->create());

        $this->postJson('/api/admin/schedules', $this->payload($schedule, ['start_date' => null, 'end_date' => null]))
            ->assertUnprocessable()->assertJsonValidationErrors(['start_date', 'end_date']);
        $this->patchJson("/api/admin/schedules/{$schedule->id}", ['end_date' => '2026-11-30'])
            ->assertUnprocessable()->assertJsonPath('message', 'End date must be on or after the start date.');
        $this->patchJson("/api/admin/schedules/{$schedule->id}", ['start_date' => '2027-03-01'])
            ->assertUnprocessable();

        $this->assertDatabaseHas('schedules', ['id' => $schedule->id, 'start_date' => '2026-12-01 00:00:00', 'end_date' => '2027-02-28 00:00:00']);
    }

    public function test_same_teacher_and_room_can_be_booked_in_non_overlapping_terms(): void
    {
        $schedule = Schedule::factory()->create(['start_date' => '2026-12-01', 'end_date' => '2027-02-28']);
        Sanctum::actingAs(User::factory()->teacher()->create());

        $this->postJson('/api/admin/schedules', $this->payload($schedule, ['start_date' => '2027-03-01', 'end_date' => '2027-05-31']))
            ->assertCreated()->assertJsonPath('data.start_date', '2027-03-01');
        $this->postJson('/api/admin/schedules', $this->payload($schedule, ['start_date' => '2027-02-28', 'end_date' => '2027-05-31']))
            ->assertConflict();

        $this->assertDatabaseCount('schedules', 2);
    }

    public function test_closing_enrollment_keeps_the_teacher_and_room_reserved_for_existing_students(): void
    {
        $schedule = Schedule::factory()->create(['is_active' => false]);
        Sanctum::actingAs(User::factory()->teacher()->create());

        $this->postJson('/api/admin/schedules', $this->payload($schedule))->assertConflict();

        $this->assertDatabaseHas('schedules', ['id' => $schedule->id, 'is_active' => false]);
        $this->assertDatabaseCount('schedules', 1);
    }

    #[TestWith(['closed'])]
    #[TestWith(['completed'])]
    #[TestWith(['needs_dates'])]
    public function test_unavailable_classes_reject_new_enrollments(string $status): void
    {
        $this->travelTo(now()->setDate(2026, 11, 24));
        $attributes = match ($status) {
            'closed' => ['is_active' => false],
            'completed' => ['start_date' => '2026-08-01', 'end_date' => '2026-11-23'],
            'needs_dates' => ['start_date' => null, 'end_date' => null],
        };
        $schedule = Schedule::factory()->create($attributes);
        Sanctum::actingAs(User::factory()->create());

        $this->postJson('/api/enrollments', ['schedule_id' => $schedule->id])->assertUnprocessable()
            ->assertJsonPath('message', 'This class is not open for enrollment. Choose another schedule.');
        $this->getJson("/api/courses/{$schedule->course_id}/schedules")->assertOk()
            ->assertJsonCount(0, 'data');

        $this->assertDatabaseCount('enrollments', 0);
    }

    #[TestWith(['2026-12-01', '2027-03-01', 'upcoming'])]
    #[TestWith(['2026-10-01', '2026-11-24', 'ongoing'])]
    public function test_students_can_enroll_in_open_upcoming_or_current_classes(string $start, string $end, string $status): void
    {
        $this->travelTo(now()->setDate(2026, 11, 24));
        $schedule = Schedule::factory()->create(['start_date' => $start, 'end_date' => $end]);
        Sanctum::actingAs(User::factory()->create());

        $this->getJson("/api/courses/{$schedule->course_id}/schedules")->assertOk()
            ->assertJsonPath('data.0.status', $status)->assertJsonPath('data.0.can_enroll', true);
        $this->postJson('/api/enrollments', ['schedule_id' => $schedule->id])->assertCreated();

        $this->assertDatabaseHas('enrollments', ['schedule_id' => $schedule->id, 'status' => 'pending']);
    }

    private function payload(Schedule $schedule, array $overrides = []): array
    {
        return array_replace([
            'course_id' => $schedule->course_id, 'teacher_id' => $schedule->teacher_id, 'room_id' => $schedule->room_id,
            'shift' => $schedule->shift, 'days' => $schedule->days, 'start_time' => substr($schedule->start_time, 0, 5),
            'end_time' => substr($schedule->end_time, 0, 5), 'max_capacity' => $schedule->max_capacity,
            'start_date' => $schedule->start_date?->toDateString(), 'end_date' => $schedule->end_date?->toDateString(),
            'is_active' => true,
        ], $overrides);

    }
}
