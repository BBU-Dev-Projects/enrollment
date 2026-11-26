<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasManyThrough;

class Course extends Model
{
    use HasFactory;

    protected $with = ['categoryDefinition'];

    protected $fillable = [
        'title',
        'description',
        'learning_outcomes',
        'included_items',
        'preview_video_url',
        'has_certificate',
        'category',
        'level',
        'fee',
        'duration_months',
        'thumbnail_image',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'fee' => 'decimal:2',
            'is_active' => 'boolean',
            'learning_outcomes' => 'array',
            'included_items' => 'array',
            'has_certificate' => 'boolean',
        ];
    }

    // ---- Relationships ----

    public function categoryDefinition(): BelongsTo
    {
        return $this->belongsTo(Category::class, 'category', 'slug');
    }

    public function schedules(): HasMany
    {
        return $this->hasMany(Schedule::class);
    }

    public function enrollments(): HasMany
    {
        return $this->hasMany(Enrollment::class);
    }

    public function lessons(): HasMany
    {
        return $this->hasMany(CourseLesson::class)->orderBy('position')->orderBy('id');
    }

    public function materials(): HasManyThrough
    {
        return $this->hasManyThrough(LessonMaterial::class, CourseLesson::class);
    }

    // ---- Helpers ----

    /** Staff, and students whose enrollment was approved (fully paid), can open materials. */
    public function materialsUnlockedFor(?User $user): bool
    {
        if (! $user) {
            return false;
        }

        return in_array($user->role, ['admin', 'staff'], true)
            || $this->enrollments()->where('student_id', $user->id)->where('status', 'approved')->exists();
    }

    // ---- Scopes ----

    public function scopeActive(Builder $query): Builder
    {
        return $query->where('is_active', true);
    }

    public function scopeReadyForEnrollment(Builder $query): Builder
    {
        return $query->whereHas('schedules', fn ($schedule) => $schedule->openForEnrollment());
    }

    public function scopeCategory(Builder $query, ?string $category): Builder
    {
        return $category ? $query->where('category', $category) : $query;
    }
}
