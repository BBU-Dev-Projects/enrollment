<?php

namespace App\Http\Resources;

use App\Models\CourseLesson;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin CourseLesson */
class CourseLessonResource extends JsonResource
{
    private bool $unlocked = false;

    public function unlocked(bool $unlocked = true): static
    {
        $this->unlocked = $unlocked;

        return $this;
    }

    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'position' => $this->position,
            'title' => $this->title,
            'summary' => $this->summary,
            'materials' => $this->whenLoaded('materials', fn () => $this->materials
                ->map(fn ($material) => LessonMaterialResource::make($material)->unlocked($this->unlocked)->resolve($request))
                ->values()),
        ];
    }
}
