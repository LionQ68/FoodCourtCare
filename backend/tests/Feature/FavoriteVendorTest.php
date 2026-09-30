<?php

namespace Tests\Feature;

use App\Models\Favorite;
use App\Models\FavoriteVendor;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class FavoriteVendorTest extends TestCase
{
    use RefreshDatabase;

    public function test_user_can_add_favorite_vendor(): void
    {
        $user = User::factory()->create();
        $vendor = Vendor::factory()->create(['is_active' => true]);

        Sanctum::actingAs($user);

        $response = $this->postJson('/api/favorite-vendors', [
            'vendor_id' => $vendor->id,
        ]);

        $response->assertStatus(201)
            ->assertJsonPath('data.vendor_id', $vendor->id)
            ->assertJsonPath('data.vendor.id', $vendor->id);

        $this->assertDatabaseHas('favorite_vendors', [
            'user_id' => $user->id,
            'vendor_id' => $vendor->id,
        ]);
    }

    public function test_adding_favorite_vendor_is_idempotent(): void
    {
        $user = User::factory()->create();
        $vendor = Vendor::factory()->create(['is_active' => true]);

        Sanctum::actingAs($user);

        $this->postJson('/api/favorite-vendors', ['vendor_id' => $vendor->id])->assertStatus(201);
        $this->postJson('/api/favorite-vendors', ['vendor_id' => $vendor->id])->assertSuccessful();

        $this->assertEquals(1, FavoriteVendor::where('user_id', $user->id)->where('vendor_id', $vendor->id)->count());
    }

    public function test_user_can_list_favorite_vendors_and_inactive_are_hidden(): void
    {
        $user = User::factory()->create();
        $activeVendor = Vendor::factory()->create(['is_active' => true, 'name' => 'Active Shop']);
        $inactiveVendor = Vendor::factory()->create(['is_active' => false, 'name' => 'Inactive Shop']);

        FavoriteVendor::create(['user_id' => $user->id, 'vendor_id' => $activeVendor->id]);
        FavoriteVendor::create(['user_id' => $user->id, 'vendor_id' => $inactiveVendor->id]);

        Sanctum::actingAs($user);

        $response = $this->getJson('/api/favorite-vendors');

        $response->assertStatus(200);
        $data = $response->json('data');

        $this->assertCount(1, $data);
        $this->assertEquals($activeVendor->id, $data[0]['vendor_id']);
    }

    public function test_user_can_delete_own_favorite_vendor(): void
    {
        $user = User::factory()->create();
        $vendor = Vendor::factory()->create(['is_active' => true]);

        $fav = FavoriteVendor::create(['user_id' => $user->id, 'vendor_id' => $vendor->id]);

        Sanctum::actingAs($user);

        // Delete by favorite row ID
        $response = $this->deleteJson('/api/favorite-vendors/'.$fav->id);
        $response->assertNoContent();

        $this->assertDatabaseMissing('favorite_vendors', ['id' => $fav->id]);

        // Also test delete by vendor_id directly
        FavoriteVendor::create(['user_id' => $user->id, 'vendor_id' => $vendor->id]);
        $response2 = $this->deleteJson('/api/favorite-vendors/'.$vendor->id);
        $response2->assertNoContent();

        $this->assertDatabaseMissing('favorite_vendors', ['user_id' => $user->id, 'vendor_id' => $vendor->id]);
    }

    public function test_user_cannot_delete_another_users_favorite_vendor(): void
    {
        $user1 = User::factory()->create();
        $user2 = User::factory()->create();
        $vendor = Vendor::factory()->create(['is_active' => true]);

        $fav = FavoriteVendor::create(['user_id' => $user1->id, 'vendor_id' => $vendor->id]);

        Sanctum::actingAs($user2);

        $response = $this->deleteJson('/api/favorite-vendors/'.$fav->id);
        $response->assertStatus(403);

        $this->assertDatabaseHas('favorite_vendors', ['id' => $fav->id]);
    }

    public function test_favorite_vendors_are_independent_of_food_favorites(): void
    {
        $user = User::factory()->create();
        $vendor = Vendor::factory()->create(['is_active' => true]);
        $menu = VendorMenu::factory()->create(['vendor_id' => $vendor->id]);

        // User favorites a food menu item
        Favorite::create(['user_id' => $user->id, 'vendor_menu_id' => $menu->id]);

        Sanctum::actingAs($user);

        // Favorite vendors list should be EMPTY because user has NOT favorited the vendor
        $response = $this->getJson('/api/favorite-vendors');
        $response->assertStatus(200);
        $this->assertCount(0, $response->json('data'));
    }
}
