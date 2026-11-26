<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class LessonMaterial extends Model
{
    use HasFactory;

    protected $fillable = [
        'course_lesson_id',
        'type',
        'title',
        'file_path',
        'original_name',
        'mime_type',
        'size',
        'url',
    ];

    protected function casts(): array
    {
        return [
            'size' => 'integer',
        ];
    }

    // ---- Relationships ----

    public function lesson(): BelongsTo
    {
        return $this->belongsTo(CourseLesson::class, 'course_lesson_id');
    }
}
