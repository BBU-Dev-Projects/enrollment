<?php

namespace Database\Seeders\Demo;

use App\Models\Announcement;
use Illuminate\Database\Seeder;

class AnnouncementSeeder extends Seeder
{
    public function run(): void
    {
        foreach ([
            'Welcome to our school' => 'Explore our courses, compare class schedules, and choose a subject to learn.',
            'Enrollment is open' => 'Programming, web development, mobile development, and database classes are available. Open a course to see its fee, learning outcomes, and available schedules.',
            'How to access your class materials' => 'After your enrollment is approved, open Class materials from My enrollments. Each lesson includes a YouTube tutorial for extra practice.',
            'Getting ready for your first class' => 'Bring a notebook and arrive a few minutes before your class starts. For programming classes, bring a laptop if you have one. Our computer labs also have practice seats.',
        ] as $title => $content) {
            Announcement::firstOrCreate(['title' => $title], ['content' => $content, 'is_active' => true]);
        }
    }
}
