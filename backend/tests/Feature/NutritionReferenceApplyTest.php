<?php

namespace Tests\Feature;

use App\Models\Ingredient;
use App\Models\IngredientCategory;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Storage;
use PHPUnit\Framework\Attributes\Test;
use Tests\TestCase;

class NutritionReferenceApplyTest extends TestCase
{
    use RefreshDatabase;

    #[Test]
    public function it_applies_a_reviewed_usda_match_with_translation_and_26_nutrients_transactionally(): void
    {
        Storage::fake('local');
        $category = IngredientCategory::query()->create(['name' => 'Seasoning']);
        $ingredient = Ingredient::query()->create([
            'category_id' => $category->id,
            'name' => 'Salt',
            'name_th' => 'เกลือ',
            'base_unit' => 'g',
            'cost_per_unit' => 2.5,
            'supplier' => 'Original supplier',
            'notes' => 'Keep this note',
            'is_active' => true,
        ]);
        $nutrients = collect(config('thaifcd.nutrients'))->mapWithKeys(fn (array $definition, int $index) => [
            $definition['code'] => [
                ...$definition,
                'value' => $index + 1,
                'source_tag' => (string) (1000 + $index),
                'status' => 'available',
            ],
        ])->all();
        $report = [
            'mode' => 'dry_run',
            'rows' => [[
                'ingredient_id' => $ingredient->id,
                'original_name' => 'Salt',
                'original_name_th' => 'เกลือ',
                'status' => 'matched',
                'selected_source' => 'USDA',
                'source_record_id' => '746775',
                'source_data_type' => 'Foundation',
                'source_release' => '2026-04',
                'match_method' => 'curated_usda_override',
                'match_score' => 1,
                'proposed_name' => 'Salt, table, iodized',
                'proposed_name_th' => 'เกลือบริโภคเสริมไอโอดีน',
                'source_url' => 'https://fdc.nal.usda.gov/food-details/746775/nutrients',
                'reason' => 'Reviewed exact match.',
                'nutrients' => $nutrients,
            ]],
        ];
        Storage::disk('local')->put('nutrition_reference/test-report.json', json_encode($report, JSON_THROW_ON_ERROR));

        $exitCode = Artisan::call('ingredients:nutrition-reference-apply', [
            'report' => Storage::disk('local')->path('nutrition_reference/test-report.json'),
            '--source' => 'USDA',
            '--yes' => true,
        ]);

        $this->assertSame(0, $exitCode, Artisan::output());
        $ingredient->refresh();
        $this->assertSame('Salt, table, iodized', $ingredient->name);
        $this->assertSame('เกลือบริโภคเสริมไอโอดีน', $ingredient->name_th);
        $this->assertSame('Original supplier', $ingredient->supplier);
        $this->assertSame('Keep this note', $ingredient->notes);
        $this->assertEqualsCanonicalizing(['Salt', 'เกลือ'], $ingredient->aliases()->pluck('alias')->all());
        $this->assertSame(26, $ingredient->nutrientValues()->count());
        $this->assertDatabaseHas('ingredient_source_references', [
            'ingredient_id' => $ingredient->id,
            'source_record_id' => '746775',
            'is_primary' => true,
        ]);
    }

    #[Test]
    public function it_clears_stale_legacy_values_when_the_reviewed_source_did_not_analyse_them(): void
    {
        Storage::fake('local');
        $category = IngredientCategory::query()->create(['name' => 'Seasoning']);
        $ingredient = Ingredient::query()->create([
            'category_id' => $category->id,
            'name' => 'Example paste',
            'name_th' => 'เครื่องแกงตัวอย่าง',
            'base_unit' => 'g',
            'calories_100g' => 120,
            'protein_100g' => 3,
            'carbs_100g' => 15,
            'fat_100g' => 5,
            'sugar_100g' => 2,
            'sodium_100g' => 2800,
            'nutrition_source' => 'Manual',
            'is_active' => true,
        ]);
        $nutrients = collect(config('thaifcd.nutrients'))->mapWithKeys(fn (array $definition) => [
            $definition['code'] => [
                ...$definition,
                'value' => null,
                'source_tag' => null,
                'status' => 'not_analysed',
            ],
        ])->all();
        $nutrients['protein']['value'] = 4.2;
        $nutrients['protein']['status'] = 'available';
        $report = [
            'mode' => 'dry_run',
            'rows' => [[
                'ingredient_id' => $ingredient->id,
                'original_name' => $ingredient->name,
                'original_name_th' => $ingredient->name_th,
                'status' => 'matched',
                'selected_source' => 'USDA',
                'source_record_id' => 'test-source-gap',
                'source_data_type' => 'Test dataset',
                'source_release' => 'test',
                'match_method' => 'test',
                'match_score' => 1,
                'proposed_name' => $ingredient->name,
                'proposed_name_th' => $ingredient->name_th,
                'source_url' => null,
                'reason' => 'Test source gaps.',
                'nutrients' => $nutrients,
            ]],
        ];
        Storage::disk('local')->put('nutrition_reference/source-gap-report.json', json_encode($report, JSON_THROW_ON_ERROR));

        $exitCode = Artisan::call('ingredients:nutrition-reference-apply', [
            'report' => Storage::disk('local')->path('nutrition_reference/source-gap-report.json'),
            '--source' => 'USDA',
            '--yes' => true,
        ]);

        $this->assertSame(0, $exitCode, Artisan::output());
        $ingredient->refresh();
        $this->assertSame(0.0, $ingredient->calories_100g);
        $this->assertSame(4.2, $ingredient->protein_100g);
        $this->assertSame(0.0, $ingredient->carbs_100g);
        $this->assertSame(0.0, $ingredient->fat_100g);
        $this->assertSame(0.0, $ingredient->sugar_100g);
        $this->assertSame(0.0, $ingredient->sodium_100g);
        $this->assertDatabaseHas('ingredient_nutrient_values', [
            'ingredient_id' => $ingredient->id,
            'nutrient_definition_id' => \App\Models\NutrientDefinition::query()->where('code', 'energy')->value('id'),
            'value' => null,
            'status' => 'not_analysed',
        ]);
    }
}
