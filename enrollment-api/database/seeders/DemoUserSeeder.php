<?php

namespace Database\Seeders;

use App\Models\Teacher;
use App\Models\User;
use Illuminate\Database\Seeder;

class DemoUserSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        foreach (['admin', 'student', 'teacher'] as $role) {
            User::updateOrCreate(
                ['email' => $role.'@gmail.com'],
                [
                    'name' => ucfirst($role),
                    'role' => $role,
                    'password' => 'password',
                ],
            );
        }

        Teacher::firstOrCreate(
            ['email' => 'teacher@gmail.com'],
            ['name' => 'Teacher', 'is_active' => true],
        );
    }
}
