<?php

namespace Tests\Feature;

use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\IngredientNutrientValue;
use App\Models\NutrientDefinition;
use App\Services\UsdaFoodDataCentralClient;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Storage;
use Mockery\MockInterface;
use Tests\TestCase;

class FillVerifiedIngredientNutrientGapsTest extends TestCase
{
    use RefreshDatabase;

    public function test_it_fills_only_reviewed_missing_values_and_records_supplementary_sources(): void
    {
        Storage::fake('local');
        $category = IngredientCategory::query()->create(['name' => 'Reviewed ingredients']);
        $records = [
            9 => ['name' => 'Garlic, fresh', 'name_th' => 'กระเทียม, สด'],
            13 => ['name' => 'Onion', 'name_th' => 'หอมหัวใหญ่'],
            32 => ['name' => 'Pork, meat, raw', 'name_th' => 'หมู, เนื้อ, ดิบ'],
        ];
        foreach ($records as $id => $record) {
            Ingredient::query()->forceCreate([
                'id' => $id,
                'category_id' => $category->id,
                ...$record,
                'base_unit' => 'g',
                'nutrition_source' => 'ThaiFCD',
                'is_active' => true,
            ]);
        }

        $targets = [
            9 => ['energy', 'carbohydrate', 'sugar'],
            13 => ['sugar'],
            32 => ['sugar', 'sodium'],
        ];
        foreach ($targets as $ingredientId => $codes) {
            foreach ($codes as $code) {
                IngredientNutrientValue::query()->create([
                    'ingredient_id' => $ingredientId,
                    'nutrient_definition_id' => NutrientDefinition::query()->where('code', $code)->value('id'),
                    'value' => null,
                    'status' => 'not_analysed',
                ]);
            }
        }

        $catalog = [
            $this->food('169230', 'Garlic, raw'),
            $this->food('170000', 'Onions, raw'),
            $this->food(
                '168220',
                'Pork, fresh, composite of trimmed retail cuts (leg, loin, shoulder), separable lean only, raw'
            ),
        ];
        $values = [
            '169230' => ['energy' => 149, 'carbohydrate' => 33.1, 'sugar' => 1],
            '170000' => ['sugar' => 4.24],
            '168220' => ['sugar' => 0, 'sodium' => 59],
        ];
        $this->mock(UsdaFoodDataCentralClient::class, function (MockInterface $mock) use ($catalog, $values) {
            $mock->shouldReceive('catalog')->once()->andReturn($catalog);
            $mock->shouldReceive('expandNutrients')->times(3)->andReturnUsing(
                fn (array $nutrients) => collect($values[$nutrients['record_id']])
                    ->mapWithKeys(fn (float|int $value, string $code) => [$code => [
                        'value' => $value,
                        'status' => 'available',
                        'source_tag' => 'test-'.$code,
                    ]])->all()
            );
        });

        $exitCode = Artisan::call('ingredients:nutrition-fill-verified-gaps', [
            '--apply' => true,
            '--yes' => true,
        ]);

        $this->assertSame(0, $exitCode, Artisan::output());
        $this->assertDatabaseHas('ingredient_nutrient_values', [
            'ingredient_id' => 9,
            'nutrient_definition_id' => NutrientDefinition::query()->where('code', 'energy')->value('id'),
            'value' => 149,
            'status' => 'available',
        ]);
        $this->assertDatabaseHas('ingredient_nutrient_values', [
            'ingredient_id' => 32,
            'nutrient_definition_id' => NutrientDefinition::query()->where('code', 'sodium')->value('id'),
            'value' => 59,
            'status' => 'available',
        ]);
        $this->assertDatabaseHas('ingredient_source_references', [
            'ingredient_id' => 32,
            'source_record_id' => '168220',
            'verification_status' => 'verified',
            'is_primary' => false,
        ]);
        $this->assertSame(59.0, Ingredient::query()->findOrFail(32)->sodium_100g);
        $this->assertNotEmpty(Storage::disk('local')->allFiles('nutrition_reference/backups'));
    }

    private function food(string $id, string $name): array
    {
        return [
            'fdc_id' => $id,
            'name' => $name,
            'data_type' => 'SR Legacy',
            'release' => '2018-04',
            'source_url' => "https://fdc.nal.usda.gov/food-details/{$id}/nutrients",
            'nutrients' => ['record_id' => $id],
        ];
    }
}
