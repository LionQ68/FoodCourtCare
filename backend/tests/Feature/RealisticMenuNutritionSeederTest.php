<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Food;
use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\Recipe;
use App\Services\RecipeService;
use Database\Seeders\RealisticMenuNutritionSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RealisticMenuNutritionSeederTest extends TestCase
{
    use RefreshDatabase;

    public function test_cooked_rice_is_corrected_and_recipe_uses_authoritative_calculation(): void
    {
        foreach (['Rice', 'Meat', 'Dairy', 'Beverage'] as $name) {
            IngredientCategory::query()->create(['name' => $name]);
        }

        $rice = Ingredient::query()->create([
            'category_id' => IngredientCategory::query()->where('name', 'Rice')->value('id'),
            'name' => 'Rice',
            'name_th' => 'ข้าวสวย',
            'base_unit' => 'g',
            'display_unit' => 'cup',
            'weight_per_unit' => 150,
            'calories_100g' => 356,
            'protein_100g' => 7,
            'carbs_100g' => 78,
            'fat_100g' => 1,
            'sugar_100g' => 0,
            'sodium_100g' => 5,
            'nutrition_source' => 'USDA',
            'is_active' => true,
        ]);
        $food = Food::factory()->create(['name' => 'จานทดสอบข้าวสวย']);
        $recipe = Recipe::query()->create([
            'food_id' => $food->id,
            'name' => 'สูตรทดสอบ',
            'recipe_type' => 'per_serving',
            'yield_servings' => 1,
            'version' => 1,
            'is_active' => true,
        ]);
        $recipe->ingredients()->create([
            'ingredient_id' => $rice->id,
            'quantity' => 150,
            'unit' => 'g',
            'loss_percent' => 0,
            'sort_order' => 0,
        ]);

        $this->seed(RealisticMenuNutritionSeeder::class);

        $this->assertSame(130.0, $rice->fresh()->calories_100g);
        $this->assertSame(28.2, $rice->fresh()->carbs_100g);
        $this->assertSame(150.0, (float) $recipe->fresh()->ingredients->first()->converted_quantity_g);
        $this->assertSame(195, (int) $food->fresh()->nutrition->calories);
        $this->assertSame(42.3, (float) $food->fresh()->nutrition->carbs);
        $this->assertDatabaseHas('ingredients', [
            'name' => 'Steamed Glutinous Rice',
            'name_th' => 'ข้าวเหนียวนึ่ง',
            'nutrition_source' => 'ThaiFDA',
        ]);

        $versionCount = $food->versions()->count();
        $this->seed(RealisticMenuNutritionSeeder::class);
        $this->assertSame($versionCount, $food->versions()->count());
    }

    public function test_curry_on_rice_recipes_become_twenty_serving_batches_without_changing_per_serving_nutrition(): void
    {
        foreach (['Rice', 'Meat', 'Dairy', 'Beverage'] as $name) {
            IngredientCategory::query()->create(['name' => $name]);
        }
        $category = Category::query()->create([
            'name' => 'ข้าวราดแกง',
            'slug' => 'curry-on-rice',
            'is_active' => true,
        ]);
        $ingredient = Ingredient::query()->create([
            'category_id' => IngredientCategory::query()->where('name', 'Meat')->value('id'),
            'name' => 'Curry Test Ingredient',
            'name_th' => 'วัตถุดิบแกงทดสอบ',
            'base_unit' => 'g',
            'display_unit' => 'g',
            'weight_per_unit' => 1,
            'calories_100g' => 200,
            'protein_100g' => 10,
            'carbs_100g' => 5,
            'fat_100g' => 8,
            'sugar_100g' => 2,
            'sodium_100g' => 300,
            'nutrition_source' => 'Manual',
            'is_active' => true,
        ]);
        $food = Food::factory()->create([
            'category_id' => $category->id,
            'name' => 'แกงทดสอบ',
        ]);
        $recipe = app(RecipeService::class)->create([
            'food_id' => $food->id,
            'name' => 'สูตรต่อจานเดิม',
            'recipe_type' => 'per_serving',
            'yield_servings' => 1,
            'version' => 1,
            'is_active' => true,
            'ingredients' => [[
                'ingredient_id' => $ingredient->id,
                'quantity' => 100,
                'unit' => 'g',
                'loss_percent' => 0,
                'optional' => false,
                'sort_order' => 0,
            ]],
        ]);
        $nutritionBefore = $food->fresh()->nutrition->only([
            'calories', 'protein', 'carbs', 'fat', 'sugar', 'sodium',
        ]);

        $this->seed(RealisticMenuNutritionSeeder::class);

        $recipe->refresh()->load('ingredients');
        $this->assertSame('batch', $recipe->recipe_type);
        $this->assertSame(20, $recipe->yield_servings);
        $this->assertSame(2000.0, (float) $recipe->ingredients->first()->quantity);
        $this->assertSame(2000.0, (float) $recipe->cooked_batch_weight_g);
        $this->assertSame($nutritionBefore, $food->fresh()->nutrition->only(array_keys($nutritionBefore)));

        // Simulate a specialised data correction restoring one-serving rows
        // while batch metadata remains. The next seed must repair it once and
        // remain idempotent on subsequent runs.
        $recipe->ingredients->first()->update([
            'quantity' => 100,
            'converted_quantity_g' => 100,
        ]);
        $this->seed(RealisticMenuNutritionSeeder::class);
        $this->assertSame(2000.0, (float) $recipe->fresh()->ingredients->first()->quantity);
        $this->seed(RealisticMenuNutritionSeeder::class);
        $this->assertSame(2000.0, (float) $recipe->fresh()->ingredients->first()->quantity);
    }
}
