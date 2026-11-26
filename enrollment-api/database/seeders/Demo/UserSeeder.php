<?php

namespace Database\Seeders\Demo;

use App\Models\Teacher;
use App\Models\User;
use Illuminate\Database\Seeder;

class UserSeeder extends Seeder
{
    public function run(): void
    {
        foreach (['admin' => 'Administrator', 'teacher' => 'Teacher'] as $role => $name) {
            User::firstOrCreate(
                ['email' => $role.'@example.test'],
                ['name' => $name, 'role' => $role, 'password' => 'password', 'is_active' => true],
            );
        }

        Teacher::firstOrCreate(
            ['email' => 'teacher@example.test'],
            ['name' => 'Teacher', 'is_active' => true],
        );
    }
}
