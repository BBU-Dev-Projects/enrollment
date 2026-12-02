<?php

namespace Database\Seeders\Demo;

use App\Models\Course;
use Illuminate\Database\Seeder;
use Illuminate\Http\File;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class CourseSeeder extends Seeder
{
    public function run(): void
    {
        $courses = [
            [
                'title' => 'Python Programming',
                'category' => 'demo-programming',
                'description' => 'Learn programming from the beginning with Python. Practise writing small programs, making decisions, and solving everyday problems.',
                'fee' => 250,
                'duration_months' => 3,
                'learning_outcomes' => ['Write Python programs using variables and functions', 'Work with conditions, loops, and lists', 'Build a small command-line project'],
                'included_items' => ['Guided coding practice', 'Weekly problem-solving exercises', 'A final project with teacher feedback'],
                'preview_video_url' => 'https://www.youtube.com/watch?v=rfscVS0vtbw',
                'lessons' => [
                    ['title' => 'Variables and data types', 'summary' => 'Set up Python, store values, and work with text and numbers.'],
                    ['title' => 'Conditions and loops', 'summary' => 'Use decisions and repetition to solve small programming tasks.'],
                    ['title' => 'Functions and a final project', 'summary' => 'Organize code into functions and build a simple calculator.'],
                ],
            ],
            [
                'title' => 'HTML & CSS',
                'category' => 'demo-web-development',
                'description' => 'Create a website from scratch. Learn how HTML structures a page and how CSS controls its appearance on phones and larger screens.',
                'fee' => 200,
                'duration_months' => 3,
                'learning_outcomes' => ['Build accessible pages with semantic HTML', 'Style pages with CSS and responsive layouts', 'Create a personal portfolio website'],
                'included_items' => ['Practical website exercises', 'Responsive layout workshops', 'A portfolio project review'],
                'preview_video_url' => 'https://www.youtube.com/watch?v=mU6anWqZJcc',
                'lessons' => [
                    ['title' => 'Your first HTML page', 'summary' => 'Create headings, paragraphs, links, images, and a clear page structure.'],
                    ['title' => 'Styling with CSS', 'summary' => 'Apply colors, typography, spacing, and the box model.'],
                    ['title' => 'Responsive portfolio project', 'summary' => 'Combine HTML and CSS into a portfolio that works at different screen sizes.'],
                ],
            ],
            [
                'title' => 'JavaScript Essentials',
                'category' => 'demo-web-development',
                'description' => 'Add behavior to websites with JavaScript. Practise the language fundamentals and create a small interactive browser project.',
                'fee' => 275,
                'duration_months' => 3,
                'learning_outcomes' => ['Use JavaScript variables, arrays, and objects', 'Write reusable functions and conditional logic', 'Add simple interactions to a web page'],
                'included_items' => ['Browser coding exercises', 'Guided debugging practice', 'An interactive web project'],
                'preview_video_url' => 'https://www.youtube.com/watch?v=PkZNo7MFNFg',
                'lessons' => [
                    ['title' => 'JavaScript fundamentals', 'summary' => 'Work with values, variables, operators, and the browser console.'],
                    ['title' => 'Functions, arrays, and objects', 'summary' => 'Organize data and write functions that transform it.'],
                    ['title' => 'Interactive page project', 'summary' => 'Apply the language fundamentals to a simple quiz or task list.'],
                ],
            ],
            [
                'title' => 'Flutter App Development',
                'category' => 'demo-mobile-development',
                'description' => 'Build a mobile app with Dart and Flutter. Learn how widgets, navigation, and application state work together through practical exercises.',
                'fee' => 350,
                'duration_months' => 4,
                'learning_outcomes' => ['Write basic Dart and compose Flutter widgets', 'Build screens and navigate between them', 'Create a small notes app'],
                'included_items' => ['Development environment setup', 'Guided Flutter coding labs', 'A mobile app project with feedback'],
                'preview_video_url' => 'https://www.youtube.com/watch?v=VPvVD8t02U8',
                'lessons' => [
                    ['title' => 'Dart and Flutter setup', 'summary' => 'Install the development tools and practise basic Dart syntax.'],
                    ['title' => 'Widgets and navigation', 'summary' => 'Create layouts and connect multiple screens.'],
                    ['title' => 'Building a notes app', 'summary' => 'Combine screens, user input, and application state in a small app.'],
                ],
            ],
            [
                'title' => 'SQL Fundamentals',
                'category' => 'demo-databases',
                'description' => 'Learn to store and query structured data. Create tables, filter results, and connect related records using SQL.',
                'fee' => 180,
                'duration_months' => 2,
                'learning_outcomes' => ['Create tables and choose suitable data types', 'Read and update records using SQL', 'Join tables to answer practical questions'],
                'included_items' => ['Database practice exercises', 'Query troubleshooting sessions', 'A small school database project'],
                'preview_video_url' => 'https://www.youtube.com/watch?v=HXV3zeQKqGY',
                'lessons' => [
                    ['title' => 'Tables and records', 'summary' => 'Understand relational data and create your first tables.'],
                    ['title' => 'Queries and filtering', 'summary' => 'Select, sort, filter, insert, update, and delete records.'],
                    ['title' => 'Relationships and joins', 'summary' => 'Link related tables and query a small school database.'],
                ],
            ],
            [
                'title' => 'Git & GitHub',
                'category' => 'demo-programming',
                'description' => 'Keep track of code changes and collaborate on projects. Practise a simple Git workflow and share a repository on GitHub.',
                'fee' => 100,
                'duration_months' => 1,
                'learning_outcomes' => ['Track project changes with Git commits', 'Create branches and merge changes', 'Share and collaborate on a GitHub repository'],
                'included_items' => ['Hands-on repository exercises', 'Branching and merging practice', 'A collaborative project walkthrough'],
                'preview_video_url' => 'https://www.youtube.com/watch?v=RGOj5yH7evk',
                'lessons' => [
                    ['title' => 'Your first repository', 'summary' => 'Initialize a repository, track files, and create commits.'],
                    ['title' => 'Branches and merging', 'summary' => 'Work on a separate branch and merge changes into the main branch.'],
                    ['title' => 'Working with GitHub', 'summary' => 'Push a repository and practise a simple collaboration workflow.'],
                ],
            ],
        ];

        foreach ($courses as $definition) {
            $lessons = $definition['lessons'];
            $videoUrl = $definition['preview_video_url'];
            unset($definition['lessons']);

            $course = Course::firstOrCreate(
                ['title' => $definition['title'], 'category' => $definition['category']],
                $definition + ['level' => 'Beginner', 'has_certificate' => true, 'is_active' => true],
            );
            $this->attachCover($course);

            foreach ($lessons as $index => $definition) {
                $lesson = $course->lessons()->firstOrCreate(
                    ['title' => $definition['title']],
                    $definition + ['position' => $index + 1],
                );
                $lesson->materials()->firstOrCreate(
                    ['type' => 'link', 'title' => $definition['title'].' — video'],
                    ['url' => $videoUrl],
                );
            }
        }
    }

    /**
     * Copies the bundled photo (images/<title-slug>.jpg). An earlier demo cover is
     * replaced, but an image an admin uploaded is never touched.
     */
    private function attachCover(Course $course): void
    {
        $source = __DIR__.'/images/'.Str::slug($course->title).'.jpg';
        $disk = Storage::disk('public');
        $current = $course->thumbnail_image;
        $isDemoCover = $current !== null && str_starts_with($current, 'thumbnails/demo-');
        if (! is_file($source) || ($current && ! $isDemoCover && $disk->exists($current))) {
            return;
        }

        $path = $disk->putFileAs('thumbnails', new File($source), 'demo-'.basename($source));
        if ($isDemoCover && $current !== $path) {
            $disk->delete($current);
        }
        $course->update(['thumbnail_image' => $path]);
    }
}
