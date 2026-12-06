<?php

namespace Database\Seeders\Demo;

use App\Models\User;
use Illuminate\Database\Seeder;

class StudentSeeder extends Seeder
{
    public function run(): void
    {
        $names = [
            'Sok Vanna', 'Chan Lina', 'Lim Visal', 'Keo Sreynich',
            'Phan Rithy', 'Heng Bopha', 'Chea Panha', 'Seng Malis',
            'Long Vichea', 'Kim Sreyneang', 'Meas Oudom', 'Noun Sopheary',
        ];

        foreach ($names as $index => $name) {
            User::firstOrCreate(
                ['email' => sprintf('student%02d@example.test', $index + 1)],
                ['name' => $name, 'role' => 'student', 'gender' => $index % 2 === 0 ? 'male' : 'female', 'password' => 'password', 'is_active' => true],
            );
        }
    }
}
