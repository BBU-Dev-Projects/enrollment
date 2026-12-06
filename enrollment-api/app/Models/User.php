<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory;

    protected $fillable = [
        'name',
        'email',
        'phone',
        'gender',
        'password',
        'role',
        'is_active',
        'profile_image',
    ];

    protected $hidden = [
        'password',
    ];

    protected $attributes = [
        'is_active' => true,
    ];

    protected function casts(): array
    {
        return [
            'is_active' => 'boolean',
            // 'hashed' hashes the password automatically when it is assigned,
            // so never call Hash::make() before saving through this model.
            'password' => 'hashed',
        ];
    }

    // ---- Relationships ----

    /** Enrollments made by this user (when role = student). */
    public function enrollments(): HasMany
    {
        return $this->hasMany(Enrollment::class, 'student_id');
    }

    /** Payments this user verified (when role = teacher/admin). */
    public function verifiedPayments(): HasMany
    {
        return $this->hasMany(Payment::class, 'verified_by');
    }

    // ---- Helpers ----

    public function isAdmin(): bool
    {
        return $this->role === 'admin';
    }

    public function canManageSchool(): bool
    {
        return $this->isTeacher() || $this->isAdmin();
    }

    public function isTeacher(): bool
    {
        return $this->role === 'teacher';
    }
}
