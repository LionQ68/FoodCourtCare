<?php

namespace Tests\Feature;

use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\IngredientNutrientValue;
use App\Models\NutrientDefinition;
use App\Services\AnamaiThaiFcdClient;
use App\Services\ThaiFcdClient;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Storage;
use Mockery\MockInterface;
use Tests\TestCase;

class RepairReviewedMenuNutritionGapsTest extends TestCase
{
    use RefreshDatabase;

    public function test_it_fills_reviewed_source_gaps_and_migrates_the_vendor_entered_value(): void
    {
        Storage::fake('local');
        $category = IngredientCategory::query()->create(['name' => 'Reviewed ingredients']);
        foreach ([
            34 => ['name' => 'Chilli paste', 'name_th' => 'เครื่องแกงเผ็ด', 'sugar_100g' => 0],
            36 => ['name' => 'Yardlong bean, raw', 'name_th' => 'ถั่วฝักยาว, ดิบ', 'sugar_100g' => 2],
            69 => ['name' => 'Pepper, sweet, green, raw', 'name_th' => 'พริกหวานสีเขียว ดิบ', 'sugar_100g' => 0],
        ] as $id => $record) {
            Ingredient::query()->forceCreate([
                'id' => $id,
                'category_id' => $category->id,
                ...$record,
                'base_unit' => 'g',
                'nutrition_source' => 'ThaiFCD',
                'is_active' => true,
            ]);
        }
        foreach ([34 => ['energy', 'sugar', 'sodium'], 36 => ['sugar'], 69 => ['sugar']] as $ingredientId => $codes) {
            foreach ($codes as $code) {
                IngredientNutrientValue::query()->create([
                    'ingredient_id' => $ingredientId,
                    'nutrient_definition_id' => NutrientDefinition::query()->where('code', $code)->value('id'),
                    'value' => null,
                    'status' => 'not_analysed',
                ]);
            }
        }

        $this->mock(ThaiFcdClient::class, function (MockInterface $mock) {
            $mock->shouldReceive('food')->once()->with('296')->andReturn([
                'food_id' => '296',
                'name' => 'Paste, curry, red, (Nam phrik kaeng dang)',
                'name_th' => 'น้ำพริกแกงแดง',
                'source_url' => 'https://inmu.example/296',
            ]);
            $mock->shouldReceive('selectedNutrients')->once()->andReturn([
                'energy' => ['value' => 93, 'source_tag' => 'ENERC'],
                'sugar' => ['value' => 4.48, 'source_tag' => 'SUGAR'],
                'sodium' => ['value' => 4171, 'source_tag' => 'NA'],
            ]);
        });
        $this->mock(AnamaiThaiFcdClient::class, function (MockInterface $mock) {
            $mock->shouldReceive('food')->once()->with('04271')->andReturn([
                'food_id' => '04271',
                'name' => null,
                'name_th' => 'พริกหวานสีเขียว',
                'source_url' => 'https://anamai.example/04271',
            ]);
            $mock->shouldReceive('selectedNutrients')->once()->andReturn([
                'sugar' => ['value' => 0, 'source_tag' => 'sugar'],
            ]);
        });

        $exitCode = Artisan::call('ingredients:nutrition-repair-menu-gaps', [
            '--apply' => true,
            '--yes' => true,
        ]);

        $this->assertSame(0, $exitCode, Artisan::output());
        $this->assertNutrient(34, 'energy', 93);
        $this->assertNutrient(34, 'sugar', 4.48);
        $this->assertNutrient(34, 'sodium', 4171);
        $this->assertNutrient(36, 'sugar', 2);
        $this->assertNutrient(69, 'sugar', 0);
        $this->assertDatabaseHas('ingredient_source_references', [
            'ingredient_id' => 36,
            'source_record_id' => 'VENDOR-ENTRY:36:sugar',
            'verification_status' => 'user_provided',
            'is_primary' => false,
        ]);
        $this->assertNotEmpty(Storage::disk('local')->allFiles('nutrition_reference/backups'));
    }

    private function assertNutrient(int $ingredientId, string $code, float|int $value): void
    {
        $this->assertDatabaseHas('ingredient_nutrient_values', [
            'ingredient_id' => $ingredientId,
            'nutrient_definition_id' => NutrientDefinition::query()->where('code', $code)->value('id'),
            'value' => $value,
            'status' => 'available',
        ]);
    }
}
