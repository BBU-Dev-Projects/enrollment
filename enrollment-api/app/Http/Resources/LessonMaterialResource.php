<?php

namespace App\Http\Resources;

use App\Models\LessonMaterial;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\URL;

/**
 * Locked materials show only what they are (title, type, size) so the course
 * page can advertise them. Links and downloads are added once unlocked.
 *
 * @mixin LessonMaterial
 */
class LessonMaterialResource extends JsonResource
{
    private bool $unlocked = false;

    public function unlocked(bool $unlocked = true): static
    {
        $this->unlocked = $unlocked;

        return $this;
    }

    public function toArray(Request $request): array
    {
        $isFile = $this->type === 'file';

        return [
            'id' => $this->id,
            'type' => $this->type,
            'title' => $this->title,
            'extension' => $isFile
                ? strtolower(pathinfo((string) $this->original_name, PATHINFO_EXTENSION))
                : null,
            'size' => $this->size,
            'link_host' => $isFile ? null : preg_replace('/^www\./', '', (string) parse_url((string) $this->url, PHP_URL_HOST)),
            'url' => $this->when($this->unlocked && ! $isFile, $this->url),
            'download_url' => $this->when($this->unlocked && $isFile, fn () => URL::temporarySignedRoute(
                'materials.download',
                now()->addMinutes(30),
                ['id' => $this->id],
            )),
        ];
    }
}
