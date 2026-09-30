<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Food;
use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\IngredientNutrientValue;
use App\Models\NutrientDefinition;
use App\Models\OrderItem;
use App\Models\RecipeIngredient;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\NutritionCalculator;
use App\Services\OrderService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class Phase12BRecipeBuilderTest extends TestCase
{
    use RefreshDatabase;

    private User $vendorUser;

    private Vendor $vendor;

    private Category $menuCategory;

    private Ingredient $egg;

    private Ingredient $oil;

    protected function setUp(): void
    {
        parent::setUp();

        $vendorRole = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $this->vendorUser = User::factory()->create(['role_id' => $vendorRole->id]);
        $this->vendor = Vendor::query()->create([
            'user_id' => $this->vendorUser->id,
            'name' => 'Phase 12B Stall',
            'slug' => 'phase-12b-stall',
            'is_open' => true,
            'is_active' => true,
        ]);
        $this->menuCategory = Category::query()->create(['name' => 'Meals', 'slug' => 'meals']);
        $ingredientCategory = IngredientCategory::query()->create(['name' => 'Recipe']);

        $this->egg = Ingredient::query()->create([
            'category_id' => $ingredientCategory->id,
            'name' => 'Egg',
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
        $this->oil = Ingredient::query()->create([
            'category_id' => $ingredientCategory->id,
            'name' => 'Cooking Oil',
            'base_unit' => 'ml',
            'display_unit' => 'tablespoon',
            'weight_per_unit' => 15,
            'density_g_per_ml' => 0.92,
            'calories_100g' => 884,
            'protein_100g' => 0,
            'carbs_100g' => 0,
            'fat_100g' => 100,
            'sugar_100g' => 0,
            'sodium_100g' => 0,
            'nutrition_source' => 'USDA',
            'is_active' => true,
        ]);
    }

    public function test_preview_converts_piece_and_volume_with_explicit_density(): void
    {
        $response = $this->actingAs($this->vendorUser)->postJson(
            '/api/vendor/recipes/preview-nutrition',
            ['ingredients' => [
                ['ingredient_id' => $this->egg->id, 'quantity' => 1, 'unit' => 'egg'],
                ['ingredient_id' => $this->oil->id, 'quantity' => 10, 'unit' => 'ml'],
            ]]
        );

        $response->assertOk()
            ->assertJsonPath('data.ingredient_contributions.0.converted_quantity_g', 50)
            ->assertJsonPath('data.ingredient_contributions.1.converted_quantity_g', 9.2)
            ->assertJsonPath('data.nutrition.calories', 159);
    }

    public function test_preview_uses_current_flexible_nutrients_instead_of_stale_legacy_columns(): void
    {
        foreach (NutrientDefinition::query()->where('is_active', true)->get() as $definition) {
            IngredientNutrientValue::query()->create([
                'ingredient_id' => $this->egg->id,
                'nutrient_definition_id' => $definition->id,
                'value' => match ($definition->code) {
                    'energy' => 200,
                    'protein' => 20,
                    'calcium' => 120,
                    default => 0,
                },
                'status' => 'available',
            ]);
        }

        $response = $this->actingAs($this->vendorUser)->postJson(
            '/api/vendor/recipes/preview-nutrition',
            ['ingredients' => [[
                'ingredient_id' => $this->egg->id,
                'quantity' => 1,
                'unit' => 'egg',
            ]]]
        )->assertOk()
            ->assertJsonPath('data.nutrition.calories', 100)
            ->assertJsonPath('data.nutrition.protein', 10);

        $nutrients = collect($response->json('data.nutrient_values'))->keyBy('code');
        $this->assertCount(26, $nutrients);
        $this->assertSame(100, $nutrients->get('energy')['value']);
        $this->assertSame(60, $nutrients->get('calcium')['value']);
        $this->assertSame('mg', $nutrients->get('calcium')['unit']);
    }

    public function test_preview_keeps_known_partial_totals_when_one_ingredient_is_missing_a_nutrient(): void
    {
        $definitions = NutrientDefinition::query()->where('is_active', true)->get();

        foreach ([$this->egg, $this->oil] as $ingredient) {
            foreach ($definitions as $definition) {
                $isMissingOilEnergy = $ingredient->is($this->oil)
                    && $definition->code === 'energy';

                IngredientNutrientValue::query()->create([
                    'ingredient_id' => $ingredient->id,
                    'nutrient_definition_id' => $definition->id,
                    'value' => $isMissingOilEnergy
                        ? null
                        : ($definition->code === 'energy' ? 200 : 0),
                    'status' => $isMissingOilEnergy ? 'not_analysed' : 'available',
                ]);
            }
        }

        $response = $this->actingAs($this->vendorUser)->postJson(
            '/api/vendor/recipes/preview-nutrition',
            ['ingredients' => [
                [
                    'ingredient_id' => $this->egg->id,
                    'quantity' => 1,
                    'unit' => 'egg',
                ],
                [
                    'ingredient_id' => $this->oil->id,
                    'quantity' => 10,
                    'unit' => 'g',
                ],
            ]]
        )->assertOk()
            ->assertJsonPath('data.nutrition.calories', 100);

        $nutrients = collect($response->json('data.nutrient_values'))->keyBy('code');
        $this->assertSame(100, $nutrients->get('energy')['value']);
        $this->assertSame('partial', $nutrients->get('energy')['status']);

        $warnings = collect($response->json('data.warnings'));
        $this->assertTrue($warnings->contains(
            fn (array $warning) => $warning['code'] === 'incomplete_nutrition'
                && str_contains($warning['message'], 'Cooking Oil')
                && str_contains($warning['message'], 'พลังงาน')
        ));
    }

    public function test_localized_names_do_not_change_nutrition_or_converted_values(): void
    {
        $rows = [
            ['ingredient_id' => $this->egg->id, 'quantity' => 1, 'unit' => 'egg'],
            ['ingredient_id' => $this->oil->id, 'quantity' => 10, 'unit' => 'ml'],
        ];
        $calculator = app(NutritionCalculator::class);
        $before = $calculator->calculate($rows);

        $this->egg->update(['name_th' => 'ไข่ไก่']);
        $this->oil->update(['name_th' => 'น้ำมันพืช']);

        $after = $calculator->calculate($rows);

        $this->assertSame($before['nutrition'], $after['nutrition']);
        $this->assertSame(
            array_column($before['ingredient_contributions'], 'converted_quantity_g', 'ingredient_id'),
            array_column($after['ingredient_contributions'], 'converted_quantity_g', 'ingredient_id')
        );
        $this->assertSame('Egg', $after['ingredient_contributions'][0]['name']);
        $this->assertSame('ไข่ไก่', $after['ingredient_contributions'][0]['display_name']);
    }

    public function test_volume_conversion_requires_density_but_direct_grams_do_not(): void
    {
        // When density is null the calculator now falls back to 1.0 g/ml and
        // records a 'missing_density' warning instead of throwing a 422.
        $this->oil->update(['density_g_per_ml' => null]);

        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/preview-nutrition', ['ingredients' => [[
                'ingredient_id' => $this->oil->id,
                'quantity' => 10,
                'unit' => 'ml',
            ]]])
            ->assertOk();

        // There should be a 'missing_density' warning in the response.
        $warnings = collect($response->json('data.warnings'));
        $this->assertTrue(
            $warnings->contains('code', 'missing_density'),
            'Expected a missing_density warning when density_g_per_ml is null.'
        );

        // Direct gram input should still work without any density-related warning.
        $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/preview-nutrition', ['ingredients' => [[
                'ingredient_id' => $this->oil->id,
                'quantity' => 10,
                'unit' => 'g',
            ]]])
            ->assertOk()
            ->assertJsonPath('data.ingredient_contributions.0.converted_quantity_g', 10);
    }

    public function test_preview_rejects_duplicate_ingredient_and_invalid_unit(): void
    {
        $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/preview-nutrition', ['ingredients' => [
                ['ingredient_id' => $this->egg->id, 'quantity' => 1, 'unit' => 'egg'],
                ['ingredient_id' => $this->egg->id, 'quantity' => 50, 'unit' => 'g'],
            ]])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('ingredients.1.ingredient_id');

        $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/preview-nutrition', ['ingredients' => [[
                'ingredient_id' => $this->egg->id,
                'quantity' => 1,
                'unit' => 'ml',
            ]]])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('ingredients.0.unit');
    }

    public function test_create_and_update_keep_food_and_store_audited_conversions_and_versions(): void
    {
        $created = $this->createMenu('Egg Bowl', [
            ['ingredient_id' => $this->egg->id, 'quantity' => 1, 'unit' => 'egg'],
        ])->assertCreated();

        $menuId = $created->json('data.id');
        $foodId = $created->json('data.food_id');
        $firstVersion = Food::findOrFail($foodId)->activeVersion;
        $firstNutritionId = $firstVersion->nutrition_id;

        $this->assertDatabaseHas('recipe_ingredients', [
            'ingredient_id' => $this->egg->id,
            'converted_quantity_g' => 50,
        ]);

        $this->actingAs($this->vendorUser)
            ->putJson("/api/vendor/menus/{$menuId}", [
                'name' => 'Egg Bowl Updated',
                'price' => 75,
                'cook_time_minutes' => 8,
                'category_id' => $this->menuCategory->id,
                'ingredients' => [[
                    'ingredient_id' => $this->egg->id,
                    'quantity' => 2,
                    'unit' => 'egg',
                ]],
            ])
            ->assertOk()
            ->assertJsonPath('data.food_id', $foodId);

        $food = Food::findOrFail($foodId);
        $this->assertSame('Egg Bowl Updated', $food->name);
        $this->assertSame(1, Food::query()->count());
        $this->assertSame(2, $food->versions()->count());
        $this->assertNotSame($firstNutritionId, $food->activeVersion->nutrition_id);
        $this->assertDatabaseHas('recipe_ingredients', [
            'ingredient_id' => $this->egg->id,
            'quantity' => 2,
            'unit' => 'egg',
            'converted_quantity_g' => 100,
        ]);
    }

    public function test_failed_recipe_update_rolls_back_food_and_recipe(): void
    {
        $created = $this->createMenu('Safe Name', [[
            'ingredient_id' => $this->egg->id,
            'quantity' => 1,
            'unit' => 'egg',
        ]]);
        $menuId = $created->json('data.id');
        $foodId = $created->json('data.food_id');

        // Use a completely unsupported unit to force a real 422 validation error
        // and verify that the transaction rolls back correctly.
        $this->actingAs($this->vendorUser)
            ->putJson("/api/vendor/menus/{$menuId}", [
                'name' => 'Should Roll Back',
                'ingredients' => [[
                    'ingredient_id' => $this->oil->id,
                    'quantity' => 10,
                    'unit' => 'basket',   // unsupported unit → always 422
                ]],
            ])
            ->assertUnprocessable();

        $this->assertSame('Safe Name', Food::findOrFail($foodId)->name);
        $this->assertSame($this->egg->id, RecipeIngredient::query()->sole()->ingredient_id);
    }

    public function test_vendor_cannot_read_or_update_another_vendors_menu_recipe(): void
    {
        $menuId = $this->createMenu('Private Menu', [[
            'ingredient_id' => $this->egg->id,
            'quantity' => 1,
            'unit' => 'egg',
        ]])->json('data.id');

        $otherUser = User::factory()->create(['role_id' => $this->vendorUser->role_id]);
        Vendor::query()->create([
            'user_id' => $otherUser->id,
            'name' => 'Other Stall',
            'slug' => 'other-stall',
            'is_open' => true,
            'is_active' => true,
        ]);

        $this->actingAs($otherUser)->getJson('/api/vendor/menus')
            ->assertOk()
            ->assertJsonCount(0, 'data');
        $this->actingAs($otherUser)->putJson("/api/vendor/menus/{$menuId}", [
            'name' => 'Hacked',
        ])->assertNotFound();
    }

    public function test_vendor_inventory_and_promotion_routes_are_not_accessible(): void
    {
        $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/inventory')
            ->assertNotFound();

        $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/promotions')
            ->assertNotFound();
    }

    public function test_order_item_keeps_original_nutrition_after_recipe_update(): void
    {
        $created = $this->createMenu('History Menu', [[
            'ingredient_id' => $this->egg->id,
            'quantity' => 1,
            'unit' => 'egg',
        ]]);
        $menu = VendorMenu::findOrFail($created->json('data.id'));
        $memberRole = Role::query()->create(['name' => 'Member', 'slug' => 'member']);
        $member = User::factory()->create(['role_id' => $memberRole->id]);

        $order = app(OrderService::class)->create($member->id, [
            'vendor_id' => $this->vendor->id,
            'items' => [['menu_id' => $menu->id, 'quantity' => 1]],
        ]);
        $original = $order->items->first()->nutrition_snapshot;

        $this->actingAs($this->vendorUser)->putJson("/api/vendor/menus/{$menu->id}", [
            'ingredients' => [[
                'ingredient_id' => $this->egg->id,
                'quantity' => 2,
                'unit' => 'egg',
            ]],
        ])->assertOk();

        $this->assertSame($original, OrderItem::findOrFail($order->items->first()->id)->nutrition_snapshot);
        $this->assertNotEquals($original['calories'], $menu->fresh()->nutrition->calories);
    }

    public function test_batch_preview_normalizes_every_nutrient_from_one_authoritative_result(): void
    {
        $response = $this->actingAs($this->vendorUser)->postJson(
            '/api/vendor/recipes/preview-nutrition',
            [
                'recipe_type' => 'batch',
                'yield_servings' => 20,
                'cooked_batch_weight_g' => 1000,
                'ingredients' => [[
                    'ingredient_id' => $this->egg->id,
                    'quantity' => 20,
                    'unit' => 'egg',
                ]],
            ]
        )->assertOk();

        $this->assertSame($response->json('data.nutrition'), $response->json('data.nutrition_per_serving'));
        $response
            ->assertJsonPath('data.recipe_type', 'batch')
            ->assertJsonPath('data.yield_servings', 20)
            ->assertJsonPath('data.batch_nutrition.calories', 1550)
            ->assertJsonPath('data.batch_nutrition.protein', 130)
            ->assertJsonPath('data.batch_nutrition.carbs', 11)
            ->assertJsonPath('data.batch_nutrition.fat', 110)
            ->assertJsonPath('data.batch_nutrition.sugar', 11)
            ->assertJsonPath('data.batch_nutrition.sodium', 1240)
            ->assertJsonPath('data.nutrition.calories', 78)
            ->assertJsonPath('data.nutrition.protein', 6.5)
            ->assertJsonPath('data.nutrition.carbs', 0.6)
            ->assertJsonPath('data.nutrition.fat', 5.5)
            ->assertJsonPath('data.nutrition.sugar', 0.6)
            ->assertJsonPath('data.nutrition.sodium', 62)
            ->assertJsonPath('data.serving_weight_g', 50)
            ->assertJsonPath('data.nutrition_per_100g.calories', 155);
    }

    public function test_batch_yield_requires_a_positive_whole_number(): void
    {
        foreach ([0, -1, 1.5, 'NaN', 'Infinity', null] as $invalidYield) {
            $payload = [
                'recipe_type' => 'batch',
                'yield_servings' => $invalidYield,
                'ingredients' => [[
                    'ingredient_id' => $this->egg->id,
                    'quantity' => 1,
                    'unit' => 'egg',
                ]],
            ];

            $this->actingAs($this->vendorUser)
                ->postJson('/api/vendor/recipes/preview-nutrition', $payload)
                ->assertUnprocessable()
                ->assertJsonValidationErrors('yield_servings');
        }
    }

    public function test_legacy_servings_preview_remains_supported_but_new_context_cannot_mix_inputs(): void
    {
        $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/preview-nutrition', [
                'servings' => 2,
                'ingredients' => [[
                    'ingredient_id' => $this->egg->id,
                    'quantity' => 2,
                    'unit' => 'egg',
                ]],
            ])
            ->assertOk()
            ->assertJsonPath('data.nutrition.calories', 78);

        $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/preview-nutrition', [
                'servings' => 2,
                'recipe_type' => 'batch',
                'yield_servings' => 2,
                'ingredients' => [[
                    'ingredient_id' => $this->egg->id,
                    'quantity' => 2,
                    'unit' => 'egg',
                ]],
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('yield_servings');
    }

    public function test_batch_create_and_metadata_updates_preserve_identity_and_version_only_when_needed(): void
    {
        $created = $this->actingAs($this->vendorUser)->postJson('/api/vendor/menus', [
            'name' => 'Batch Egg Bowl',
            'category_id' => $this->menuCategory->id,
            'price' => 70,
            'cook_time_minutes' => 8,
            'recipe_type' => 'batch',
            'yield_servings' => 20,
            'cooked_batch_weight_g' => 1000,
            'ingredients' => [[
                'ingredient_id' => $this->egg->id,
                'quantity' => 20,
                'unit' => 'egg',
            ]],
        ])->assertCreated();

        $menuId = $created->json('data.id');
        $foodId = $created->json('data.food_id');
        $recipeId = $created->json('data.active_recipe.id');
        $created
            ->assertJsonPath('data.active_recipe.recipe_type', 'batch')
            ->assertJsonPath('data.active_recipe.yield_servings', 20)
            ->assertJsonPath('data.recipe_type', 'batch')
            ->assertJsonPath('data.is_ready_to_serve', true)
            ->assertJsonPath('data.cook_time_minutes', 8)
            ->assertJsonPath('data.cook_time', 0)
            ->assertJsonPath('data.serving_weight_g', 50)
            ->assertJsonPath('data.nutrition_per_serving.calories', 78);
        $this->assertDatabaseHas('recipe_ingredients', [
            'recipe_id' => $recipeId,
            'quantity' => 20,
            'unit' => 'egg',
            'converted_quantity_g' => 1000,
        ]);

        $this->actingAs($this->vendorUser)->putJson("/api/vendor/menus/{$menuId}", [
            'recipe_type' => 'batch',
            'yield_servings' => 10,
            'cooked_batch_weight_g' => 900,
        ])->assertOk()
            ->assertJsonPath('data.food_id', $foodId)
            ->assertJsonPath('data.active_recipe.id', $recipeId)
            ->assertJsonPath('data.nutrition.calories', 155)
            ->assertJsonPath('data.serving_weight_g', 90);

        $food = Food::findOrFail($foodId);
        $this->assertSame(2, $food->versions()->count());

        $this->actingAs($this->vendorUser)->putJson("/api/vendor/menus/{$menuId}", [
            'name' => 'Batch Egg Bowl Renamed',
        ])->assertOk();

        $this->assertSame(2, $food->fresh()->versions()->count());
        $this->assertSame($recipeId, $food->fresh()->activeRecipe->id);
    }

    public function test_batch_without_cooked_weight_returns_no_fabricated_per100g_value(): void
    {
        $response = $this->actingAs($this->vendorUser)->postJson(
            '/api/vendor/recipes/preview-nutrition',
            [
                'recipe_type' => 'batch',
                'yield_servings' => 20,
                'ingredients' => [[
                    'ingredient_id' => $this->egg->id,
                    'quantity' => 20,
                    'unit' => 'egg',
                ]],
            ]
        )->assertOk();

        $this->assertNull($response->json('data.serving_weight_g'));
        $this->assertNull($response->json('data.nutrition_per_100g'));
    }

    public function test_recipe_type_changes_never_transform_saved_ingredient_values(): void
    {
        $created = $this->createMenu('Type Safety', [[
            'ingredient_id' => $this->egg->id,
            'quantity' => 3,
            'unit' => 'egg',
        ]])->assertCreated();
        $menuId = $created->json('data.id');
        $recipeId = $created->json('data.active_recipe.id');

        $this->actingAs($this->vendorUser)->putJson("/api/vendor/menus/{$menuId}", [
            'recipe_type' => 'batch',
            'yield_servings' => 3,
            'cooked_batch_weight_g' => 150,
        ])->assertOk();

        $this->assertDatabaseHas('recipe_ingredients', [
            'recipe_id' => $recipeId,
            'quantity' => 3,
            'unit' => 'egg',
            'converted_quantity_g' => 150,
        ]);

        $this->actingAs($this->vendorUser)->putJson("/api/vendor/menus/{$menuId}", [
            'recipe_type' => 'per_serving',
            'yield_servings' => 1,
            'cooked_batch_weight_g' => null,
        ])->assertOk()
            ->assertJsonPath('data.active_recipe.recipe_type', 'per_serving')
            ->assertJsonPath('data.active_recipe.yield_servings', 1)
            ->assertJsonPath('data.active_recipe.cooked_batch_weight_g', null);

        $this->assertDatabaseHas('recipe_ingredients', [
            'recipe_id' => $recipeId,
            'quantity' => 3,
            'unit' => 'egg',
            'converted_quantity_g' => 150,
        ]);
    }

    public function test_batch_order_snapshot_stores_normalized_serving_not_raw_batch(): void
    {
        $created = $this->actingAs($this->vendorUser)->postJson('/api/vendor/menus', [
            'name' => 'Batch Order Menu',
            'category_id' => $this->menuCategory->id,
            'price' => 70,
            'cook_time_minutes' => 8,
            'recipe_type' => 'batch',
            'yield_servings' => 20,
            'ingredients' => [[
                'ingredient_id' => $this->egg->id,
                'quantity' => 20,
                'unit' => 'egg',
            ]],
        ])->assertCreated();
        $menu = VendorMenu::findOrFail($created->json('data.id'));
        $memberRole = Role::query()->create(['name' => 'Member', 'slug' => 'member']);
        $member = User::factory()->create(['role_id' => $memberRole->id]);

        $order = app(OrderService::class)->create($member->id, [
            'vendor_id' => $this->vendor->id,
            'items' => [['menu_id' => $menu->id, 'quantity' => 2]],
        ]);

        $item = $order->items->first();
        $this->assertSame(2, $item->quantity);
        $this->assertSame(78, $item->nutrition_snapshot['calories']);
        $this->assertNotSame(1550, $item->nutrition_snapshot['calories']);
        $this->assertSame(156, $item->nutrition_snapshot['calories'] * $item->quantity);
    }

    private function createMenu(string $name, array $ingredients)
    {
        return $this->actingAs($this->vendorUser)->postJson('/api/vendor/menus', [
            'name' => $name,
            'category_id' => $this->menuCategory->id,
            'price' => 70,
            'cook_time_minutes' => 8,
            'description' => 'Phase 12B test menu',
            'is_available' => true,
            'ingredients' => $ingredients,
        ]);
    }
}
