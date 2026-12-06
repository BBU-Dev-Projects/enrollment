<?php

namespace App\Http\Resources;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin User */
class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'email' => $this->email,
            'phone' => $this->phone,
            'gender' => $this->gender,
            'role' => $this->role,
            'is_active' => $this->is_active,
            'profile_image' => $this->profile_image,
            'profile_image_url' => $this->profile_image
                ? asset('storage/'.$this->profile_image)
                : null,
            'created_at' => $this->created_at?->toDateTimeString(),
        ];
    }
}
