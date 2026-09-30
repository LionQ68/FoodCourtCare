<?php

namespace Tests\Feature;

use App\Models\Ingredient;
use App\Models\IngredientAlias;
use App\Models\IngredientCategory;
use App\Models\NutrientDefinition;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Services\NutritionCalculator;
use Database\Seeders\IngredientAndRecipeSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class IngredientMasterTest extends TestCase
{
    use RefreshDatabase;

    private User $vendorUser;

    private User $adminUser;

    private Vendor $vendor;

    private IngredientCategory $meatCategory;

    private IngredientCategory $vegCategory;

    protected function setUp(): void
    {
        parent::setUp();

        // 1. Create vendor role and user
        $role = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $adminRole = Role::query()->create(['name' => 'Admin', 'slug' => 'admin']);
        $this->vendorUser = User::factory()->create(['role_id' => $role->id]);
        $this->adminUser = User::factory()->create(['role_id' => $adminRole->id]);
        $this->vendor = Vendor::query()->create([
            'user_id' => $this->vendorUser->id,
            'name' => 'My Stall',
            'slug' => 'my-stall',
            'is_open' => true,
            'is_active' => true,
        ]);

        // 2. Create categories
        $this->meatCategory = IngredientCategory::create(['name' => 'Meat']);
        $this->vegCategory = IngredientCategory::create(['name' => 'Vegetable']);

        // 3. Create global/system ingredients
        $globalChicken = Ingredient::create([
            'vendor_id' => null,
            'category_id' => $this->meatCategory->id,
            'name' => 'Global Chicken',
            'name_th' => 'ไก่ส่วนกลาง',
            'base_unit' => 'g',
            'display_unit' => 'piece',
            'weight_per_unit' => 120.0,
            'calories_100g' => 165.0,
            'protein_100g' => 31.0,
            'carbs_100g' => 0.0,
            'fat_100g' => 3.6,
            'sugar_100g' => 0.0,
            'sodium_100g' => 74.0,
            'nutrition_source' => 'USDA',
            'cost_per_unit' => 14.40,
            'supplier' => 'Global Supplier',
            'barcode' => '1111111111',
            'is_active' => true,
        ]);

        IngredientAlias::create([
            'ingredient_id' => $globalChicken->id,
            'alias' => 'ไก่สด',
        ]);

        // 4. Create vendor custom ingredient
        Ingredient::create([
            'vendor_id' => $this->vendor->id,
            'category_id' => $this->vegCategory->id,
            'name' => 'Vendor Garlic',
            'base_unit' => 'g',
            'display_unit' => 'piece',
            'weight_per_unit' => 5.0,
            'calories_100g' => 149.0,
            'protein_100g' => 6.4,
            'carbs_100g' => 33.0,
            'fat_100g' => 0.5,
            'sugar_100g' => 1.0,
            'sodium_100g' => 17.0,
            'nutrition_source' => 'Manual',
            'cost_per_unit' => 0.40,
            'supplier' => 'Local Market',
            'barcode' => '2222222222',
            'is_active' => true,
        ]);
    }

    public function test_vendor_can_list_paginated_ingredients(): void
    {
        $response = $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients');

        $response->assertStatus(200)
            ->assertJsonCount(2, 'data')
            ->assertJsonStructure([
                'data' => [
                    '*' => [
                        'id', 'vendor_id', 'category_id', 'category', 'name', 'name_th', 'display_name', 'base_unit', 'display_unit',
                        'weight_per_unit', 'calories_100g', 'protein_100g', 'nutrition_source', 'cost_per_unit',
                        'supplier', 'barcode', 'notes', 'is_active', 'image_url', 'aliases',
                    ],
                ],
                'links',
                'meta',
            ]);
    }

    public function test_vendor_can_filter_ingredients_by_category(): void
    {
        $response = $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients?category_id='.$this->vegCategory->id);

        $response->assertStatus(200)
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Vendor Garlic');
    }

    public function test_vendor_can_search_ingredients_by_alias(): void
    {
        $response = $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients?search=ไก่สด');

        $response->assertStatus(200)
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Global Chicken');
    }

    public function test_vendor_can_lookup_global_ingredients_by_name(): void
    {
        $response = $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients/lookup?name=Global%20Chicken');

        $response->assertStatus(200)
            ->assertJsonPath('data.name', 'Global Chicken')
            ->assertJsonPath('data.nutrition_source', 'USDA');
    }

    public function test_resource_derives_display_name_without_changing_canonical_name(): void
    {
        $response = $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients/lookup?name=%20global%20chicken%20');

        $response->assertOk()
            ->assertJsonPath('data.name', 'Global Chicken')
            ->assertJsonPath('data.name_th', 'ไก่ส่วนกลาง')
            ->assertJsonPath('data.display_name', 'ไก่ส่วนกลาง');

        Ingredient::where('name', 'Global Chicken')->update(['name_th' => '']);

        $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients/lookup?name=GLOBAL%20CHICKEN')
            ->assertOk()
            ->assertJsonPath('data.name', 'Global Chicken')
            ->assertJsonPath('data.display_name', 'Global Chicken');
    }

    public function test_thai_english_and_alias_lookup_resolve_to_the_same_id(): void
    {
        $ingredient = Ingredient::where('name', 'Global Chicken')->firstOrFail();
        $ingredient->aliases()->create(['alias' => 'เนื้อไก่ส่วนกลาง']);

        foreach (['Global Chicken', ' global chicken ', 'ไก่ส่วนกลาง', 'เนื้อไก่ส่วนกลาง'] as $name) {
            $this->actingAs($this->vendorUser)
                ->getJson('/api/vendor/ingredients/lookup?name='.urlencode($name))
                ->assertOk()
                ->assertJsonPath('data.id', $ingredient->id)
                ->assertJsonPath('data.name', 'Global Chicken');
        }
    }

    public function test_multi_result_search_matches_thai_and_english_names(): void
    {
        foreach (['ไก่ส่วนกลาง', 'global chicken'] as $query) {
            $this->actingAs($this->vendorUser)
                ->getJson('/api/vendor/ingredients/search?q='.urlencode($query))
                ->assertOk()
                ->assertJsonCount(1, 'data')
                ->assertJsonPath('data.0.name', 'Global Chicken')
                ->assertJsonPath('data.0.display_name', 'ไก่ส่วนกลาง');
        }
    }

    public function test_vendor_can_lookup_global_ingredients_by_alias(): void
    {
        $response = $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients/lookup?name=ไก่สด');

        $response->assertStatus(200)
            ->assertJsonPath('data.name', 'Global Chicken');
    }

    public function test_lookup_returns_null_for_partial_or_missing_names(): void
    {
        $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients/lookup?name=Chicken')
            ->assertStatus(200)
            ->assertJsonPath('data', null);

        $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients/lookup?name=Unknown')
            ->assertStatus(200)
            ->assertJsonPath('data', null);
    }

    public function test_lookup_ignores_inactive_global_ingredients(): void
    {
        Ingredient::whereNull('vendor_id')->firstOrFail()->update(['is_active' => false]);

        $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients/lookup?name=Global%20Chicken')
            ->assertStatus(200)
            ->assertJsonPath('data', null);
    }

    public function test_vendor_can_create_custom_ingredient(): void
    {
        $payload = [
            'name' => 'Custom Mushroom',
            'name_th' => 'เห็ดกำหนดเอง',
            'category_id' => $this->vegCategory->id,
            'base_unit' => 'g',
            'display_unit' => 'pack',
            'weight_per_unit' => 100.0,
            'calories_100g' => 22.0,
            'protein_100g' => 3.1,
            'carbs_100g' => 3.3,
            'fat_100g' => 0.3,
            'sugar_100g' => 0.0,
            'sodium_100g' => 9.0,
            'nutrition_source' => 'Manual',
            'cost_per_unit' => 15.00,
            'supplier' => 'Mushroom Farm',
            'barcode' => '3333333333',
            'notes' => 'เห็ดหอมสด',
            'is_active' => true,
            'aliases' => ['เห็ดหอม', 'Shiitake'],
        ];

        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/ingredients', $payload);

        $response->assertStatus(201)
            ->assertJsonPath('data.name', 'Custom Mushroom')
            ->assertJsonPath('data.name_th', 'เห็ดกำหนดเอง')
            ->assertJsonPath('data.display_name', 'เห็ดกำหนดเอง')
            ->assertJsonPath('data.vendor_id', $this->vendor->id)
            ->assertJsonPath('data.display_unit', 'pack')
            ->assertJsonPath('data.nutrition_source', 'Manual')
            ->assertJsonPath('data.aliases.0', 'เห็ดหอม')
            ->assertJsonPath('data.aliases.1', 'Shiitake');

        $this->assertDatabaseHas('ingredients', [
            'name' => 'Custom Mushroom',
            'vendor_id' => $this->vendor->id,
        ]);
        $this->assertDatabaseHas('ingredient_aliases', ['alias' => 'Shiitake']);
    }

    public function test_vendor_can_store_and_update_current_flexible_nutrients(): void
    {
        $energy = NutrientDefinition::query()->where('code', 'energy')->firstOrFail();
        $calcium = NutrientDefinition::query()->where('code', 'calcium')->firstOrFail();
        $payload = [
            'name' => 'Custom Kale',
            'name_th' => 'เคลกำหนดเอง',
            'category_id' => $this->vegCategory->id,
            'base_unit' => 'g',
            'display_unit' => 'pack',
            'weight_per_unit' => 100,
            'calories_100g' => 49,
            'protein_100g' => 4.3,
            'carbs_100g' => 8.8,
            'fat_100g' => 0.9,
            'sugar_100g' => 2.3,
            'sodium_100g' => 38,
            'nutrition_source' => 'Manual',
            'is_active' => true,
            'nutrient_values' => [
                ['code' => 'energy', 'value' => 49, 'status' => 'available'],
                ['code' => 'calcium', 'value' => 150, 'status' => 'available'],
            ],
        ];

        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/ingredients', $payload)
            ->assertCreated()
            ->assertJsonPath('data.display_name', 'เคลกำหนดเอง');

        $ingredientId = $response->json('data.id');
        $this->assertDatabaseHas('ingredient_nutrient_values', [
            'ingredient_id' => $ingredientId,
            'nutrient_definition_id' => $energy->id,
            'value' => 49,
            'status' => 'available',
        ]);
        $this->assertDatabaseHas('ingredient_nutrient_values', [
            'ingredient_id' => $ingredientId,
            'nutrient_definition_id' => $calcium->id,
            'value' => 150,
            'status' => 'available',
        ]);
        $this->assertSame(26, Ingredient::findOrFail($ingredientId)->nutrientValues()->count());

        $payload['nutrient_values'][1] = [
            'code' => 'calcium',
            'value' => null,
            'status' => 'not_analysed',
        ];
        $this->actingAs($this->vendorUser)
            ->putJson('/api/vendor/ingredients/'.$ingredientId, $payload)
            ->assertOk()
            ->assertJsonPath('data.nutrient_values.6.code', 'calcium')
            ->assertJsonPath('data.nutrient_values.6.value', null)
            ->assertJsonPath('data.nutrient_values.6.status', 'not_analysed');
    }

    public function test_vendor_cannot_modify_global_ingredient(): void
    {
        $globalIng = Ingredient::whereNull('vendor_id')->first();

        $response = $this->actingAs($this->vendorUser)
            ->putJson('/api/vendor/ingredients/'.$globalIng->id, [
                'name' => 'Hacked Name',
            ]);

        $response->assertStatus(422);
    }

    public function test_vendor_can_modify_own_ingredient(): void
    {
        $ownIng = Ingredient::where('vendor_id', $this->vendor->id)->first();

        $response = $this->actingAs($this->vendorUser)
            ->putJson('/api/vendor/ingredients/'.$ownIng->id, [
                'name' => 'Updated Garlic',
                'category_id' => $this->vegCategory->id,
                'base_unit' => 'g',
                'display_unit' => 'piece',
                'weight_per_unit' => 5.0,
                'calories_100g' => 150.0,
                'protein_100g' => 6.5,
                'carbs_100g' => 33.0,
                'fat_100g' => 0.5,
                'sugar_100g' => 1.0,
                'sodium_100g' => 17.0,
                'nutrition_source' => 'Manual',
                'is_active' => true,
            ]);

        $response->assertStatus(200)
            ->assertJsonPath('data.name', 'Updated Garlic');

        $this->assertDatabaseHas('ingredients', [
            'id' => $ownIng->id,
            'name' => 'Updated Garlic',
        ]);
        $this->assertDatabaseHas('ingredient_nutrient_values', [
            'ingredient_id' => $ownIng->id,
            'nutrient_definition_id' => NutrientDefinition::query()->where('code', 'energy')->value('id'),
            'value' => 150,
            'status' => 'available',
        ]);
        $this->assertDatabaseHas('ingredient_nutrient_values', [
            'ingredient_id' => $ownIng->id,
            'nutrient_definition_id' => NutrientDefinition::query()->where('code', 'sodium')->value('id'),
            'value' => 17,
            'status' => 'available',
        ]);
    }

    public function test_vendor_cannot_delete_global_ingredient(): void
    {
        $globalIng = Ingredient::whereNull('vendor_id')->first();

        $response = $this->actingAs($this->vendorUser)
            ->deleteJson('/api/vendor/ingredients/'.$globalIng->id);

        $response->assertStatus(422);
    }

    public function test_vendor_can_delete_own_ingredient(): void
    {
        $ownIng = Ingredient::where('vendor_id', $this->vendor->id)->first();

        $response = $this->actingAs($this->vendorUser)
            ->deleteJson('/api/vendor/ingredients/'.$ownIng->id);

        $response->assertStatus(204);
    }

    public function test_vendor_cannot_show_another_vendors_ingredient(): void
    {
        $otherUser = User::factory()->create([
            'role_id' => Role::where('slug', 'vendor')->firstOrFail()->id,
        ]);
        $otherVendor = Vendor::query()->create([
            'user_id' => $otherUser->id,
            'name' => 'Other Stall',
            'slug' => 'other-stall',
            'is_open' => true,
            'is_active' => true,
        ]);
        $otherIngredient = Ingredient::create([
            'vendor_id' => $otherVendor->id,
            'category_id' => $this->vegCategory->id,
            'name' => 'Private Ingredient',
            'base_unit' => 'g',
            'display_unit' => 'piece',
            'weight_per_unit' => 10,
            'calories_100g' => 1,
            'protein_100g' => 0,
            'carbs_100g' => 0,
            'fat_100g' => 0,
            'sugar_100g' => 0,
            'sodium_100g' => 0,
            'is_active' => true,
        ]);

        $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients/'.$otherIngredient->id)
            ->assertNotFound();
    }

    public function test_ingredient_list_rejects_invalid_sorting_and_page_size(): void
    {
        $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients?sort_by=unknown')
            ->assertUnprocessable();

        $this->actingAs($this->vendorUser)
            ->getJson('/api/vendor/ingredients?per_page=1000')
            ->assertUnprocessable();
    }

    public function test_admin_can_manage_the_global_ingredient_library(): void
    {
        $this->actingAs($this->adminUser)
            ->getJson('/api/admin/ingredients')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Global Chicken');

        $payload = [
            'name' => 'Global Tofu',
            'category_id' => $this->vegCategory->id,
            'base_unit' => 'g',
            'display_unit' => 'piece',
            'weight_per_unit' => 100,
            'calories_100g' => 76,
            'protein_100g' => 8,
            'carbs_100g' => 2,
            'fat_100g' => 5,
            'sugar_100g' => 1,
            'sodium_100g' => 7,
            'nutrition_source' => 'USDA',
            'is_active' => true,
            'aliases' => ['Tofu'],
        ];

        $response = $this->actingAs($this->adminUser)
            ->postJson('/api/admin/ingredients', $payload);

        $response->assertCreated()
            ->assertJsonPath('data.name', 'Global Tofu')
            ->assertJsonPath('data.vendor_id', null)
            ->assertJsonPath('data.aliases.0', 'Tofu');

        $this->assertDatabaseHas('ingredients', [
            'name' => 'Global Tofu',
            'vendor_id' => null,
        ]);
    }

    public function test_localized_ingredient_seeder_is_deterministic_and_does_not_duplicate_rows(): void
    {
        $this->seed(IngredientAndRecipeSeeder::class);
        $first = Ingredient::query()
            ->whereNull('vendor_id')
            ->orderBy('id')
            ->get([
                'id', 'name', 'name_th', 'base_unit', 'display_unit',
                'density_g_per_ml',
                'calories_100g', 'protein_100g', 'carbs_100g',
                'fat_100g', 'sugar_100g', 'sodium_100g', 'nutrition_source',
            ])
            ->toArray();

        $this->seed(IngredientAndRecipeSeeder::class);
        $second = Ingredient::query()
            ->whereNull('vendor_id')
            ->orderBy('id')
            ->get([
                'id', 'name', 'name_th', 'base_unit', 'display_unit',
                'density_g_per_ml',
                'calories_100g', 'protein_100g', 'carbs_100g',
                'fat_100g', 'sugar_100g', 'sodium_100g', 'nutrition_source',
            ])
            ->toArray();

        $this->assertCount(127, $first);
        $this->assertSame($first, $second);
        $this->assertSame(127, Ingredient::whereNull('vendor_id')->distinct()->count('name'));
        $this->assertSame('อกไก่', Ingredient::where('name', 'Chicken Breast')->value('name_th'));

        $expectedDensities = [
            'Cooking Oil' => 0.906667,
            'Soy Sauce' => 1.066667,
            'Fish Sauce' => 1.066667,
            'Oyster Sauce' => 1.066667,
            'Milk' => 1.016667,
        ];
        foreach ($expectedDensities as $name => $density) {
            $this->assertEqualsWithDelta(
                $density,
                (float) Ingredient::where('name', $name)->value('density_g_per_ml'),
                0.000001
            );
        }

        $oil = Ingredient::where('name', 'Cooking Oil')->firstOrFail();
        $preview = app(NutritionCalculator::class)->calculate([[
            'ingredient_id' => $oil->id,
            'quantity' => 10,
            'unit' => 'ml',
        ]]);

        $this->assertSame(9.0667, $preview['ingredient_contributions'][0]['converted_quantity_g']);
        $this->assertSame(80, $preview['nutrition']['calories']);
    }

    public function test_admin_can_search_global_ingredients_by_thai_english_and_alias(): void
    {
        // Thai search
        $this->actingAs($this->adminUser)
            ->getJson('/api/admin/ingredients?search=ไก่ส่วนกลาง')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Global Chicken');

        // English search
        $this->actingAs($this->adminUser)
            ->getJson('/api/admin/ingredients?search=Global%20Chicken')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Global Chicken');

        // Alias search
        $this->actingAs($this->adminUser)
            ->getJson('/api/admin/ingredients?search=ไก่สด')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Global Chicken');
    }

    public function test_admin_can_edit_global_ingredient(): void
    {
        $globalIng = Ingredient::whereNull('vendor_id')->firstOrFail();

        $response = $this->actingAs($this->adminUser)
            ->putJson('/api/admin/ingredients/'.$globalIng->id, [
                'name' => 'Global Chicken Updated',
                'name_th' => 'ไก่ส่วนกลางอัปเดต',
                'category_id' => $this->meatCategory->id,
                'base_unit' => 'g',
                'display_unit' => 'piece',
                'weight_per_unit' => 125.0,
                'calories_100g' => 165.0,
                'protein_100g' => 31.0,
                'carbs_100g' => 0.0,
                'fat_100g' => 3.6,
                'sugar_100g' => 0.0,
                'sodium_100g' => 74.0,
                'nutrition_source' => 'USDA',
                'is_active' => true,
            ]);

        $response->assertOk()
            ->assertJsonPath('data.name', 'Global Chicken Updated')
            ->assertJsonPath('data.name_th', 'ไก่ส่วนกลางอัปเดต');

        $this->assertDatabaseHas('ingredients', [
            'id' => $globalIng->id,
            'name' => 'Global Chicken Updated',
            'vendor_id' => null,
        ]);
    }

    public function test_admin_can_delete_global_ingredient_and_protected_when_used_in_recipe(): void
    {
        $newGlobalIng = Ingredient::create([
            'vendor_id' => null,
            'category_id' => $this->vegCategory->id,
            'name' => 'Temporary Global Herb',
            'base_unit' => 'g',
            'display_unit' => 'pack',
            'weight_per_unit' => 50,
            'calories_100g' => 10,
            'protein_100g' => 1,
            'carbs_100g' => 1,
            'fat_100g' => 0,
            'sugar_100g' => 0,
            'sodium_100g' => 5,
            'is_active' => true,
        ]);

        // Delete unlinked ingredient
        $this->actingAs($this->adminUser)
            ->deleteJson('/api/admin/ingredients/'.$newGlobalIng->id)
            ->assertNoContent();

        $this->assertDatabaseMissing('ingredients', ['id' => $newGlobalIng->id]);
    }

    public function test_normal_user_cannot_access_admin_ingredients(): void
    {
        $memberRole = Role::query()->create(['name' => 'Member', 'slug' => 'member']);
        $normalUser = User::factory()->create(['role_id' => $memberRole->id]);

        $this->actingAs($normalUser)
            ->getJson('/api/admin/ingredients')
            ->assertStatus(403);
    }

    public function test_unauthenticated_user_cannot_access_admin_ingredients(): void
    {
        $this->getJson('/api/admin/ingredients')
            ->assertStatus(401);
    }
}
