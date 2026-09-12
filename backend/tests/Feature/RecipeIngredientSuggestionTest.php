<?php

namespace Tests\Feature;

use App\Models\Food;
use App\Models\FoodSearchTerm;
use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\Recipe;
use App\Models\RecipeIngredient;
use App\Models\RecipeSuggestionChoice;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RecipeIngredientSuggestionTest extends TestCase
{
    use RefreshDatabase;

    private User $vendorUser;

    private Vendor $vendor;

    protected function setUp(): void
    {
        parent::setUp();

        $role = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $this->vendorUser = User::factory()->create(['role_id' => $role->id]);
        $this->vendor = Vendor::query()->create([
            'user_id' => $this->vendorUser->id,
            'name' => 'Suggestion Test Vendor',
            'shop_name' => 'ร้านทดสอบสูตรแนะนำ',
            'slug' => 'suggestion-test-vendor',
            'is_open' => true,
            'is_active' => true,
        ]);

        $category = IngredientCategory::query()->create(['name' => 'Suggestion']);
        foreach ([
            ['Rice', 'ข้าวสวย', 'g', 'cup', 150],
            ['Minced Pork', 'หมูสับ', 'g', 'pack', 100],
            ['Basil', 'ใบกะเพรา', 'g', 'g', 1],
            ['Garlic', 'กระเทียม', 'g', 'piece', 3],
            ['Chili', 'พริกขี้หนูสด', 'g', 'piece', 1],
            ['Cooking Oil', 'น้ำมันพืช', 'ml', 'tablespoon', 15],
            ['Oyster Sauce', 'ซอสหอยนางรม', 'ml', 'tablespoon', 15],
            ['Soy Sauce', 'ซีอิ๊วขาว', 'ml', 'tablespoon', 15],
            ['Fish Sauce', 'น้ำปลา', 'ml', 'tablespoon', 15],
            ['Sugar', 'น้ำตาล', 'g', 'teaspoon', 4],
            ['Egg', 'ไข่ไก่', 'g', 'egg', 50],
            ['Red Curry Paste', 'พริกแกงเผ็ด', 'g', 'tablespoon', 15],
            ['Kaffir Lime Leaf', 'ใบมะกรูด', 'g', 'piece', 2],
            ['Sliced Pork', 'หมูชิ้น', 'g', 'pack', 100],
            ['Pepper', 'พริกไทย', 'g', 'teaspoon', 2],
            ['Onion', 'หอมหัวใหญ่', 'g', 'piece', 100],
            ['Green Curry Paste', 'พริกแกงเขียวหวาน', 'g', 'tablespoon', 15],
            ['Chicken Thigh', 'สะโพกไก่', 'g', 'pack', 100],
        ] as [$name, $nameTh, $baseUnit, $displayUnit, $weight]) {
            Ingredient::query()->create([
                'category_id' => $category->id,
                'name' => $name,
                'name_th' => $nameTh,
                'base_unit' => $baseUnit,
                'display_unit' => $displayUnit,
                'weight_per_unit' => $weight,
                'density_g_per_ml' => $baseUnit === 'ml' ? 1 : null,
                'calories_100g' => 1,
                'protein_100g' => 1,
                'carbs_100g' => 1,
                'fat_100g' => 1,
                'sugar_100g' => 1,
                'sodium_100g' => 1,
                'nutrition_source' => 'Manual',
                'is_active' => true,
            ]);
        }
    }

    public function test_typo_tolerant_kaprao_name_returns_reviewable_template_without_persisting(): void
    {
        $recipeCount = Recipe::query()->count();
        $rowCount = RecipeIngredient::query()->count();

        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/suggest-ingredients', [
                'menu_name' => 'ข้าวกระเพราะหมูสับไข่ดาว',
                'recipe_type' => 'per_serving',
                'yield_servings' => 1,
            ])
            ->assertOk()
            ->assertJsonPath('data.decision', 'suggest_draft')
            ->assertJsonPath('data.source', 'name_template')
            ->assertJsonPath('data.recipe_type', 'per_serving')
            ->assertJsonPath('data.yield_servings', 1)
            ->assertJsonPath('data.allergen_status', 'unverified')
            ->assertJsonPath('data.confidence_label', 'สูง');

        $rows = collect($response->json('data.ingredients'))->keyBy('name');
        $this->assertSame(150, (int) $rows['Rice']['quantity']);
        $this->assertSame(90, (int) $rows['Minced Pork']['quantity']);
        $this->assertSame(10, (int) $rows['Basil']['quantity']);
        $this->assertSame(1, (int) $rows['Egg']['quantity']);
        $this->assertSame(13, (int) $rows['Cooking Oil']['quantity']);
        $this->assertNotEmpty($response->json('data.warnings'));
        $this->assertSame($recipeCount, Recipe::query()->count());
        $this->assertSame($rowCount, RecipeIngredient::query()->count());
    }

    public function test_batch_suggestion_scales_draft_by_positive_whole_yield(): void
    {
        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/suggest-ingredients', [
                'menu_name' => 'ข้าวกะเพราหมูสับ',
                'recipe_type' => 'batch',
                'yield_servings' => 20,
            ])
            ->assertOk()
            ->assertJsonPath('data.recipe_type', 'batch')
            ->assertJsonPath('data.yield_servings', 20);

        $rows = collect($response->json('data.ingredients'))->keyBy('name');
        $this->assertSame(3000, (int) $rows['Rice']['quantity']);
        $this->assertSame(1800, (int) $rows['Minced Pork']['quantity']);
        $this->assertSame(200, (int) $rows['Basil']['quantity']);
    }

    public function test_fractional_or_zero_batch_yield_is_rejected(): void
    {
        foreach ([0, 1.5] as $yield) {
            $this->actingAs($this->vendorUser)
                ->postJson('/api/vendor/recipes/suggest-ingredients', [
                    'menu_name' => 'ข้าวกะเพราหมูสับ',
                    'recipe_type' => 'batch',
                    'yield_servings' => $yield,
                ])
                ->assertUnprocessable()
                ->assertJsonValidationErrors('yield_servings');
        }

        $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/suggest-ingredients', [
                'menu_name' => 'ข้าวกะเพราหมูสับ',
                'recipe_type' => 'batch',
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('yield_servings');

        $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/suggest-ingredients', [
                'menu_name' => 'ข้าวกะเพราหมูสับ',
                'servings' => 20,
            ])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('servings');
    }

    public function test_unknown_name_returns_no_match_instead_of_inventing_ingredients(): void
    {
        $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/suggest-ingredients', [
                'menu_name' => 'เมนูลับจักรวาล',
            ])
            ->assertOk()
            ->assertJsonPath('data.decision', 'no_match')
            ->assertJsonPath('data.source', 'no_match')
            ->assertJsonCount(0, 'data.ingredients');
    }

    public function test_marketing_name_asks_vendor_to_choose_a_similar_menu(): void
    {
        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/suggest-ingredients', [
                'menu_name' => 'ข้าวหมูภูเขาไฟระเบิดสูตรยาย',
            ])
            ->assertOk()
            ->assertJsonPath('data.decision', 'needs_clarification')
            ->assertJsonPath('data.source', 'clarification')
            ->assertJsonPath('data.detected_terms.0', 'ข้าว')
            ->assertJsonPath('data.detected_terms.1', 'หมู')
            ->assertJsonPath('data.ignored_terms.0', 'ภูเขาไฟระเบิด')
            ->assertJsonPath('data.ignored_terms.1', 'สูตรยาย')
            ->assertJsonCount(0, 'data.ingredients')
            ->assertJsonCount(4, 'data.similar_menus');

        $candidates = collect($response->json('data.similar_menus'));
        $this->assertSame('ข้าวคั่วกลิ้งหมูสับ', $candidates->first()['name']);
        $this->assertTrue($candidates->every(fn ($candidate) => ! str_starts_with($candidate['name'], 'แกง')));
        $response->assertJsonPath('data.semantic_signals.0.key', 'spicy');
        $this->assertTrue($candidates->every(fn ($candidate) => count($candidate['ingredients']) > 0));
        $this->assertTrue($candidates->every(fn ($candidate) => $candidate['allergen_status'] === 'unverified'));
    }

    public function test_kua_kling_typo_uses_reviewable_kua_kling_template(): void
    {
        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/suggest-ingredients', [
                'menu_name' => 'คั่วกลิ่งหมู',
            ])
            ->assertOk()
            ->assertJsonPath('data.decision', 'suggest_draft')
            ->assertJsonPath('data.source', 'name_template')
            ->assertJsonPath('data.confidence_label', 'สูง');

        $rows = collect($response->json('data.ingredients'))->keyBy('name');
        $this->assertSame(100, (int) $rows['Minced Pork']['quantity']);
        $this->assertSame(15, (int) $rows['Red Curry Paste']['quantity']);
        $this->assertSame(2, (int) $rows['Kaffir Lime Leaf']['quantity']);
        $this->assertSame(5, (int) $rows['Fish Sauce']['quantity']);
    }

    public function test_longest_specific_alias_wins_for_new_made_to_order_template(): void
    {
        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/suggest-ingredients', [
                'menu_name' => 'ข้าวผัดพริกแกงหมู',
            ])
            ->assertOk()
            ->assertJsonPath('data.decision', 'suggest_draft')
            ->assertJsonPath('data.candidate_key', 'template:pad_prik_gaeng')
            ->assertJsonPath('data.source_label', 'แม่แบบผัดพริกแกงจากชื่อเมนู');

        $ingredients = collect($response->json('data.ingredients'))->pluck('name');
        $this->assertTrue($ingredients->contains('Red Curry Paste'));
        $this->assertTrue($ingredients->contains('Sliced Pork'));
    }

    public function test_new_curry_rice_template_returns_reviewable_green_curry_draft(): void
    {
        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/suggest-ingredients', [
                'menu_name' => 'แกงเขียวหวานไก่',
            ])
            ->assertOk()
            ->assertJsonPath('data.candidate_key', 'template:green_curry')
            ->assertJsonPath('data.allergen_status', 'unverified');

        $ingredients = collect($response->json('data.ingredients'))->pluck('name');
        $this->assertTrue($ingredients->contains('Green Curry Paste'));
        $this->assertTrue($ingredients->contains('Chicken Thigh'));
    }

    public function test_indexed_vendor_recipe_is_ranked_before_global_templates(): void
    {
        $food = Food::query()->create([
            'name' => 'ข้าวหมูผัดซอสสูตรร้าน',
            'slug' => 'vendor-indexed-pork-rice',
        ]);
        VendorMenu::query()->create([
            'vendor_id' => $this->vendor->id,
            'food_id' => $food->id,
            'price' => 50,
            'cook_time_minutes' => 10,
            'is_available' => true,
        ]);
        $recipe = Recipe::query()->create([
            'food_id' => $food->id,
            'name' => 'สูตรหมูผัดซอสของร้าน',
            'recipe_type' => 'per_serving',
            'yield_servings' => 1,
            'version' => 1,
            'is_active' => true,
        ]);
        RecipeIngredient::query()->create([
            'recipe_id' => $recipe->id,
            'ingredient_id' => Ingredient::query()->where('name', 'Sliced Pork')->value('id'),
            'quantity' => 95,
            'unit' => 'g',
            'converted_quantity_g' => 95,
            'loss_percent' => 0,
            'optional' => false,
            'sort_order' => 0,
        ]);

        $this->assertTrue(FoodSearchTerm::query()->where('food_id', $food->id)->where('term', 'หมู')->exists());

        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/suggest-ingredients', [
                'menu_name' => 'ข้าวหมูจักรวาลแสงเหนือปราสาทลอยฟ้าสูตรยาย',
            ])
            ->assertOk()
            ->assertJsonPath('data.decision', 'needs_clarification')
            ->assertJsonPath('data.similar_menus.0.source', 'vendor_recipe')
            ->assertJsonPath('data.similar_menus.0.name', 'ข้าวหมูผัดซอสสูตรร้าน');

        $this->assertSame(95, (int) $response->json('data.similar_menus.0.ingredients.0.quantity'));
    }

    public function test_saved_choice_is_learned_only_after_menu_is_persisted(): void
    {
        $rice = Ingredient::query()->where('name', 'Rice')->firstOrFail();
        $pork = Ingredient::query()->where('name', 'Sliced Pork')->firstOrFail();

        $this->assertDatabaseCount('recipe_suggestion_choices', 0);

        $created = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/menus', [
                'name' => 'ข้าวหมูภูเขาไฟระเบิดสูตรยาย',
                'price' => 55,
                'cook_time_minutes' => 10,
                'recipe_type' => 'per_serving',
                'yield_servings' => 1,
                'ingredients' => [
                    ['ingredient_id' => $rice->id, 'quantity' => 150, 'unit' => 'g', 'loss_percent' => 0],
                    ['ingredient_id' => $pork->id, 'quantity' => 95, 'unit' => 'g', 'loss_percent' => 0],
                ],
                'suggestion_context' => [
                    'original_menu_name' => 'ข้าวหมูภูเขาไฟระเบิดสูตรยาย',
                    'candidate_key' => 'template:kaprao',
                    'candidate_name' => 'ข้าวกะเพราหมู',
                ],
            ])
            ->assertCreated();

        $choice = RecipeSuggestionChoice::query()->firstOrFail();
        $this->assertSame('ข้าวหมู', $choice->normalized_menu_name);
        $this->assertSame('template:kaprao', $choice->candidate_key);
        $this->assertNotNull($choice->recipe_id);

        $response = $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/suggest-ingredients', [
                'menu_name' => 'ข้าวหมูสูตรแม่พิเศษ',
            ])
            ->assertOk()
            ->assertJsonPath('data.decision', 'suggest_draft')
            ->assertJsonPath('data.source', 'learned_recipe')
            ->assertJsonPath('data.source_label', 'สูตรที่ร้านเคยยืนยันสำหรับชื่อใกล้เคียงนี้');

        $rows = collect($response->json('data.ingredients'))->keyBy('name');
        $this->assertSame(150, (int) $rows['Rice']['quantity']);
        $this->assertSame(95, (int) $rows['Sliced Pork']['quantity']);
        $this->assertSame((int) $created->json('data.active_recipe.id'), (int) $choice->recipe_id);
    }

    public function test_existing_recipe_search_is_limited_to_the_current_vendor(): void
    {
        $vendorRole = Role::query()->where('slug', 'vendor')->firstOrFail();
        $competitorUser = User::factory()->create(['role_id' => $vendorRole->id]);
        $competitor = Vendor::query()->create([
            'user_id' => $competitorUser->id,
            'name' => 'Competitor',
            'shop_name' => 'ร้านคู่แข่ง',
            'slug' => 'competitor-suggestion-test',
            'is_open' => true,
            'is_active' => true,
        ]);
        $ingredient = Ingredient::query()->where('name', 'Minced Pork')->firstOrFail();
        $food = Food::query()->create([
            'name' => 'สูตรลับดาวอังคาร',
            'slug' => 'secret-mars-recipe',
        ]);
        VendorMenu::query()->create([
            'vendor_id' => $competitor->id,
            'food_id' => $food->id,
            'price' => 99,
            'cook_time_minutes' => 10,
            'is_available' => true,
        ]);
        $recipe = Recipe::query()->create([
            'food_id' => $food->id,
            'name' => 'สูตรลับคู่แข่ง',
            'recipe_type' => 'per_serving',
            'yield_servings' => 1,
            'version' => 1,
            'is_active' => true,
        ]);
        RecipeIngredient::query()->create([
            'recipe_id' => $recipe->id,
            'ingredient_id' => $ingredient->id,
            'quantity' => 777,
            'unit' => 'g',
            'converted_quantity_g' => 777,
            'loss_percent' => 0,
            'optional' => false,
            'sort_order' => 0,
        ]);

        $this->actingAs($this->vendorUser)
            ->postJson('/api/vendor/recipes/suggest-ingredients', [
                'menu_name' => 'สูตรลับดาวอังคาร',
            ])
            ->assertOk()
            ->assertJsonPath('data.source', 'no_match')
            ->assertJsonCount(0, 'data.ingredients');
    }
}
