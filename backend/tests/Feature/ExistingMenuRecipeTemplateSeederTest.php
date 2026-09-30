<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Food;
use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\Recipe;
use App\Models\RecipeTemplate;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Services\RecipeIngredientSuggestionService;
use App\Services\RecipeTemplateCatalogService;
use Database\Seeders\ExistingMenuRecipeTemplateSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ExistingMenuRecipeTemplateSeederTest extends TestCase
{
    use RefreshDatabase;

    public function test_it_creates_complete_templates_from_active_menu_recipes_without_duplicate_name_rules(): void
    {
        $role = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $owner = User::factory()->create(['role_id' => $role->id]);
        $vendor = Vendor::query()->create([
            'user_id' => $owner->id,
            'name' => 'Catalog Vendor',
            'shop_name' => 'ร้านแม่แบบ',
            'slug' => 'catalog-vendor',
            'is_open' => true,
            'is_active' => true,
        ]);
        $category = Category::query()->create(['name' => 'อาหารตามสั่ง', 'slug' => 'made-to-order']);
        $food = Food::query()->create([
            'category_id' => $category->id,
            'name' => 'ข้าวอกไก่ซอสทดสอบ',
            'slug' => 'test-chicken-rice',
        ]);
        VendorMenu::query()->create([
            'vendor_id' => $vendor->id,
            'food_id' => $food->id,
            'price' => 50,
            'cook_time_minutes' => 5,
            'is_available' => true,
        ]);

        $ingredientCategory = IngredientCategory::query()->create(['name' => 'Catalog Test']);
        $rice = $this->ingredient($ingredientCategory, 'Rice', 'ข้าวสวย');
        $chicken = $this->ingredient($ingredientCategory, 'Chicken Breast', 'อกไก่');
        $sauce = $this->ingredient($ingredientCategory, 'Catalog Test Sauce', 'ซอสทดสอบ');
        $recipe = Recipe::query()->create([
            'food_id' => $food->id,
            'name' => 'สูตรทดสอบ',
            'recipe_type' => 'per_serving',
            'yield_servings' => 1,
            'version' => 1,
            'is_active' => true,
        ]);
        foreach ([[$rice, 150], [$chicken, 100], [$sauce, 10]] as $index => [$ingredient, $quantity]) {
            $recipe->ingredients()->create([
                'ingredient_id' => $ingredient->id,
                'quantity' => $quantity,
                'unit' => 'g',
                'sort_order' => $index,
            ]);
        }

        $this->seed(ExistingMenuRecipeTemplateSeeder::class);

        $template = RecipeTemplate::query()
            ->where('key', 'like', RecipeTemplateCatalogService::CATALOG_MENU_PREFIX.'%')
            ->where('label', $food->name)
            ->with('ingredients')
            ->firstOrFail();
        $this->assertSame('approved', $template->status);
        $this->assertSame('made_to_order', $template->menu_group);
        $this->assertCount(3, $template->ingredients);

        app(RecipeTemplateCatalogService::class)->forgetCache();
        $suggestion = app(RecipeIngredientSuggestionService::class)
            ->suggest($food->name, null);

        $this->assertSame('name_template', $suggestion['source']);
        $this->assertCount(3, $suggestion['ingredients']);
        $quantities = collect($suggestion['ingredients'])->pluck('quantity', 'name');
        $this->assertSame(150.0, $quantities['Rice']);
        $this->assertSame(100.0, $quantities['Chicken Breast']);
    }

    private function ingredient(IngredientCategory $category, string $name, string $nameTh): Ingredient
    {
        return Ingredient::query()->create([
            'category_id' => $category->id,
            'name' => $name,
            'name_th' => $nameTh,
            'base_unit' => 'g',
            'display_unit' => 'g',
            'weight_per_unit' => 1,
            'calories_100g' => 0,
            'protein_100g' => 0,
            'carbs_100g' => 0,
            'fat_100g' => 0,
            'sugar_100g' => 0,
            'sodium_100g' => 0,
            'nutrition_source' => 'Manual',
            'is_active' => true,
        ]);
    }
}
