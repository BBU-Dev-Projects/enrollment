<?php

namespace App\Http\Resources;

use App\Models\Course;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Course */
class CourseResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title,
            'description' => $this->description,
            'learning_outcomes' => array_values($this->learning_outcomes ?? []),
            'included_items' => array_values($this->included_items ?? []),
            'preview_video_url' => $this->preview_video_url,
            'has_certificate' => (bool) $this->has_certificate,
            'category' => $this->category,
            'category_name' => $this->categoryDefinition?->name ?? $this->category,
            'level' => $this->level,
            'fee' => (float) $this->fee,
            'duration_months' => $this->duration_months,
            'thumbnail_image' => $this->thumbnail_image,
            'thumbnail_url' => $this->thumbnail_image
                ? asset('storage/'.$this->thumbnail_image)
                : null,
            'is_active' => $this->is_active,
            'schedules_count' => $this->whenCounted('schedules'),
            'schedules' => ScheduleResource::collection($this->whenLoaded('schedules')),
            'lessons_count' => $this->whenCounted('lessons'),
            'materials_count' => $this->whenCounted('materials'),
            // The public outline: titles only, never links or downloads.
            'lessons' => $this->whenLoaded('lessons', fn () => $this->lessons
                ->map(fn ($lesson) => CourseLessonResource::make($lesson)->resolve($request))
                ->values()),
        ];
    }
}
