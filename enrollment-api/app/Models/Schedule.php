<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Schedule extends Model
{
    use HasFactory;

    protected $attributes = ['is_active' => true];

    protected $fillable = [
        'course_id',
        'teacher_id',
        'room_id',
        'teacher_name',
        'room_number',
        'shift',
        'days',
        'start_time',
        'end_time',
        'max_capacity',
        'start_date',
        'end_date',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'days' => 'array',   // JSON column <-> PHP array
            'max_capacity' => 'integer',
            'course_id' => 'integer',
            'teacher_id' => 'integer',
            'room_id' => 'integer',
            'start_date' => 'date',
            'end_date' => 'date',
            'is_active' => 'boolean',
        ];
    }

    // ---- Relationships ----

    public function course(): BelongsTo
    {
        return $this->belongsTo(Course::class);
    }

    public function teacher(): BelongsTo
    {
        return $this->belongsTo(Teacher::class);
    }

    public function room(): BelongsTo
    {
        return $this->belongsTo(Room::class);
    }

    public function enrollments(): HasMany
    {
        return $this->hasMany(Enrollment::class);
    }

    // ---- Scopes ----

    /**
     * Adds a `seats_taken` column to the query (one SQL query for the whole list,
     * instead of one per schedule). Pending and approved enrollments hold a seat.
     */
    public function scopeWithSeatCount(Builder $query): Builder
    {
        return $query->withCount([
            'enrollments as seats_taken' => fn ($q) => $q->whereIn('status', ['pending', 'approved']),
        ]);
    }

    public function scopeOpenForEnrollment(Builder $query): Builder
    {
        return $query->where('is_active', true)
            ->whereNotNull('start_date')->whereNotNull('end_date')
            ->whereDate('end_date', '>=', today())
            ->whereColumn('start_date', '<=', 'end_date')
            ->whereHas('teacher')->whereHas('room');
    }

    // ---- Helpers ----

    public function seatsTaken(): int
    {
        // Use the preloaded count when scopeWithSeatCount() was applied.
        if (array_key_exists('seats_taken', $this->attributes)) {
            return (int) $this->attributes['seats_taken'];
        }

        return $this->enrollments()
            ->whereIn('status', ['pending', 'approved'])
            ->count();
    }

    public function seatsAvailable(): int
    {
        return max(0, $this->max_capacity - $this->seatsTaken());
    }

    public function isFull(): bool
    {
        return $this->seatsAvailable() === 0;
    }

    public function lifecycleStatus(): string
    {
        if (! $this->is_active) {
            return 'closed';
        }
        if (! $this->start_date || ! $this->end_date) {
            return 'needs_dates';
        }
        if ($this->end_date->lt(today())) {
            return 'completed';
        }

        return $this->start_date->gt(today()) ? 'upcoming' : 'ongoing';
    }

    public function acceptsEnrollment(): bool
    {
        return in_array($this->lifecycleStatus(), ['upcoming', 'ongoing'], true);
    }
}
