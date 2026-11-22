<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Api\Concerns\ApiResponses;
use App\Http\Controllers\Controller;
use App\Models\Room;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class RoomManageController extends Controller
{
    use ApiResponses;

    public function index(): JsonResponse
    {
        return response()->json(['success' => true, 'data' => Room::withCount('schedules')->orderBy('name')->get()]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate($this->rules());
        $room = Room::create($data);

        return response()->json(['success' => true, 'data' => $room->loadCount('schedules')], 201);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $room = Room::findOrFail($id);
        $data = $request->validate($this->rules($room));
        DB::transaction(function () use ($id, $data) {
            $room = Room::lockForUpdate()->findOrFail($id);
            if ($room->schedules()->where('max_capacity', '>', $data['capacity'])->exists()) {
                $this->fail('Room capacity cannot be lower than an assigned schedule capacity.', 422);
            }
            $room->update($data);
            $room->schedules()->update(['room_number' => $room->name]);
        }, 3);

        return response()->json(['success' => true, 'data' => $room->fresh()->loadCount('schedules')]);
    }

    public function destroy(int $id): JsonResponse
    {
        DB::transaction(function () use ($id) {
            $room = Room::lockForUpdate()->findOrFail($id);
            if ($room->schedules()->exists()) {
                $this->fail('This room has schedules. Set it inactive instead.', 409);
            }
            $room->delete();
        }, 3);

        return response()->json(['success' => true, 'message' => 'Room deleted.']);
    }

    private function rules(?Room $room = null): array
    {
        return [
            'name' => ['required', 'string', 'max:20', Rule::unique('rooms')->ignore($room?->id)],
            'capacity' => ['required', 'integer', 'min:1', 'max:500'],
            'location' => ['nullable', 'string', 'max:150'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}
