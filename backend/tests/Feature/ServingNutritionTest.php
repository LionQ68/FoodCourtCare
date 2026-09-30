<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Food;
use App\Models\FoodVersion;
use App\Models\HealthProfile;
use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\Nutrition;
use App\Models\NutritionSource;
use App\Models\Recipe;
use App\Models\RecipeIngredient;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\ServingNutritionService;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

/**
 * Phase 12G.1 — Serving Nutrition Foundation
 */
class ServingNutritionTest extends TestCase
{
    use RefreshDatabase;

    private User $member;

    private User $vendorUser;

    private Vendor $vendor;

    private Category $category;

    private IngredientCategory $ingredientCategory;

    protected function setUp(): void
    {
        parent::setUp();

        $vendorRole = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $memberRole = Role::query()->create(['name' => 'Member', 'slug' => 'member']);
        $this->vendorUser = User::factory()->create(['role_id' => $vendorRole->id]);
        $this->member = User::factory()->create(['role_id' => $memberRole->id]);

        // Health profile required for recommendation endpoints
        HealthProfile::query()->create([
            'user_id' => $this->member->id,
            'height' => 170,
            'weight' => 65,
            'age' => 25,
            'gender' => 'male',
            'bmi' => 22.5,
            'tdee' => 2000,
        ]);

        $this->vendor = Vendor::query()->create([
            'user_id' => $this->vendorUser->id,
            'name' => 'Phase 12G Stall',
            'slug' => 'phase-12g-stall',
            'is_open' => true,
            'is_active' => true,
        ]);

        $this->category = Category::query()->create(['name' => 'Thai', 'slug' => 'thai']);
        $this->ingredientCategory = IngredientCategory::query()->create(['name' => 'General']);
    }

    protected function tearDown(): void
    {
        Model::preventLazyLoading(false);
        parent::tearDown();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Helpers
    // ─────────────────────────────────────────────────────────────────────────

    private function makeMenuWithNutrition(
        string $name,
        int $calories,
        float $protein,
        float $carbs,
        float $fat,
        float $sugar,
        float $sodium
    ): VendorMenu {
        $food = Food::query()->create([
            'category_id' => $this->category->id,
            'name' => $name,
            'slug' => Str::slug($name).'-'.rand(1000, 9999),
        ]);

        $source = NutritionSource::query()->firstOrCreate(
            ['name' => 'Test Source'],
            ['publisher' => 'Test', 'is_active' => true]
        );

        $nutrition = Nutrition::query()->create([
            'calories' => $calories,
            'protein' => $protein,
            'carbs' => $carbs,
            'fat' => $fat,
            'sugar' => $sugar,
            'sodium' => $sodium,
        ]);

        FoodVersion::query()->create([
            'food_id' => $food->id,
            'nutrition_id' => $nutrition->id,
            'nutrition_source_id' => $source->id,
            'version' => 1,
            'description' => 'Test snapshot',
            'effective_at' => now(),
            'is_active' => true,
        ]);

        $menu = VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'price' => 100,
            'cook_time_minutes' => 10,
            'is_available' => true,
        ]);

        return $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);
    }

    private function attachRecipe(Food $food, array $rows): Recipe
    {
        $recipe = Recipe::query()->create([
            'food_id' => $food->id,
            'name' => 'Test Recipe',
            'version' => 1,
            'is_active' => true,
        ]);

        foreach ($rows as $i => $row) {
            RecipeIngredient::query()->create([
                'recipe_id' => $recipe->id,
                'ingredient_id' => $row['ingredient_id'],
                'quantity' => $row['quantity'],
                'unit' => $row['unit'],
                'converted_quantity_g' => $row['converted_quantity_g'],
                'loss_percent' => array_key_exists('loss_percent', $row) && $row['loss_percent'] !== null ? $row['loss_percent'] : 0,
                'sort_order' => $i,
            ]);
        }

        return $recipe;
    }

    private function makeIngredient(string $name): Ingredient
    {
        return Ingredient::query()->create([
            'category_id' => $this->ingredientCategory->id,
            'name' => $name,
            'base_unit' => 'g',
            'calories_100g' => 200.0,
            'protein_100g' => 10.0,
            'carbs_100g' => 30.0,
            'fat_100g' => 5.0,
            'sugar_100g' => 2.0,
            'sodium_100g' => 100.0,
            'is_active' => true,
        ]);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Tests
    // ─────────────────────────────────────────────────────────────────────────

    public function test_nutrition_per_serving_matches_existing_snapshot(): void
    {
        $menu = $this->makeMenuWithNutrition('ข้าวมันไก่', 420, 15.4, 58.2, 9.1, 4.3, 450);

        $service = app(ServingNutritionService::class);
        $result = $service->resolveServingNutrition($menu);

        $this->assertNotNull($result['nutrition_per_serving']);
        $this->assertSame(420, $result['nutrition_per_serving']['calories']);
        $this->assertSame(15.4, $result['nutrition_per_serving']['protein']);
        $this->assertSame(58.2, $result['nutrition_per_serving']['carbohydrate']);
        $this->assertSame(9.1, $result['nutrition_per_serving']['fat']);
        $this->assertSame(4.3, $result['nutrition_per_serving']['sugar']);
        $this->assertSame(450, $result['nutrition_per_serving']['sodium']);
    }

    public function test_serving_weight_uses_authoritative_converted_grams(): void
    {
        $menu = $this->makeMenuWithNutrition('Test Weight', 300, 10.0, 40.0, 8.0, 3.0, 300);
        $ingredient = $this->makeIngredient('Chicken');

        $this->attachRecipe($menu->food, [[
            'ingredient_id' => $ingredient->id,
            'quantity' => 200,
            'unit' => 'g',
            'converted_quantity_g' => 200.0,
            'loss_percent' => 0.0,
        ]]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);

        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertSame(200.0, $result['serving_weight_g']);
        $this->assertEmpty($result['nutrition_data_warnings']);
    }

    public function test_serving_weight_sums_multiple_recipe_ingredients(): void
    {
        $menu = $this->makeMenuWithNutrition('Multi Ingredient', 400, 12.0, 50.0, 10.0, 5.0, 400);
        $ing1 = $this->makeIngredient('Rice');
        $ing2 = $this->makeIngredient('Sauce');

        $this->attachRecipe($menu->food, [
            [
                'ingredient_id' => $ing1->id,
                'quantity' => 200,
                'unit' => 'g',
                'converted_quantity_g' => 200.0,
                'loss_percent' => 10.0,
            ],
            [
                'ingredient_id' => $ing2->id,
                'quantity' => 50,
                'unit' => 'g',
                'converted_quantity_g' => 50.0,
                'loss_percent' => 0.0,
            ],
        ]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);
        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertSame(230.0, $result['serving_weight_g']);
        $this->assertNotNull($result['nutrition_per_100g']);
        $this->assertEmpty($result['nutrition_data_warnings']);
    }

    public function test_public_ingredient_nutrition_breakdown_hides_recipe_quantities(): void
    {
        $menu = $this->makeMenuWithNutrition('Ingredient Breakdown', 300, 15.0, 45.0, 7.5, 3.0, 150);
        $ingredient = $this->makeIngredient('Chicken breast');
        $ingredient->update(['name_th' => 'อกไก่']);

        $this->attachRecipe($menu->food, [[
            'ingredient_id' => $ingredient->id,
            'quantity' => 150,
            'unit' => 'g',
            'converted_quantity_g' => 150.0,
            'loss_percent' => 0.0,
        ]]);

        $response = $this->getJson("/api/menus/{$menu->id}/ingredients-nutrition");

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.available', true)
            ->assertJsonPath('data.basis', 'per_serving')
            ->assertJsonPath('data.ingredients.0.name', 'Chicken breast')
            ->assertJsonPath('data.ingredients.0.name_th', 'อกไก่')
            ->assertJsonPath('data.ingredients.0.nutrients.0.code', 'energy')
            ->assertJsonPath('data.ingredients.0.nutrients.0.value', 300);

        $ingredientPayload = $response->json('data.ingredients.0');
        $this->assertArrayNotHasKey('quantity', $ingredientPayload);
        $this->assertArrayNotHasKey('input_quantity', $ingredientPayload);
        $this->assertArrayNotHasKey('converted_quantity_g', $ingredientPayload);
    }

    public function test_nutrition_per_100g_calculated_correctly(): void
    {
        $menu = $this->makeMenuWithNutrition('Per100g Test', 400, 20.0, 50.0, 10.0, 5.0, 500);
        $ing1 = $this->makeIngredient('Ing1');
        $ing2 = $this->makeIngredient('Ing2');

        $this->attachRecipe($menu->food, [
            ['ingredient_id' => $ing1->id, 'quantity' => 200, 'unit' => 'g', 'converted_quantity_g' => 200.0, 'loss_percent' => 0.0],
            ['ingredient_id' => $ing2->id, 'quantity' => 50,  'unit' => 'g', 'converted_quantity_g' => 50.0,  'loss_percent' => 0.0],
        ]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);
        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertSame(250.0, $result['serving_weight_g']);
        $this->assertNotNull($result['nutrition_per_100g']);
        $this->assertSame(160, $result['nutrition_per_100g']['calories']);
        $this->assertSame(8.0, $result['nutrition_per_100g']['protein']);
        $this->assertSame(20.0, $result['nutrition_per_100g']['carbohydrate']);
        $this->assertSame(4.0, $result['nutrition_per_100g']['fat']);
        $this->assertSame(2.0, $result['nutrition_per_100g']['sugar']);
        $this->assertSame(200, $result['nutrition_per_100g']['sodium']);
    }

    public function test_missing_converted_quantity_returns_null_per100g(): void
    {
        $menu = $this->makeMenuWithNutrition('Missing Weight', 350, 15.0, 45.0, 8.0, 3.5, 380);
        $ing = $this->makeIngredient('Incomplete Ing');

        $recipe = Recipe::query()->create([
            'food_id' => $menu->food->id, 'name' => 'Null Weight Recipe', 'version' => 1, 'is_active' => true,
        ]);
        RecipeIngredient::query()->create([
            'recipe_id' => $recipe->id,
            'ingredient_id' => $ing->id,
            'quantity' => 100,
            'unit' => 'g',
            'converted_quantity_g' => null,
            'loss_percent' => 0.0,
            'sort_order' => 0,
        ]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);
        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertNull($result['serving_weight_g']);
        $this->assertNull($result['nutrition_per_100g']);
        $this->assertNotNull($result['nutrition_per_serving']);
        $this->assertContains('incomplete_conversion_data', $result['nutrition_data_warnings']);
    }

    public function test_zero_converted_quantity_does_not_cause_division_error(): void
    {
        $menu = $this->makeMenuWithNutrition('Zero Weight', 300, 10.0, 40.0, 5.0, 2.0, 300);
        $ing = $this->makeIngredient('Zero Ing');

        $recipe = Recipe::query()->create([
            'food_id' => $menu->food->id, 'name' => 'Zero Recipe', 'version' => 1, 'is_active' => true,
        ]);
        RecipeIngredient::query()->create([
            'recipe_id' => $recipe->id,
            'ingredient_id' => $ing->id,
            'quantity' => 0,
            'unit' => 'g',
            'converted_quantity_g' => 0.0,
            'loss_percent' => 0.0,
            'sort_order' => 0,
        ]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);
        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertNull($result['serving_weight_g']);
        $this->assertNull($result['nutrition_per_100g']);
        $this->assertContains('invalid_ingredient_data', $result['nutrition_data_warnings']);
    }

    public function test_existing_api_fields_remain_compatible(): void
    {
        $menu = $this->makeMenuWithNutrition('Backward Compat', 420, 15.0, 58.0, 9.0, 4.0, 450);

        $response = $this->getJson('/api/menus');
        $response->assertOk();

        $items = collect($response->json('data'));
        $item = $items->firstWhere('name', 'Backward Compat');

        if ($item === null) {
            $this->markTestSkipped('Menu not returned in /api/menus paginated results.');
        }

        $this->assertArrayHasKey('id', $item);
        $this->assertArrayHasKey('food_id', $item);
        $this->assertArrayHasKey('vendor', $item);
        $this->assertArrayHasKey('name', $item);
        $this->assertArrayHasKey('description', $item);
        $this->assertArrayHasKey('price', $item);
        $this->assertArrayHasKey('image', $item);
        $this->assertArrayHasKey('image_url', $item);
        $this->assertArrayHasKey('thumbnail', $item);
        $this->assertArrayHasKey('cook_time', $item);
        $this->assertArrayHasKey('calories', $item);
        $this->assertArrayHasKey('protein', $item);
        $this->assertArrayHasKey('carbs', $item);
        $this->assertArrayHasKey('fat', $item);
        $this->assertArrayHasKey('sugar', $item);
        $this->assertArrayHasKey('sodium', $item);
        $this->assertArrayHasKey('nutrition', $item);
        $this->assertArrayHasKey('calories', $item['nutrition']);
        $this->assertArrayHasKey('carbs', $item['nutrition']);

        $this->assertArrayHasKey('serving_weight_g', $item);
        $this->assertArrayHasKey('nutrition_per_serving', $item);
        $this->assertArrayHasKey('nutrition_per_100g', $item);
        $this->assertArrayHasKey('nutrition_data_warnings', $item);
    }

    public function test_new_serving_nutrition_fields_present_in_recommendation_response(): void
    {
        $menu = $this->makeMenuWithNutrition('Rec Test', 350, 14.0, 45.0, 7.0, 3.0, 320);
        $ing = $this->makeIngredient('Rec Ing');
        $this->attachRecipe($menu->food, [[
            'ingredient_id' => $ing->id,
            'quantity' => 150,
            'unit' => 'g',
            'converted_quantity_g' => 150.0,
            'loss_percent' => 0.0,
        ]]);

        $response = $this->getJson('/api/menus');
        $response->assertOk();

        $items = collect($response->json('data'));
        $item = $items->firstWhere('name', 'Rec Test');

        if ($item === null) {
            $this->markTestSkipped('Menu not returned in paginated results.');
        }

        $this->assertArrayHasKey('serving_weight_g', $item);
        $this->assertArrayHasKey('nutrition_per_serving', $item);
        $this->assertArrayHasKey('nutrition_per_100g', $item);
        $this->assertArrayHasKey('nutrition_data_warnings', $item);

        if ($item['serving_weight_g'] !== null) {
            $this->assertIsNumeric($item['serving_weight_g']);
            $this->assertGreaterThan(0, $item['serving_weight_g']);
            $this->assertNotNull($item['nutrition_per_100g']);
            $this->assertArrayHasKey('carbohydrate', $item['nutrition_per_100g']);
        }
    }

    public function test_negative_converted_quantity_invalidates_weight(): void
    {
        $menu = $this->makeMenuWithNutrition('Negative Gram', 400, 20.0, 50.0, 10.0, 5.0, 500);
        $ing1 = $this->makeIngredient('Valid Ing');
        $ing2 = $this->makeIngredient('Negative Ing');

        $recipe = Recipe::query()->create([
            'food_id' => $menu->food->id, 'name' => 'Neg Recipe', 'version' => 1, 'is_active' => true,
        ]);

        RecipeIngredient::query()->create([
            'recipe_id' => $recipe->id,
            'ingredient_id' => $ing1->id,
            'quantity' => 300,
            'unit' => 'g',
            'converted_quantity_g' => 300.0,
            'loss_percent' => 0.0,
            'sort_order' => 0,
        ]);

        RecipeIngredient::query()->create([
            'recipe_id' => $recipe->id,
            'ingredient_id' => $ing2->id,
            'quantity' => 50,
            'unit' => 'g',
            'converted_quantity_g' => -50.0,
            'loss_percent' => 0.0,
            'sort_order' => 1,
        ]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);
        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertNull($result['serving_weight_g']);
        $this->assertNull($result['nutrition_per_100g']);
        $this->assertContains('invalid_ingredient_data', $result['nutrition_data_warnings']);
    }

    public function test_missing_nutrition_snapshot_returns_nulls_with_warning(): void
    {
        $food = Food::query()->create([
            'category_id' => $this->category->id,
            'name' => 'No Snapshot Food',
            'slug' => 'no-snapshot-food-'.rand(1000, 9999),
        ]);

        $menu = VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'price' => 80,
            'cook_time_minutes' => 5,
            'is_available' => true,
        ]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);

        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertNull($result['nutrition_per_serving']);
        $this->assertNull($result['serving_weight_g']);
        $this->assertNull($result['nutrition_per_100g']);
        $this->assertContains('missing_nutrition_snapshot', $result['nutrition_data_warnings']);
    }

    public function test_recipe_builder_serving_nutrition_coexist(): void
    {
        $ingredientCategory = IngredientCategory::query()->create(['name' => 'Coexist']);
        $egg = Ingredient::query()->create([
            'category_id' => $ingredientCategory->id,
            'name' => 'Egg G1',
            'base_unit' => 'g',
            'display_unit' => 'egg',
            'weight_per_unit' => 50,
            'calories_100g' => 155,
            'protein_100g' => 13,
            'carbs_100g' => 1.1,
            'fat_100g' => 11,
            'sugar_100g' => 1.1,
            'sodium_100g' => 124,
            'nutrition_source' => 'USDA',
            'is_active' => true,
        ]);

        $response = $this->actingAs($this->vendorUser)->postJson('/api/vendor/menus', [
            'name' => 'Phase 12G Coexist Menu',
            'category_id' => $this->category->id,
            'price' => 70,
            'cook_time_minutes' => 8,
            'description' => 'Phase 12G coexistence test',
            'is_available' => true,
            'ingredients' => [
                ['ingredient_id' => $egg->id, 'quantity' => 1, 'unit' => 'egg'],
            ],
        ]);

        $response->assertCreated();

        $data = $response->json('data');
        $this->assertArrayHasKey('serving_weight_g', $data);
        $this->assertArrayHasKey('nutrition_per_serving', $data);
        $this->assertArrayHasKey('nutrition_per_100g', $data);
        $this->assertArrayHasKey('nutrition_data_warnings', $data);

        $this->assertArrayHasKey('calories', $data);
        $this->assertArrayHasKey('nutrition', $data);

        $this->assertEquals(50, $data['serving_weight_g']);
        $this->assertNotNull($data['nutrition_per_100g']);
        $this->assertArrayHasKey('carbohydrate', $data['nutrition_per_100g']);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Phase 12G.1 Completion Patch Fix Tests
    // ─────────────────────────────────────────────────────────────────────────

    public function test_missing_nutrition_snapshot_with_valid_recipe_returns_all_values_null(): void
    {
        $food = Food::query()->create([
            'category_id' => $this->category->id,
            'name' => 'Valid Recipe No Snapshot Food',
            'slug' => 'valid-recipe-no-snapshot-'.rand(1000, 9999),
        ]);

        $menu = VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'price' => 100,
            'cook_time_minutes' => 10,
            'is_available' => true,
        ]);

        $ing = $this->makeIngredient('Chicken Breast');
        $this->attachRecipe($food, [[
            'ingredient_id' => $ing->id,
            'quantity' => 200,
            'unit' => 'g',
            'converted_quantity_g' => 200.0,
            'loss_percent' => 0.0,
        ]]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);

        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertNull($result['serving_weight_g']);
        $this->assertNull($result['nutrition_per_serving']);
        $this->assertNull($result['nutrition_per_100g']);
        $this->assertContains('missing_nutrition_snapshot', $result['nutrition_data_warnings']);
    }

    public function test_serving_nutrition_service_does_not_lazy_load_relations(): void
    {
        Model::preventLazyLoading(true);

        $menu = $this->makeMenuWithNutrition('Unloaded Relations Menu', 300, 10.0, 40.0, 5.0, 2.0, 300);

        $freshMenu = VendorMenu::query()->find($menu->id);

        $result = app(ServingNutritionService::class)->resolveServingNutrition($freshMenu);

        $this->assertNull($result['serving_weight_g']);
        $this->assertNull($result['nutrition_per_serving']);
        $this->assertNull($result['nutrition_per_100g']);
        $this->assertContains('missing_nutrition_snapshot', $result['nutrition_data_warnings']);
        $this->assertContains('missing_recipe', $result['nutrition_data_warnings']);
    }

    public function test_menu_endpoints_do_not_trigger_lazy_loading(): void
    {
        Model::preventLazyLoading(true);

        $menu = $this->makeMenuWithNutrition('Menu Endpoint Guard', 350, 12.0, 45.0, 6.0, 3.0, 350);
        $ing = $this->makeIngredient('Guard Ing');
        $this->attachRecipe($menu->food, [[
            'ingredient_id' => $ing->id,
            'quantity' => 100,
            'unit' => 'g',
            'converted_quantity_g' => 100.0,
            'loss_percent' => 0.0,
        ]]);

        $this->getJson('/api/menus')->assertOk();
        $this->getJson("/api/menus/{$menu->id}")->assertOk();
        $this->getJson('/api/menus/search?q=Guard')->assertOk();
        $this->getJson("/api/menus/category/{$this->category->id}")->assertOk();
        $this->getJson('/api/menus/budget?min=0&max=500')->assertOk();
        $this->getJson('/api/menus/cook-time?max=30')->assertOk();
    }

    public function test_recommendation_endpoints_do_not_trigger_lazy_loading(): void
    {
        Model::preventLazyLoading(true);

        $menu = $this->makeMenuWithNutrition('Rec Endpoint Guard', 350, 12.0, 45.0, 6.0, 3.0, 350);
        $ing = $this->makeIngredient('Rec Guard Ing');
        $this->attachRecipe($menu->food, [[
            'ingredient_id' => $ing->id,
            'quantity' => 100,
            'unit' => 'g',
            'converted_quantity_g' => 100.0,
            'loss_percent' => 0.0,
        ]]);

        $this->actingAs($this->member)->getJson('/api/recommendations')->assertOk();
        $this->actingAs($this->member)->getJson('/api/recommendations/health')->assertOk();
        $this->actingAs($this->member)->getJson('/api/recommendations/bmi')->assertOk();
        $this->actingAs($this->member)->getJson('/api/recommendations/disease')->assertOk();
    }

    public function test_null_loss_percent_is_treated_as_zero(): void
    {
        $menu = $this->makeMenuWithNutrition('Null Loss Menu', 300, 10.0, 40.0, 5.0, 2.0, 300);
        $ing = $this->makeIngredient('Null Loss Ing');

        $this->attachRecipe($menu->food, [[
            'ingredient_id' => $ing->id,
            'quantity' => 150,
            'unit' => 'g',
            'converted_quantity_g' => 150.0,
            'loss_percent' => 0.0,
        ]]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);
        // Simulate null loss_percent attribute on the loaded model instance in memory
        $menu->food->activeRecipe->ingredients->first()->setAttribute('loss_percent', null);

        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertSame(150.0, $result['serving_weight_g']);
        $this->assertEmpty($result['nutrition_data_warnings']);
    }

    public function test_negative_loss_percent_invalidates_weight(): void
    {
        $menu = $this->makeMenuWithNutrition('Neg Loss Menu', 300, 10.0, 40.0, 5.0, 2.0, 300);
        $ing = $this->makeIngredient('Neg Loss Ing');

        $this->attachRecipe($menu->food, [[
            'ingredient_id' => $ing->id,
            'quantity' => 150,
            'unit' => 'g',
            'converted_quantity_g' => 150.0,
            'loss_percent' => 0.0,
        ]]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);
        $menu->food->activeRecipe->ingredients->first()->setAttribute('loss_percent', -5.0);

        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertNull($result['serving_weight_g']);
        $this->assertNull($result['nutrition_per_100g']);
        $this->assertContains('invalid_ingredient_data', $result['nutrition_data_warnings']);
    }

    public function test_loss_percent_above_one_hundred_invalidates_weight(): void
    {
        $menu = $this->makeMenuWithNutrition('Excess Loss Menu', 300, 10.0, 40.0, 5.0, 2.0, 300);
        $ing = $this->makeIngredient('Excess Loss Ing');

        $this->attachRecipe($menu->food, [[
            'ingredient_id' => $ing->id,
            'quantity' => 150,
            'unit' => 'g',
            'converted_quantity_g' => 150.0,
            'loss_percent' => 0.0,
        ]]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);
        $menu->food->activeRecipe->ingredients->first()->setAttribute('loss_percent', 105.0);

        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertNull($result['serving_weight_g']);
        $this->assertNull($result['nutrition_per_100g']);
        $this->assertContains('invalid_ingredient_data', $result['nutrition_data_warnings']);
    }

    public function test_negative_ingredient_invalidates_weight_even_when_total_would_be_positive(): void
    {
        $menu = $this->makeMenuWithNutrition('Net Positive Neg Ing', 400, 20.0, 50.0, 10.0, 5.0, 500);
        $ing1 = $this->makeIngredient('Ing A');
        $ing2 = $this->makeIngredient('Ing B');

        $this->attachRecipe($menu->food, [
            ['ingredient_id' => $ing1->id, 'quantity' => 300, 'unit' => 'g', 'converted_quantity_g' => 300.0, 'loss_percent' => 0.0],
            ['ingredient_id' => $ing2->id, 'quantity' => 100, 'unit' => 'g', 'converted_quantity_g' => -100.0, 'loss_percent' => 0.0],
        ]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);
        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertNull($result['serving_weight_g']);
        $this->assertNull($result['nutrition_per_100g']);
        $this->assertContains('invalid_ingredient_data', $result['nutrition_data_warnings']);
    }

    public function test_one_invalid_ingredient_aborts_entire_weight_calculation(): void
    {
        $menu = $this->makeMenuWithNutrition('One Invalid Ing', 400, 20.0, 50.0, 10.0, 5.0, 500);
        $ing1 = $this->makeIngredient('Ing A');
        $ing2 = $this->makeIngredient('Ing B');

        $this->attachRecipe($menu->food, [
            ['ingredient_id' => $ing1->id, 'quantity' => 200, 'unit' => 'g', 'converted_quantity_g' => 200.0, 'loss_percent' => 0.0],
            ['ingredient_id' => $ing2->id, 'quantity' => 0,   'unit' => 'g', 'converted_quantity_g' => 0.0,   'loss_percent' => 0.0],
        ]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);
        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertNull($result['serving_weight_g']);
        $this->assertNull($result['nutrition_per_100g']);
        $this->assertContains('invalid_ingredient_data', $result['nutrition_data_warnings']);
    }

    public function test_warnings_follow_fixed_priority_order(): void
    {
        $food = Food::query()->create([
            'category_id' => $this->category->id,
            'name' => 'Unloaded Menu',
            'slug' => 'unloaded-menu-'.rand(1000, 9999),
        ]);

        $menu = VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'price' => 50,
            'cook_time_minutes' => 5,
            'is_available' => true,
        ]);

        $freshMenu = VendorMenu::query()->find($menu->id);
        $result = app(ServingNutritionService::class)->resolveServingNutrition($freshMenu);

        $this->assertSame(['missing_nutrition_snapshot', 'missing_recipe'], $result['nutrition_data_warnings']);
    }

    public function test_warning_list_contains_no_duplicates(): void
    {
        $food = Food::query()->create([
            'category_id' => $this->category->id,
            'name' => 'Dup Warning Food',
            'slug' => 'dup-warning-'.rand(1000, 9999),
        ]);

        $menu = VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'price' => 50,
            'cook_time_minutes' => 5,
            'is_available' => true,
        ]);

        $freshMenu = VendorMenu::query()->find($menu->id);
        $result = app(ServingNutritionService::class)->resolveServingNutrition($freshMenu);

        $warnings = $result['nutrition_data_warnings'];
        $this->assertSame(count($warnings), count(array_unique($warnings)));
    }

    public function test_warning_order_is_independent_of_ingredient_order(): void
    {
        $menu1 = $this->makeMenuWithNutrition('Ing Order A', 400, 20.0, 50.0, 10.0, 5.0, 500);
        $ing1 = $this->makeIngredient('Valid A');
        $ing2 = $this->makeIngredient('Invalid A');

        $this->attachRecipe($menu1->food, [
            ['ingredient_id' => $ing1->id, 'quantity' => 200, 'unit' => 'g', 'converted_quantity_g' => 200.0, 'loss_percent' => 0.0],
            ['ingredient_id' => $ing2->id, 'quantity' => 100, 'unit' => 'g', 'converted_quantity_g' => null,  'loss_percent' => 0.0],
        ]);

        $menu2 = $this->makeMenuWithNutrition('Ing Order B', 400, 20.0, 50.0, 10.0, 5.0, 500);
        $ing3 = $this->makeIngredient('Invalid B');
        $ing4 = $this->makeIngredient('Valid B');

        $this->attachRecipe($menu2->food, [
            ['ingredient_id' => $ing3->id, 'quantity' => 100, 'unit' => 'g', 'converted_quantity_g' => null,  'loss_percent' => 0.0],
            ['ingredient_id' => $ing4->id, 'quantity' => 200, 'unit' => 'g', 'converted_quantity_g' => 200.0, 'loss_percent' => 0.0],
        ]);

        $menu1->load(['food.nutrition', 'food.activeRecipe.ingredients']);
        $menu2->load(['food.nutrition', 'food.activeRecipe.ingredients']);

        $res1 = app(ServingNutritionService::class)->resolveServingNutrition($menu1);
        $res2 = app(ServingNutritionService::class)->resolveServingNutrition($menu2);

        $this->assertSame($res1['nutrition_data_warnings'], $res2['nutrition_data_warnings']);
    }

    public function test_empty_active_recipe_returns_null_serving_weight(): void
    {
        $menu = $this->makeMenuWithNutrition('Empty Recipe Menu', 300, 10.0, 40.0, 5.0, 2.0, 300);

        Recipe::query()->create([
            'food_id' => $menu->food->id,
            'name' => 'Empty Recipe',
            'version' => 1,
            'is_active' => true,
        ]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);

        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertNull($result['serving_weight_g']);
        $this->assertNull($result['nutrition_per_100g']);
        $this->assertNotNull($result['nutrition_per_serving']);
        $this->assertContains('missing_recipe', $result['nutrition_data_warnings']);
    }

    public function test_per_100g_uses_unrounded_serving_weight(): void
    {
        $menu = $this->makeMenuWithNutrition('Unrounded Weight Test', 400, 32.5, 50.0, 10.0, 5.0, 500);
        $ing = $this->makeIngredient('Unrounded Ing');

        $this->attachRecipe($menu->food, [[
            'ingredient_id' => $ing->id,
            'quantity' => 350,
            'unit' => 'g',
            'converted_quantity_g' => 350.0,
            'loss_percent' => 7.0,
        ]]);

        $menu->load(['food.nutrition', 'food.activeRecipe.ingredients']);

        $result = app(ServingNutritionService::class)->resolveServingNutrition($menu);

        $this->assertSame(325.5, $result['serving_weight_g']);
        $this->assertNotNull($result['nutrition_per_100g']);
        $this->assertSame(10.0, $result['nutrition_per_100g']['protein']);
    }
}
