<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Food;
use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\Menu;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminMenuTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    private User $user;

    private Vendor $vendor;

    private Category $category;

    protected function setUp(): void
    {
        parent::setUp();

        // Setup roles
        $adminRole = Role::create(['name' => 'Admin', 'slug' => 'admin']);
        $memberRole = Role::create(['name' => 'Member', 'slug' => 'member']);
        $vendorRole = Role::create(['name' => 'Vendor', 'slug' => 'vendor']);

        // Setup users
        $this->admin = User::create([
            'role_id' => $adminRole->id,
            'name' => 'Admin User',
            'email' => 'admin@foodcourtcare.test',
            'phone' => '0810000000',
            'password' => bcrypt('password'),
        ]);

        $this->user = User::create([
            'role_id' => $memberRole->id,
            'name' => 'Member User',
            'email' => 'member@foodcourtcare.test',
            'phone' => '0820000000',
            'password' => bcrypt('password'),
        ]);

        $vendorUser = User::create([
            'role_id' => $vendorRole->id,
            'name' => 'Vendor Owner',
            'email' => 'vendor@foodcourtcare.test',
            'phone' => '0830000000',
            'password' => bcrypt('password'),
        ]);

        // Setup vendor
        $this->vendor = Vendor::create([
            'user_id' => $vendorUser->id,
            'name' => 'Test Vendor',
            'slug' => 'test-vendor',
            'description' => 'Test Vendor Description',
            'phone' => '0830000000',
            'building' => 'Zone A',
            'booth_number' => 'A-1',
            'is_open' => true,
            'is_active' => true,
        ]);

        // Setup category
        $this->category = Category::create([
            'name' => 'Test Category',
            'slug' => 'test-category',
            'is_active' => true,
        ]);
    }

    public function test_guest_and_non_admin_cannot_access_admin_menus()
    {
        // Guest
        $response = $this->getJson('/api/admin/menus');
        $response->assertStatus(401);

        // Member
        $response = $this->actingAs($this->user)->getJson('/api/admin/menus');
        $response->assertStatus(403);
    }

    public function test_admin_can_list_menus_with_filters()
    {
        $food = Food::create([
            'category_id' => $this->category->id,
            'name' => 'Test Dish',
            'slug' => 'test-dish',
        ]);

        $menu = Menu::create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'price' => 50.00,
            'cook_time_minutes' => 10,
            'is_available' => true,
            'status' => 'active',
        ]);

        $response = $this->actingAs($this->admin)->getJson('/api/admin/menus');
        $response->assertStatus(200);
        $response->assertJsonFragment([
            'name' => 'Test Dish',
            'price' => '50.00',
        ]);
    }

    public function test_admin_can_show_menu_details()
    {
        $food = Food::create([
            'category_id' => $this->category->id,
            'name' => 'Test Dish Detail',
            'slug' => 'test-dish-detail',
        ]);

        $menu = Menu::create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'price' => 45.00,
            'cook_time_minutes' => 8,
            'is_available' => true,
            'status' => 'active',
        ]);

        $response = $this->actingAs($this->admin)->getJson("/api/admin/menus/{$menu->id}");
        $response->assertStatus(200);
        $response->assertJsonFragment([
            'name' => 'Test Dish Detail',
            'price' => '45.00',
        ]);
    }

    private function pendingMenu(): Menu
    {
        $food = Food::create([
            'category_id' => $this->category->id,
            'name' => 'Pending Dish', 'slug' => 'pending-dish',
            'default_image' => 'media/menus/test.jpg',
        ]);
        return Menu::create([
            'vendor_id' => $this->vendor->id, 'food_id' => $food->id,
            'price' => 50, 'cook_time_minutes' => 8, 'status' => 'active',
            'approval_status' => 'pending', 'is_available' => true, 'image' => '',
        ]);
    }

    public function test_admin_cannot_create_edit_or_soft_delete_menus(): void
    {
        $menu = $this->pendingMenu();
        $this->actingAs($this->admin)->postJson('/api/admin/menus', [])->assertForbidden();
        $this->putJson("/api/admin/menus/{$menu->id}", ['price' => 999])->assertForbidden();
        $this->deleteJson("/api/admin/menus/{$menu->id}")->assertForbidden();
        $this->assertSame('50.00', $menu->fresh()->price);
        $this->assertNull($menu->fresh()->deleted_at);
    }

    public function test_approval_controls_visibility_and_cannot_be_bypassed_by_vendor(): void
    {
        $menu = $this->pendingMenu();
        $this->assertFalse($menu->fresh()->is_available);
        $this->getJson("/api/menus/{$menu->id}")->assertNotFound();
        $this->actingAs($this->vendor->owner)->putJson("/api/vendor/menus/{$menu->id}", [
            'is_available' => true, 'approval_status' => 'approved',
        ])->assertOk();
        $this->assertSame('pending', $menu->fresh()->approval_status);
        $this->assertFalse($menu->fresh()->is_available);
        $this->patchJson("/api/admin/menus/{$menu->id}/status", ['status' => 'approved'])->assertForbidden();
        $this->actingAs($this->admin)->patchJson("/api/admin/menus/{$menu->id}/status", ['status' => 'active'])->assertUnprocessable();
        $this->patchJson("/api/admin/menus/{$menu->id}/status", ['status' => 'approved'])
            ->assertOk()->assertJsonPath('data.approval_status', 'approved');
        $this->assertTrue($menu->fresh()->is_available);
        $this->getJson("/api/menus/{$menu->id}")->assertOk();
        $this->patchJson("/api/admin/menus/{$menu->id}/status", ['status' => 'rejected'])
            ->assertOk()->assertJsonPath('data.approval_status', 'rejected');
        $this->assertFalse($menu->fresh()->is_available);
        $this->assertNull($menu->fresh()->deleted_at);
    }

    public function test_admin_filter_and_image_fallback(): void
    {
        $menu = $this->pendingMenu();
        $this->actingAs($this->admin)->getJson('/api/admin/menus?status=pending')
            ->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.image', 'media/menus/test.jpg')
            ->assertJsonPath('data.0.image_url', 'http://localhost/api/media/media/menus/test.jpg');
        $this->getJson('/api/admin/menus?status=approved')->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_vendor_submission_starts_pending_even_if_payload_requests_approval(): void
    {
        $category = IngredientCategory::create(['name' => 'Recipe']);
        $ingredient = Ingredient::create([
            'category_id' => $category->id, 'name' => 'Rice', 'base_unit' => 'g',
            'calories_100g' => 130, 'protein_100g' => 3, 'carbs_100g' => 28,
            'fat_100g' => 1, 'sugar_100g' => 0, 'sodium_100g' => 1,
        ]);
        $response = $this->actingAs($this->vendor->owner)->postJson('/api/vendor/menus', [
            'category_id' => $this->category->id, 'name' => 'New Vendor Dish',
            'price' => 45, 'cook_time_minutes' => 5,
            'approval_status' => 'approved', 'is_available' => true,
            'ingredients' => [['ingredient_id' => $ingredient->id, 'quantity' => 100, 'unit' => 'g']],
        ])->assertCreated()->assertJsonPath('data.approval_status', 'pending')
            ->assertJsonPath('data.is_available', false);
        $this->getJson('/api/menus?all=true')->assertJsonMissing(['id' => $response->json('data.id'), 'name' => 'New Vendor Dish']);
    }

    public function test_vendor_can_list_and_restore_own_soft_deleted_menu(): void
    {
        $food = Food::create([
            'category_id' => $this->category->id,
            'name' => 'Recoverable Dish',
            'slug' => 'recoverable-dish',
        ]);
        $menu = Menu::create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'price' => 60,
            'cook_time_minutes' => 8,
            'is_available' => true,
            'status' => 'active',
            'approval_status' => 'approved',
        ]);

        $this->actingAs($this->vendor->owner)
            ->deleteJson("/api/vendor/menus/{$menu->id}")
            ->assertNoContent();

        $this->assertSoftDeleted('vendor_menus', ['id' => $menu->id]);
        $this->getJson('/api/vendor/menus')->assertJsonMissing(['id' => $menu->id]);
        $this->getJson('/api/vendor/menus/trash')
            ->assertOk()
            ->assertJsonPath('data.0.id', $menu->id)
            ->assertJsonPath('data.0.name', 'Recoverable Dish');

        $this->patchJson("/api/vendor/menus/{$menu->id}/restore")
            ->assertOk()
            ->assertJsonPath('data.id', $menu->id)
            ->assertJsonPath('data.is_available', false);

        $this->assertDatabaseHas('vendor_menus', [
            'id' => $menu->id,
            'deleted_at' => null,
            'is_available' => false,
        ]);
    }
}
