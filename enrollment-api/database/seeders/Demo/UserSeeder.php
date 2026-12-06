<?php

namespace Database\Seeders\Demo;

use App\Models\Teacher;
use App\Models\User;
use Illuminate\Database\Seeder;

class UserSeeder extends Seeder
{
    public function run(): void
    {
        foreach (['admin' => ['Administrator', 'male'], 'teacher' => ['Teacher', 'female']] as $role => [$name, $gender]) {
            User::firstOrCreate(
                ['email' => $role.'@example.test'],
                ['name' => $name, 'role' => $role, 'gender' => $gender, 'password' => 'password', 'is_active' => true],
            );
        }

        Teacher::firstOrCreate(
            ['email' => 'teacher@example.test'],
            ['name' => 'Teacher', 'gender' => 'female', 'is_active' => true],
        );
    }
}
