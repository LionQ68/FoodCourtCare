<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Food;
use App\Models\FoodVersion;
use App\Models\HealthProfile;
use App\Models\Nutrition;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CartNutritionPreviewTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private VendorMenu $menu;

    protected function setUp(): void
    {
        parent::setUp();

        $role = Role::create(['name' => 'customer', 'slug' => 'customer']);
        $this->user = User::factory()->create(['role_id' => $role->id]);

        HealthProfile::create([
            'user_id' => $this->user->id,
            'age' => 25,
            'weight' => 50,
            'height' => 160,
            'bmi' => 19.5,
            'gender' => 'female',
            'activity_level' => 'moderately_active',
        ]);

        $category = Category::create(['name' => 'อาหารตามสั่ง', 'slug' => 'made-to-order']);
        $food = Food::create([
            'name' => 'ผัดไทย',
            'slug' => 'pad-thai',
            'category_id' => $category->id,
            'description' => 'ผัดไทยกุ้งสด',
        ]);

        $vendorRole = Role::create(['name' => 'vendor', 'slug' => 'vendor']);
        $owner = User::factory()->create(['role_id' => $vendorRole->id]);
        $vendor = Vendor::create([
            'owner_id' => $owner->id,
            'name' => 'ผัดไทยโบราณ',
            'shop_name' => 'ผัดไทยโบราณ',
            'slug' => 'pad-thai-boran',
            'phone' => '0812345678',
            'building' => 'A',
            'booth_number' => '10',
            'opens_at' => '09:00',
            'closes_at' => '20:00',
            'category_id' => $category->id,
            'status' => 'approved',
        ]);

        $this->menu = VendorMenu::create([
            'vendor_id' => $vendor->id,
            'food_id' => $food->id,
            'price' => 50.0,
            'cook_time_minutes' => 10,
            'is_available' => true,
            'status' => 'approved',
            'stock' => 100,
            'daily_limit' => 100,
        ]);

        $nutrition = Nutrition::create([
            'calories' => 350,
            'protein' => 10,
            'carbs' => 45,
            'fat' => 15,
            'sugar' => 5,
            'sodium' => 400,
        ]);

        FoodVersion::create([
            'food_id' => $food->id,
            'version' => 1,
            'nutrition_id' => $nutrition->id,
            'is_active' => true,
        ]);
    }

    public function test_cart_nutrition_preview()
    {
        $response = $this->actingAs($this->user)
            ->postJson('/api/cart/nutrition-preview', [
                'items' => [
                    [
                        'menu_id' => $this->menu->id,
                        'quantity' => 2,
                    ],
                ],
            ]);

        $response->assertStatus(200)
            ->assertJsonStructure([
                'today' => ['calories', 'protein', 'carbohydrate', 'fat', 'sugar', 'sodium'],
                'cart' => ['calories', 'protein', 'carbohydrate', 'fat', 'sugar', 'sodium'],
                'after_order' => ['calories', 'protein', 'carbohydrate', 'fat', 'sugar', 'sodium'],
                'goal' => ['calories', 'protein', 'carbohydrate', 'fat', 'sugar', 'sodium'],
                'score',
                'recommendations',
            ]);

        // Cart values check:
        // quantity = 2, calories = 350 * 2 = 700
        $response->assertJsonPath('cart.calories', 700);
        $response->assertJsonPath('cart.protein', 20);
        $response->assertJsonPath('cart.carbohydrate', 90);
        $response->assertJsonPath('cart.fat', 30);
        $response->assertJsonPath('cart.sugar', 10);
        $response->assertJsonPath('cart.sodium', 800);
    }
}
