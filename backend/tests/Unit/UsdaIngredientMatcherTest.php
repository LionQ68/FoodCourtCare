<?php

namespace Tests\Unit;

use App\Models\Ingredient;
use App\Services\UsdaIngredientMatcher;
use Illuminate\Support\Facades\Storage;
use PHPUnit\Framework\Attributes\Test;
use Tests\TestCase;

class UsdaIngredientMatcherTest extends TestCase
{
    private string $datasetPath = 'usda/tests/matcher.json';

    protected function setUp(): void
    {
        parent::setUp();
        Storage::disk('local')->put($this->datasetPath, json_encode([
            'FoundationFoods' => [
                $this->food(10, 'Chicken, breast, raw'),
                $this->food(11, 'Chicken, breast, roasted'),
            ],
        ]));
        config()->set('usda.datasets', [[
            'name' => 'Foundation',
            'release' => '2026-04',
            'json_path' => $this->datasetPath,
        ]]);
        config()->set('usda.catalog_cache_path', null);
    }

    protected function tearDown(): void
    {
        Storage::disk('local')->delete($this->datasetPath);
        parent::tearDown();
    }

    #[Test]
    public function it_prefers_the_raw_foundation_food_and_returns_an_fdc_id(): void
    {
        $ingredient = new Ingredient(['name' => 'Chicken Breast', 'name_th' => 'อกไก่']);
        $ingredient->id = 7;
        $match = app(UsdaIngredientMatcher::class)->match($ingredient);

        $this->assertSame('matched', $match['status']);
        $this->assertSame('10', $match['source_record_id']);
        $this->assertSame('USDA', $match['source']);
        $this->assertSame('Chicken, breast, raw', $match['proposed_name']);
    }

    #[Test]
    public function it_rejects_a_different_food_that_only_contains_the_query_word(): void
    {
        Storage::disk('local')->put($this->datasetPath, json_encode([
            'FoundationFoods' => [$this->food(12, 'Sugar-apples, sweetsop, raw')],
        ]));

        $ingredient = new Ingredient(['name' => 'Sugar', 'name_th' => 'น้ำตาล']);
        $ingredient->id = 8;
        $match = app(UsdaIngredientMatcher::class)->match($ingredient, true);

        $this->assertSame('not_found', $match['status']);
    }

    #[Test]
    public function it_rejects_a_conflicting_preparation_state(): void
    {
        Storage::disk('local')->put($this->datasetPath, json_encode([
            'FoundationFoods' => [$this->food(13, 'Pumpkin, raw')],
        ]));

        $ingredient = new Ingredient(['name' => 'Steamed Pumpkin', 'name_th' => 'ฟักทองนึ่ง']);
        $ingredient->id = 9;
        $match = app(UsdaIngredientMatcher::class)->match($ingredient, true);

        $this->assertSame('not_found', $match['status']);
    }

    private function food(int $fdcId, string $description): array
    {
        return [
            'fdcId' => $fdcId,
            'description' => $description,
            'dataType' => 'Foundation',
            'foodNutrients' => [
                ['nutrient' => ['id' => 1008, 'name' => 'Energy', 'unitName' => 'kcal'], 'amount' => 120],
            ],
        ];
    }
}
