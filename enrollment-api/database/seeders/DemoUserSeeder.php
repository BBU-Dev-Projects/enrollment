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
        foreach (['admin' => 'male', 'student' => 'female', 'teacher' => 'male'] as $role => $gender) {
            User::updateOrCreate(
                ['email' => $role.'@gmail.com'],
                [
                    'name' => ucfirst($role),
                    'role' => $role,
                    'gender' => $gender,
                    'password' => 'password',
                ],
            );
        }

        Teacher::firstOrCreate(
            ['email' => 'teacher@gmail.com'],
            ['name' => 'Teacher', 'gender' => 'male', 'is_active' => true],
        );
    }
}
