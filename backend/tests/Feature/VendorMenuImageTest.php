<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\Menu;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class VendorMenuImageTest extends TestCase
{
    use RefreshDatabase;

    private User $vendorUser;

    private Vendor $vendor;

    private Category $category;

    private Ingredient $ingredient;

    protected function setUp(): void
    {
        parent::setUp();

        Storage::fake('public');

        // Create roles
        $vendorRole = Role::create(['name' => 'vendor', 'slug' => 'vendor']);

        // Create vendor user and vendor
        $this->vendorUser = User::factory()->create(['role_id' => $vendorRole->id]);
        $this->vendor = Vendor::create([
            'user_id' => $this->vendorUser->id,
            'name' => 'Test Shop',
            'slug' => 'test-shop',
            'description' => 'Test Description',
            'is_active' => true,
        ]);

        $this->category = Category::create([
            'name' => 'Main Dishes',
            'slug' => 'main-dishes',
        ]);
        $ingredientCategory = IngredientCategory::create(['name' => 'General']);
        $this->ingredient = Ingredient::create([
            'category_id' => $ingredientCategory->id,
            'name' => 'Noodles',
            'base_unit' => 'g',
            'display_unit' => 'g',
            'weight_per_unit' => 1,
            'calories_100g' => 138,
            'protein_100g' => 4.5,
            'carbs_100g' => 25,
            'fat_100g' => 2,
            'sugar_100g' => 1,
            'sodium_100g' => 5,
            'nutrition_source' => 'USDA',
            'is_active' => true,
        ]);
    }

    public function test_vendor_can_create_menu_with_image_upload()
    {
        $file = UploadedFile::fake()->create('menu_item.jpg', 100, 'image/jpeg');

        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/menus', [
                'vendor_id' => $this->vendor->id,
                'category_id' => $this->category->id,
                'name' => 'Pad Thai',
                'description' => 'Delicious stir-fried noodles',
                'price' => 85.00,
                'cook_time_minutes' => 12,
                'is_available' => true,
                'image' => $file,
                'ingredients' => $this->recipeRows(),
            ]);

        $response->assertStatus(201)
            ->assertJsonPath('data.name', 'Pad Thai');

        $this->assertStringStartsWith('menus/', $response->json('data.image'));
        $this->assertStringStartsWith('http://localhost/api/media/menus/', $response->json('data.image_url'));
        $this->assertSame($response->json('data.image_url'), $response->json('data.thumbnail'));

        $menu = Menu::first();
        $this->assertNotNull($menu->image);
        Storage::disk('public')->assertExists($menu->image);
    }

    public function test_vendor_can_update_menu_image_and_old_image_is_deleted()
    {
        // 1. Create with original image
        $oldFile = UploadedFile::fake()->create('old_item.png', 100, 'image/png');
        $menu = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/menus', [
                'vendor_id' => $this->vendor->id,
                'category_id' => $this->category->id,
                'name' => 'Pad Thai',
                'description' => 'Delicious stir-fried noodles',
                'price' => 85.00,
                'cook_time_minutes' => 12,
                'is_available' => true,
                'image' => $oldFile,
                'ingredients' => $this->recipeRows(),
            ]);

        $oldImagePath = Menu::first()->image;
        Storage::disk('public')->assertExists($oldImagePath);

        // 2. Update with new image (using method spoofing POST + _method=PUT)
        $newFile = UploadedFile::fake()->create('new_item.webp', 100, 'image/webp');
        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/menus/'.Menu::first()->id, [
                '_method' => 'PUT',
                'vendor_id' => $this->vendor->id,
                'category_id' => $this->category->id,
                'name' => 'Pad Thai Special',
                'description' => 'Updated desc',
                'price' => 95.00,
                'cook_time_minutes' => 15,
                'is_available' => true,
                'image' => $newFile,
            ]);

        $response->assertStatus(200);

        $newImagePath = Menu::first()->image;
        $this->assertNotEquals($oldImagePath, $newImagePath);
        Storage::disk('public')->assertExists($newImagePath);
        Storage::disk('public')->assertMissing($oldImagePath);
    }

    public function test_vendor_can_remove_menu_image()
    {
        // 1. Create with image
        $file = UploadedFile::fake()->create('item.jpg', 100, 'image/jpeg');
        $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/menus', [
                'vendor_id' => $this->vendor->id,
                'category_id' => $this->category->id,
                'name' => 'Pad Thai',
                'description' => 'Delicious stir-fried noodles',
                'price' => 85.00,
                'cook_time_minutes' => 12,
                'is_available' => true,
                'image' => $file,
                'ingredients' => $this->recipeRows(),
            ]);

        $menu = Menu::first();
        $imagePath = $menu->image;
        Storage::disk('public')->assertExists($imagePath);

        // 2. Set image to null to remove it
        $response = $this->actingAs($this->vendorUser)
            ->putJson("/api/vendor/menus/{$menu->id}", [
                'vendor_id' => $this->vendor->id,
                'category_id' => $this->category->id,
                'name' => 'Pad Thai',
                'price' => 85.00,
                'cook_time_minutes' => 12,
                'is_available' => true,
                'image' => null,
            ]);

        $response->assertStatus(200);
        $this->assertNull(Menu::first()->image);
        Storage::disk('public')->assertMissing($imagePath);
    }

    public function test_validation_rejects_invalid_images_and_large_files()
    {
        // Test file too large (6 MB)
        $largeFile = UploadedFile::fake()->create('heavy.jpg', 6000, 'image/jpeg');

        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/menus', [
                'vendor_id' => $this->vendor->id,
                'category_id' => $this->category->id,
                'name' => 'Pad Thai',
                'price' => 85.00,
                'cook_time_minutes' => 12,
                'image' => $largeFile,
            ]);

        $response->assertStatus(422);

        // Test invalid format (.gif)
        $gifFile = UploadedFile::fake()->create('animated.gif', 100, 'image/gif');

        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/menus', [
                'vendor_id' => $this->vendor->id,
                'category_id' => $this->category->id,
                'name' => 'Pad Thai',
                'price' => 85.00,
                'cook_time_minutes' => 12,
                'image' => $gifFile,
            ]);

        $response->assertStatus(422);
    }

    private function recipeRows(): array
    {
        return [[
            'ingredient_id' => $this->ingredient->id,
            'quantity' => 100,
            'unit' => 'g',
        ]];
    }
}
