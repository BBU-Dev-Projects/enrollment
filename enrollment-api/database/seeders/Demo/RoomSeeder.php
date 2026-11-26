<?php

namespace Database\Seeders\Demo;

use App\Models\Room;
use Illuminate\Database\Seeder;

class RoomSeeder extends Seeder
{
    public function run(): void
    {
        foreach ([
            ['name' => 'A101', 'capacity' => 25, 'location' => 'Building A, ground floor'],
            ['name' => 'A102', 'capacity' => 20, 'location' => 'Building A, ground floor'],
            ['name' => 'LAB1', 'capacity' => 24, 'location' => 'Building A, first floor'],
            ['name' => 'LAB2', 'capacity' => 24, 'location' => 'Building A, first floor'],
        ] as $room) {
            Room::firstOrCreate(['name' => $room['name']], $room + ['is_active' => true]);
        }
    }
}
