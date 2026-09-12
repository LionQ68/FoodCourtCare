<?php

namespace Tests\Feature;

use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class ProfileImageTest extends TestCase
{
    use RefreshDatabase;

    public function test_profile_upload_stores_portable_path_and_returns_normalized_url(): void
    {
        Storage::fake('public');
        $role = Role::create(['name' => 'Member', 'slug' => 'member']);
        $user = User::factory()->create(['role_id' => $role->id, 'avatar' => null]);
        $avatar = UploadedFile::fake()->createWithContent(
            'profile.jpg',
            file_get_contents(base_path('../foodcourt_care/assets/images/user_avatar.jpg'))
        );

        $response = $this->actingAs($user)->post('/api/users/profile', [
            '_method' => 'PUT',
            'name' => $user->name,
            'avatar_file' => $avatar,
        ]);

        $response->assertOk();
        $storedPath = $user->fresh()->avatar;

        $this->assertStringStartsWith('avatars/', $storedPath);
        $this->assertSame($storedPath, $response->json('data.avatar'));
        $this->assertSame("http://localhost/storage/{$storedPath}", $response->json('data.profile_photo'));
        Storage::disk('public')->assertExists($storedPath);
    }
}
