<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Course extends Model
{
    use HasFactory;

    protected $with = ['categoryDefinition'];

    protected $fillable = [
        'title',
        'description',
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
