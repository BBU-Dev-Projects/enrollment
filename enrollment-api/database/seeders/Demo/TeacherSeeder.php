<?php

namespace Database\Seeders\Demo;

use App\Models\Teacher;
use App\Models\User;
use Illuminate\Database\Seeder;

class TeacherSeeder extends Seeder
{
    public function run(): void
    {
        $teachers = [
            ['Sok Dara', 'male'],
            ['Chan Sopheak', 'male'],
            ['Lim Sreypov', 'female'],
            ['Keo Piseth', 'male'],
        ];

        foreach ($teachers as $index => [$name, $gender]) {
            $email = sprintf('teacher%02d@example.test', $index + 1);

            Teacher::firstOrCreate(['email' => $email], ['name' => $name, 'gender' => $gender, 'is_active' => true]);
            User::firstOrCreate(
                ['email' => $email],
                ['name' => $name, 'role' => 'teacher', 'gender' => $gender, 'password' => 'password', 'is_active' => true],
            );
        }
    }
}
