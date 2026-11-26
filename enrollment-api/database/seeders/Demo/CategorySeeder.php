<?php

namespace Database\Seeders\Demo;

use App\Models\Category;
use Illuminate\Database\Seeder;

class CategorySeeder extends Seeder
{
    public function run(): void
    {
        foreach ([
            'demo-programming' => 'Programming',
            'demo-web-development' => 'Web Development',
            'demo-mobile-development' => 'Mobile Development',
            'demo-databases' => 'Databases',
        ] as $slug => $name) {
            Category::firstOrCreate(['slug' => $slug], ['name' => $name]);
        }
    }
}
