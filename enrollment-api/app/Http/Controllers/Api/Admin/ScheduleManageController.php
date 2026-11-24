<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Api\Concerns\ApiResponses;
use App\Http\Controllers\Controller;
use App\Http\Resources\ScheduleResource;
use App\Models\Room;
use App\Models\Schedule;
use App\Models\Teacher;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ScheduleManageController extends Controller
{
    use ApiResponses;

    /** GET /api/admin/schedules?course_id=2 */
    public function index(Request $request): JsonResponse
    {
        $request->validate(['course_id' => ['nullable', 'integer']]);

        $schedules = Schedule::withSeatCount()
            ->with('course')
            ->when($request->query('course_id'), fn ($q, $v) => $q->where('course_id', $v))
            ->orderBy('course_id')
            ->orderBy('shift')
            ->orderBy('start_time')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $schedules->map(fn ($s) => (new ScheduleResource($s))->resolve())->values(),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate($this->rules());
        $schedule = $this->saveSchedule($data);

        return response()->json([
            'success' => true,
            'message' => 'Schedule created.',
            'data' => $this->resource($schedule->id),
        ], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        Schedule::findOrFail($id);
        $data = $request->validate($this->rules(updating: true));
        $schedule = $this->saveSchedule($data, $id);

        return response()->json([
            'success' => true,
            'message' => 'Schedule updated.',
            'data' => $this->resource($schedule->id),
        ]);
    }

    private function rules(bool $updating = false): array
    {
        $required = $updating ? 'sometimes' : 'required';

        return [
            'course_id' => [$required, 'required', 'integer', 'exists:courses,id'],
            'teacher_id' => [$required, 'required', 'integer', 'exists:teachers,id'],
            'room_id' => [$required, 'required', 'integer', 'exists:rooms,id'],
            'shift' => [$required, 'required', 'in:morning,afternoon,evening'],
            'days' => [$required, 'required', 'array', 'min:1', 'max:7'],
            'days.*' => ['in:Mon,Tue,Wed,Thu,Fri,Sat,Sun', 'distinct'],
            'start_time' => [$required, 'required', 'date_format:H:i'],
            'end_time' => [$required, 'required', 'date_format:H:i'],
            'max_capacity' => [$required, 'required', 'integer', 'min:1', 'max:500'],
            'start_date' => [$required, 'required', 'date_format:Y-m-d'],
            'end_date' => [$required, 'required', 'date_format:Y-m-d'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }

    private function saveSchedule(array $data, ?int $id = null): Schedule
    {
        return DB::transaction(function () use ($data, $id) {
            $schedule = $id === null ? new Schedule : Schedule::lockForUpdate()->findOrFail($id);
            $values = array_merge($schedule->only([
                'course_id', 'teacher_id', 'room_id', 'shift', 'days',
                'start_time', 'end_time', 'max_capacity', 'start_date', 'end_date', 'is_active',
            ]), $data);
            foreach (['start_date', 'end_date'] as $dateField) {
                if (($values[$dateField] ?? null) instanceof \DateTimeInterface) {
                    $values[$dateField] = $values[$dateField]->format('Y-m-d');
                }
            }
            if (empty($values['teacher_id']) || empty($values['room_id'])) {
                $this->fail('Select a teacher and room before saving this schedule.', 422);
            }

            $teacher = Teacher::lockForUpdate()->findOrFail($values['teacher_id']);
            $room = Room::lockForUpdate()->findOrFail($values['room_id']);
            if ((! $teacher->is_active && $schedule->teacher_id !== $teacher->id)
                || (! $room->is_active && $schedule->room_id !== $room->id)) {
                $this->fail('Choose an active teacher and room.', 422);
            }
            $values['start_time'] = substr($values['start_time'], 0, 5);
            $values['end_time'] = substr($values['end_time'], 0, 5);
            $this->assertTimesValid($values['start_time'], $values['end_time']);
            if (! empty($values['start_date']) || ! empty($values['end_date'])) {
                if (empty($values['start_date']) || empty($values['end_date']) || $values['end_date'] < $values['start_date']) {
                    $this->fail('End date must be on or after the start date.', 422);
                }
            }
            if ($values['max_capacity'] > $room->capacity) {
                $this->fail("This room supports at most {$room->capacity} students.", 422);
            }
            if ($schedule->exists && $values['max_capacity'] < $schedule->seatsTaken()) {
                $this->fail('Capacity cannot be lower than the seats already taken.', 422);
            }
            if ($schedule->exists && (int) $values['course_id'] !== $schedule->course_id && $schedule->enrollments()->exists()) {
                $this->fail('A schedule with enrollment history cannot be moved to another course.', 409);
            }

            // Resource locks serialize competing bookings. Shared endpoints are allowed.
            $overlaps = Schedule::query()
                ->when($id !== null, fn ($query) => $query->where('id', '!=', $id))
                ->where('start_time', '<', $values['end_time'])
                ->where('end_time', '>', $values['start_time'])
                ->where(function ($query) use ($values) {
                    foreach ($values['days'] as $day) {
                        $query->orWhereJsonContains('days', $day);
                    }
                });
            if (! empty($values['start_date']) && ! empty($values['end_date'])) {
                $overlaps->where(fn ($query) => $query->whereNull('start_date')->orWhere('start_date', '<=', $values['end_date']))
                    ->where(fn ($query) => $query->whereNull('end_date')->orWhere('end_date', '>=', $values['start_date']));
            }
            if ((clone $overlaps)->where('teacher_id', $teacher->id)->lockForUpdate()->first(['id'])) {
                $this->fail('This teacher already has a class at that time.', 409);
            }
            if ((clone $overlaps)->where('room_id', $room->id)->lockForUpdate()->first(['id'])) {
                $this->fail('This room is already booked at that time.', 409);
            }

            $schedule->fill($values + [
                'teacher_name' => $teacher->name,
                'room_number' => $room->name,
            ])->save();

            return $schedule;
        }, 3);
    }

    /**
     * DELETE /api/admin/schedules/{id}
     * Blocked when any enrollment (even dropped/rejected) points at it, because the
     * foreign key cascade would erase that student history.
     */
    public function destroy(int $id): JsonResponse
    {
        $schedule = Schedule::find($id);

        if (! $schedule) {
            $this->fail('Schedule not found.', 404);
        }

        if ($schedule->enrollments()->exists()) {
            $this->fail('This schedule has enrollment history and cannot be deleted. Lower its capacity or edit it instead.', 409);
        }

        $schedule->delete();

        return response()->json([
            'success' => true,
            'message' => 'Schedule deleted.',
        ]);
    }

    private function assertTimesValid(string $start, string $end): void
    {
        // "HH:MM" strings compare correctly as text.
        if ($end <= $start) {
            $this->fail('end_time must be later than start_time.', 422);
        }
    }

    private function resource(int $id): array
    {
        $schedule = Schedule::withSeatCount()->with('course')->findOrFail($id);

        return (new ScheduleResource($schedule))->resolve();
    }
}
