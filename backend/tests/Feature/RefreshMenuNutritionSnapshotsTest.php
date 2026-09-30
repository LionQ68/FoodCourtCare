<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Food;
use App\Models\FoodVersion;
use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\IngredientNutrientValue;
use App\Models\NutrientDefinition;
use App\Models\Nutrition;
use App\Models\NutritionSource;
use App\Models\Recipe;
use App\Models\RecipeIngredient;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\IngredientService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Tests\TestCase;

class RefreshMenuNutritionSnapshotsTest extends TestCase
{
    use RefreshDatabase;

    public function test_command_replaces_active_snapshot_from_flexible_nutrient_values(): void
    {
        $vendorRole = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $user = User::factory()->create(['role_id' => $vendorRole->id]);
        $vendor = Vendor::query()->create([
            'user_id' => $user->id,
            'name' => 'Snapshot Vendor',
            'slug' => 'snapshot-vendor',
            'is_open' => true,
            'is_active' => true,
        ]);
        $category = Category::query()->create(['name' => 'Rice', 'slug' => 'rice']);
        $ingredientCategory = IngredientCategory::query()->create(['name' => 'General']);
        $food = Food::query()->create([
            'category_id' => $category->id,
            'name' => 'Flexible nutrition menu',
            'slug' => 'flexible-nutrition-menu',
        ]);
        $ingredient = Ingredient::query()->create([
            'category_id' => $ingredientCategory->id,
            'name' => 'Flexible ingredient',
            'base_unit' => 'g',
            'calories_100g' => 999,
            'protein_100g' => 99,
            'carbs_100g' => 99,
            'fat_100g' => 99,
            'sugar_100g' => 99,
            'sodium_100g' => 999,
            'is_active' => true,
        ]);
        foreach ([
            'energy' => 120,
            'protein' => 10,
            'carbohydrate' => 20,
            'fat' => 4,
            'sugar' => 2,
            'sodium' => 300,
        ] as $code => $value) {
            IngredientNutrientValue::query()->create([
                'ingredient_id' => $ingredient->id,
                'nutrient_definition_id' => NutrientDefinition::query()->where('code', $code)->value('id'),
                'value' => $value,
                'status' => 'available',
            ]);
        }
        $recipe = Recipe::query()->create([
            'food_id' => $food->id,
            'name' => 'Current recipe',
            'recipe_type' => 'per_serving',
            'yield_servings' => 1,
            'version' => 1,
            'is_active' => true,
        ]);
        RecipeIngredient::query()->create([
            'recipe_id' => $recipe->id,
            'ingredient_id' => $ingredient->id,
            'quantity' => 100,
            'unit' => 'g',
            'converted_quantity_g' => 100,
            'loss_percent' => 0,
            'sort_order' => 0,
        ]);
        VendorMenu::query()->create([
            'vendor_id' => $vendor->id,
            'food_id' => $food->id,
            'price' => 50,
            'cook_time_minutes' => 5,
            'is_available' => true,
        ]);

        $oldSource = NutritionSource::query()->create(['name' => 'Old', 'is_active' => true]);
        $oldNutrition = Nutrition::query()->create([
            'calories' => 999,
            'protein' => 99,
            'carbs' => 99,
            'fat' => 99,
            'sugar' => 99,
            'sodium' => 999,
        ]);
        $oldVersion = FoodVersion::query()->create([
            'food_id' => $food->id,
            'nutrition_id' => $oldNutrition->id,
            'nutrition_source_id' => $oldSource->id,
            'version' => 1,
            'is_active' => true,
            'effective_at' => now(),
        ]);

        $exitCode = Artisan::call('menus:nutrition-refresh', [
            '--apply' => true,
            '--yes' => true,
        ]);

        $this->assertSame(0, $exitCode, Artisan::output());
        $food->refresh()->load('nutrition');
        $this->assertSame(120, (int) $food->nutrition->calories);
        $this->assertSame(10.0, (float) $food->nutrition->protein);
        $this->assertSame(20.0, (float) $food->nutrition->carbs);
        $this->assertSame(2, FoodVersion::query()->where('food_id', $food->id)->count());
        $this->assertFalse((bool) $oldVersion->fresh()->is_active);

        app(IngredientService::class)->updateGlobal($ingredient->id, [
            'nutrient_values' => [[
                'code' => 'energy',
                'value' => 240,
                'status' => 'available',
            ]],
        ]);

        $food->refresh()->load('nutrition');
        $this->assertSame(240, (int) $food->nutrition->calories);
        $this->assertSame(3, FoodVersion::query()->where('food_id', $food->id)->count());
    }
}
