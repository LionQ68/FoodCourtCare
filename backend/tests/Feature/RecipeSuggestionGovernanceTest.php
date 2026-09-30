<?php

namespace Tests\Feature;

use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\MenuNameAlias;
use App\Models\RecipeSuggestionEvent;
use App\Models\RecipeTemplate;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Services\RecipeTemplateCatalogService;
use App\Support\MenuNameNormalizer;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RecipeSuggestionGovernanceTest extends TestCase
{
    use RefreshDatabase;

    private User $vendorUser;

    private User $adminUser;

    private Ingredient $ingredient;

    protected function setUp(): void
    {
        parent::setUp();
        $vendorRole = Role::query()->create(['name' => 'Vendor', 'slug' => 'vendor']);
        $adminRole = Role::query()->create(['name' => 'Admin', 'slug' => 'admin']);
        $this->vendorUser = User::factory()->create(['role_id' => $vendorRole->id]);
        $this->adminUser = User::factory()->create(['role_id' => $adminRole->id]);
        Vendor::query()->create([
            'user_id' => $this->vendorUser->id,
            'name' => 'Governance Vendor',
            'shop_name' => 'ร้านทดสอบ governance',
            'slug' => 'governance-vendor',
            'is_open' => true,
            'is_active' => true,
        ]);
        $category = IngredientCategory::query()->create(['name' => 'Governance']);
        $this->ingredient = Ingredient::query()->create([
            'category_id' => $category->id,
            'name' => 'Rice',
            'name_th' => 'ข้าวสวย',
            'base_unit' => 'g',
            'display_unit' => 'g',
            'weight_per_unit' => 1,
            'calories_100g' => 130,
            'protein_100g' => 2.7,
            'carbs_100g' => 28,
            'fat_100g' => 0.3,
            'sugar_100g' => 0,
            'sodium_100g' => 1,
            'nutrition_source' => 'Manual',
            'is_active' => true,
        ]);
        app(RecipeTemplateCatalogService::class)->forgetCache();
        MenuNameNormalizer::clearAliasCache();
    }

    public function test_vendor_feedback_is_scoped_to_its_suggestion_session(): void
    {
        $response = $this->actingAs($this->vendorUser)->postJson('/api/vendor/recipes/suggest-ingredients', [
            'menu_name' => 'เมนูลับเฉพาะร้าน',
            'recipe_type' => 'per_serving',
        ])->assertOk();
        $sessionId = $response->json('data.suggestion_session_id');
        $this->assertIsString($sessionId);

        $this->actingAs($this->vendorUser)->postJson('/api/vendor/recipes/suggestion-feedback', [
            'session_id' => $sessionId,
            'event_type' => 'no_similar',
        ])->assertNoContent();

        $this->assertDatabaseHas('recipe_suggestion_events', [
            'session_id' => $sessionId,
            'event_type' => 'suggested',
        ]);
        $this->assertDatabaseHas('recipe_suggestion_events', [
            'session_id' => $sessionId,
            'event_type' => 'no_similar',
        ]);
    }

    public function test_admin_can_version_and_approve_a_reviewed_template(): void
    {
        $created = $this->actingAs($this->adminUser)->postJson('/api/admin/recipe-templates', [
            'key' => 'rice_bowl',
            'label' => 'ข้าวชาม',
            'name_pattern' => '{base}{protein}ชาม',
            'aliases' => ['ข้าวชาม'],
            'semantic_tags' => ['traditional'],
            'ingredients' => [[
                'ingredient_id' => $this->ingredient->id,
                'quantity' => 150,
                'unit' => 'g',
            ]],
        ])->assertCreated()->assertJsonPath('data.status', 'draft');

        $templateId = $created->json('data.id');
        $this->actingAs($this->adminUser)
            ->patchJson("/api/admin/recipe-templates/{$templateId}/approve", ['review_note' => 'ตรวจสูตรแล้ว'])
            ->assertOk()
            ->assertJsonPath('data.status', 'approved')
            ->assertJsonPath('data.is_active', true);

        $this->assertSame($this->adminUser->id, RecipeTemplate::findOrFail($templateId)->reviewed_by);
    }

    public function test_admin_can_edit_as_a_new_version_and_soft_delete_a_template(): void
    {
        $template = RecipeTemplate::query()->create([
            'key' => 'editable_template',
            'label' => 'แม่แบบเดิม',
            'name_pattern' => '{base}เดิม',
            'aliases' => ['เมนูเดิม'],
            'semantic_tags' => [],
            'version' => 1,
            'status' => 'approved',
            'is_active' => true,
            'created_by' => $this->adminUser->id,
        ]);
        $template->ingredients()->create([
            'ingredient_id' => $this->ingredient->id,
            'quantity' => 100,
            'unit' => 'g',
            'sort_order' => 0,
        ]);

        $revision = $this->actingAs($this->adminUser)
            ->putJson("/api/admin/recipe-templates/{$template->id}", [
                'label' => 'แม่แบบแก้ไข',
                'ingredients' => [[
                    'ingredient_id' => $this->ingredient->id,
                    'quantity' => 120,
                    'unit' => 'g',
                ]],
            ])
            ->assertOk()
            ->assertJsonPath('data.version', 2)
            ->assertJsonPath('data.status', 'draft')
            ->assertJsonPath('data.label', 'แม่แบบแก้ไข');

        $revisionId = $revision->json('data.id');
        $this->actingAs($this->adminUser)
            ->deleteJson("/api/admin/recipe-templates/{$revisionId}")
            ->assertNoContent();

        $this->assertSoftDeleted('recipe_templates', ['id' => $revisionId]);
        $this->assertDatabaseHas('recipe_template_ingredients', [
            'recipe_template_id' => $revisionId,
            'ingredient_id' => $this->ingredient->id,
        ]);
        $this->actingAs($this->adminUser)
            ->getJson('/api/admin/recipe-templates')
            ->assertOk()
            ->assertJsonMissing(['id' => $revisionId]);
    }

    public function test_approved_alias_changes_normalization_but_draft_does_not(): void
    {
        $draft = $this->actingAs($this->adminUser)->postJson('/api/admin/menu-name-aliases', [
            'alias' => 'ผัดไฟแดง',
            'canonical_term' => 'กะเพรา',
            'term_type' => 'colloquial',
        ])->assertCreated();

        $this->assertStringContainsString('ผัดไฟแดง', MenuNameNormalizer::normalize('ข้าวผัดไฟแดงหมู'));
        $this->actingAs($this->adminUser)
            ->patchJson('/api/admin/menu-name-aliases/'.$draft->json('data.id').'/approve')
            ->assertOk();
        $this->assertSame('ข้าวกะเพราหมู', MenuNameNormalizer::normalize('ข้าวผัดไฟแดงหมู'));

        $this->assertTrue(MenuNameAlias::query()->where('alias', 'ผัดไฟแดง')->where('is_active', true)->exists());
    }

    public function test_admin_can_view_feedback_analytics(): void
    {
        $vendorId = $this->vendorUser->vendors()->value('id');
        RecipeSuggestionEvent::query()->create([
            'session_id' => fake()->uuid(),
            'vendor_id' => $vendorId,
            'menu_name' => 'เมนูใหม่',
            'normalized_menu_name' => 'เมนูใหม่',
            'event_type' => 'suggested',
            'decision' => 'no_match',
        ]);

        $this->actingAs($this->adminUser)
            ->getJson('/api/admin/recipe-suggestions/analytics?days=30')
            ->assertOk()
            ->assertJsonPath('data.suggestions', 1)
            ->assertJsonPath('data.period_days', 30);
    }

    public function test_twenty_expansion_templates_are_seeded_and_active(): void
    {
        $this->assertCount(20, config('menu_ingredient_template_expansion'));
        $this->assertSame(20, RecipeTemplate::query()
            ->whereIn('key', array_keys(config('menu_ingredient_template_expansion')))
            ->where('status', 'approved')
            ->where('is_active', true)
            ->count());
        $expansionKeys = array_keys(config('menu_ingredient_template_expansion'));
        $this->assertSame(10, RecipeTemplate::query()->whereIn('key', $expansionKeys)->where('menu_group', 'made_to_order')->count());
        $this->assertSame(10, RecipeTemplate::query()->whereIn('key', $expansionKeys)->where('menu_group', 'curry_rice')->count());
    }
}
