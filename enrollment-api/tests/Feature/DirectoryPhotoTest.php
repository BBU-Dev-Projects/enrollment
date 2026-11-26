<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\LazilyRefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class DirectoryPhotoTest extends TestCase
{
    use LazilyRefreshDatabase;

    public static function directories(): array
    {
        return ['users' => ['users', 'admin'], 'teachers' => ['teachers', 'teacher']];
    }

    #[DataProvider('directories')]
    public function test_photos_can_be_created_preserved_replaced_removed_and_deleted(string $directory, string $role): void
    {
        Storage::fake('public');
        Sanctum::actingAs(User::factory()->create(['role' => $role]));
        $fields = ['name' => 'Sok Dara', 'email' => 'dara@gmail.com'];
        if ($directory === 'users') {
            $fields += ['password' => 'password', 'password_confirmation' => 'password', 'role' => 'student'];
        }
        $record = $this->postJson("/api/admin/{$directory}", $fields + [
            'image' => UploadedFile::fake()->image('photo.jpg'),
        ])->assertCreated()->json('data');
        $id = $record['id'];
        $path = $record['profile_image'];
        Storage::disk('public')->assertExists($path);
        $this->assertSame(asset('storage/'.$path), $record['profile_image_url']);
        $this->assertDatabaseHas($directory, ['id' => $id, 'profile_image' => $path]);
        $this->getJson("/api/admin/{$directory}")->assertOk()
            ->assertJsonFragment(['profile_image_url' => $record['profile_image_url']]);

        $update = ['name' => 'Updated Dara'];
        $this->postJson("/api/admin/{$directory}/{$id}", $update)
            ->assertOk()->assertJsonPath('data.profile_image', $path);
        Storage::disk('public')->assertExists($path);

        $replacement = $this->postJson("/api/admin/{$directory}/{$id}", $update + [
            'image' => UploadedFile::fake()->image('replacement.png'),
        ])->assertOk()->json('data.profile_image');
        $this->assertNotSame($path, $replacement);
        Storage::disk('public')->assertMissing($path);
        Storage::disk('public')->assertExists($replacement);

        $this->postJson("/api/admin/{$directory}/{$id}", $update + ['remove_image' => true])
            ->assertOk()->assertJsonPath('data.profile_image_url', null);
        Storage::disk('public')->assertMissing($replacement);
        $this->assertDatabaseHas($directory, ['id' => $id, 'profile_image' => null]);

        $lastPhoto = $this->postJson("/api/admin/{$directory}/{$id}", $update + [
            'image' => UploadedFile::fake()->image('last.jpg'),
        ])->assertOk()->json('data.profile_image');
        $this->deleteJson("/api/admin/{$directory}/{$id}")->assertOk();
        Storage::disk('public')->assertMissing($lastPhoto);
    }

    #[DataProvider('directories')]
    public function test_invalid_photos_are_rejected_without_creating_people_or_files(string $directory, string $role): void
    {
        Storage::fake('public');
        Sanctum::actingAs(User::factory()->create(['role' => $role]));
        $fields = ['name' => 'Sok Dara', 'email' => 'dara@gmail.com'];
        if ($directory === 'users') {
            $fields += ['password' => 'password', 'password_confirmation' => 'password', 'role' => 'student'];
        }
        foreach ([UploadedFile::fake()->create('not-image.txt', 1, 'text/plain'),
            UploadedFile::fake()->image('large.jpg')->size(5121)] as $image) {
            $this->postJson("/api/admin/{$directory}", $fields + ['image' => $image])
                ->assertUnprocessable()->assertJsonValidationErrors('image');
        }
        $this->assertDatabaseMissing($directory, ['email' => 'dara@gmail.com']);
        $this->assertSame([], Storage::disk('public')->allFiles());
    }

    public function test_a_student_cannot_manage_directory_photos(): void
    {
        Sanctum::actingAs(User::factory()->create());
        foreach (['users', 'teachers'] as $directory) {
            $this->postJson("/api/admin/{$directory}", [
                'name' => 'Blocked', 'image' => UploadedFile::fake()->image('photo.jpg'),
            ])->assertForbidden();
        }
    }
}
