<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Food;
use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\Nutrition;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RecipeNutritionCalculationTest extends TestCase
{
    use RefreshDatabase;

    private User $vendorUser;

    private Vendor $vendor;

    private Ingredient $chicken;

    private Ingredient $oil;

    protected function setUp(): void
    {
        parent::setUp();

        // 1. Create vendor role and user
        $role = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $this->vendorUser = User::factory()->create(['role_id' => $role->id]);
        $this->vendor = Vendor::query()->create([
            'user_id' => $this->vendorUser->id,
            'name' => 'Test Kitchen',
            'slug' => 'test-kitchen',
            'is_open' => true,
            'is_active' => true,
        ]);

        // 2. Create a category
        $cat = IngredientCategory::firstOrCreate(['name' => 'General']);

        // 3. Create global ingredients
        $this->chicken = Ingredient::query()->create([
            'name' => 'อกไก่',
            'category_id' => $cat->id,
            'base_unit' => 'g',
            'display_unit' => 'piece',
            'weight_per_unit' => 1.0,
            'cost_per_unit' => 0.10,
            'calories_100g' => 165.00,
            'protein_100g' => 31.00,
            'carbs_100g' => 0.00,
            'fat_100g' => 3.60,
            'sugar_100g' => 0.00,
            'sodium_100g' => 74.00,
            'is_active' => true,
        ]);

        $this->oil = Ingredient::query()->create([
            'name' => 'น้ำมันพืช',
            'category_id' => $cat->id,
            'base_unit' => 'ml',
            'display_unit' => 'tablespoon',
            'weight_per_unit' => 15.0,
            'density_g_per_ml' => 0.92,
            'cost_per_unit' => 0.05,
            'calories_100g' => 884.00,
            'protein_100g' => 0.00,
            'carbs_100g' => 0.00,
            'fat_100g' => 100.00,
            'sugar_100g' => 0.00,
            'sodium_100g' => 0.00,
            'is_active' => true,
        ]);
    }

    public function test_vendor_can_search_ingredients(): void
    {
        $response = $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients/search?q=ไก่');

        $response->assertStatus(200)
            ->assertJsonPath('data.0.name', 'อกไก่')
            ->assertJsonPath('data.0.nutrition.calories', 165);
    }

    public function test_recipe_nutrition_preview(): void
    {
        $payload = [
            'servings' => 1,
            'ingredients' => [
                [
                    'ingredient_id' => $this->chicken->id,
                    'quantity' => 100, // 100g -> 165 kcal, 31g protein
                    'unit' => 'g',
                    'loss_percent' => 0.00,
                ],
                [
                    'ingredient_id' => $this->oil->id,
                    'quantity' => 1, // 1 tbsp (15g) -> 884 * 0.15 = 132.6 kcal, 15g fat
                    'unit' => 'tbsp',
                    'loss_percent' => 0.00,
                ],
            ],
        ];

        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/preview-nutrition', $payload);

        $response->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.nutrition.calories', 287)
            ->assertJsonPath('data.nutrition.protein', 31)
            ->assertJsonPath('data.nutrition.fat', 17.4)
            ->assertJsonPath('data.ingredient_contributions.1.converted_quantity_g', 13.8);
    }

    public function test_recipe_creation_recalculates_food_nutrition(): void
    {
        $category = Category::query()->create(['name' => 'Thai', 'slug' => 'thai']);
        $food = Food::query()->create([
            'category_id' => $category->id,
            'name' => 'ไก่ย่าง',
            'slug' => 'grilled-chicken',
        ]);
        VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'price' => 100,
            'cook_time_minutes' => 10,
            'is_available' => true,
        ]);

        $payload = [
            'food_id' => $food->id,
            'name' => 'สูตรไก่ย่างดั้งเดิม',
            'description' => 'สูตรอร่อย',
            'is_active' => true,
            'ingredients' => [
                [
                    'ingredient_id' => $this->chicken->id,
                    'quantity' => 200, // 200g -> 165 * 2 = 330 kcal
                    'unit' => 'g',
                    'loss_percent' => 10.00, // 10% loss -> 180g final -> 165 * 1.8 = 297 kcal, 31 * 1.8 = 55.8 protein
                ],
            ],
        ];

        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes', $payload);

        $response->assertStatus(200);

        // Fetch food active nutrition
        $food->refresh();
        $nutrition = $food->nutrition;

        $this->assertNotNull($nutrition);
        $this->assertEquals(297.00, $nutrition->calories);
        $this->assertEquals(55.80, $nutrition->protein);
    }
}
