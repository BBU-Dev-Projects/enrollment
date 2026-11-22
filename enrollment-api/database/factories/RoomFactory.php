<?php

namespace Database\Factories;

use Illuminate\Database\Eloquent\Factories\Factory;

class RoomFactory extends Factory
{
    public function definition(): array
    {
        return ['name' => fake()->unique()->bothify('R-###-??'), 'capacity' => 40, 'is_active' => true];
    }
}
