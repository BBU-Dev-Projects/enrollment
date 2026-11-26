<?php

namespace Tests\Feature;

use App\Models\Announcement;
use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\TestWith;
use Tests\TestCase;

class AnnouncementVisibilityTest extends TestCase
{
    use LazilyRefreshDatabase;

    public function test_public_list_and_detail_include_only_public_announcements_newest_first(): void
    {
        $older = Announcement::factory()->create();
        $hidden = Announcement::factory()->create(['is_active' => false]);
        $newer = Announcement::factory()->create(['image' => 'announcements/example.jpg']);

        $this->getJson('/api/announcements')->assertOk()->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.id', $newer->id)->assertJsonPath('data.1.id', $older->id);
        $this->getJson("/api/announcements/{$newer->id}")->assertOk()
            ->assertJsonPath('data.content', $newer->content)
            ->assertJsonPath('data.image_url', asset('storage/announcements/example.jpg'));
        $this->getJson("/api/announcements/{$hidden->id}")->assertNotFound();
    }

    #[TestWith(['teacher'])]
    #[TestWith(['admin'])]
    public function test_teachers_and_admin_can_publish_hide_and_delete_an_announcement(string $role): void
    {
        Sanctum::actingAs(User::factory()->create(['role' => $role]));
        $id = $this->postJson('/api/admin/announcements', ['title' => 'School update', 'content' => 'Term opens soon.', 'is_active' => false])
            ->assertCreated()->json('data.id');

        $this->getJson('/api/admin/announcements')->assertOk()->assertJsonPath('data.0.is_active', false);
        $this->getJson("/api/announcements/{$id}")->assertNotFound();
        $this->postJson("/api/admin/announcements/{$id}", ['is_active' => true])->assertOk();
        $this->getJson("/api/announcements/{$id}")->assertOk();
        $this->postJson("/api/admin/announcements/{$id}", ['is_active' => false])->assertOk();
        $this->getJson('/api/announcements')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson("/api/announcements/{$id}")->assertNotFound();
        $this->deleteJson("/api/admin/announcements/{$id}")->assertOk();

        $this->assertDatabaseMissing('announcements', ['id' => $id]);
    }

    public function test_removing_an_image_preserves_announcement_text_and_deletes_the_file(): void
    {
        Storage::fake('public');
        Storage::disk('public')->put('announcements/existing.jpg', 'image');
        $announcement = Announcement::factory()->create(['image' => 'announcements/existing.jpg']);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson("/api/admin/announcements/{$announcement->id}", ['remove_image' => true])
            ->assertOk()->assertJsonPath('data.image_url', null)->assertJsonPath('data.content', $announcement->content);

        Storage::disk('public')->assertMissing('announcements/existing.jpg');
        $this->assertDatabaseHas('announcements', ['id' => $announcement->id, 'image' => null, 'content' => $announcement->content]);
    }

    public function test_student_cannot_access_or_change_managed_announcements(): void
    {
        $announcement = Announcement::factory()->create(['is_active' => false]);
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/admin/announcements')->assertForbidden();
        $this->postJson('/api/admin/announcements', ['title' => 'Unauthorized', 'content' => 'No'])->assertForbidden();
        $this->postJson("/api/admin/announcements/{$announcement->id}", ['is_active' => true])->assertForbidden();
        $this->deleteJson("/api/admin/announcements/{$announcement->id}")->assertForbidden();

        $this->assertDatabaseHas('announcements', ['id' => $announcement->id, 'is_active' => false]);
        $this->assertDatabaseCount('announcements', 1);
    }

    public function test_guests_cannot_manage_announcements(): void
    {
        $this->getJson('/api/admin/announcements')->assertUnauthorized();
        $this->postJson('/api/admin/announcements', [])->assertUnauthorized();

    }
}
