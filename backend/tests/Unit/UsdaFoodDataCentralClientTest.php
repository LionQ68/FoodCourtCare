<?php

namespace Tests\Unit;

use App\Services\UsdaFoodDataCentralClient;
use Illuminate\Support\Facades\Storage;
use PHPUnit\Framework\Attributes\Test;
use Tests\TestCase;

class UsdaFoodDataCentralClientTest extends TestCase
{
    private string $datasetPath = 'usda/tests/foundation.json';

    protected function setUp(): void
    {
        parent::setUp();
        Storage::disk('local')->put($this->datasetPath, json_encode([
            'FoundationFoods' => [[
                'fdcId' => 123,
                'description' => 'Chicken, breast, raw',
                'dataType' => 'Foundation',
                'publicationDate' => '4/1/2026',
                'foodNutrients' => [
                    ['nutrient' => ['id' => 1008, 'name' => 'Energy', 'unitName' => 'kcal'], 'amount' => 120],
                    ['nutrient' => ['id' => 1003, 'name' => 'Protein', 'unitName' => 'g'], 'amount' => 0],
                ],
            ]],
        ], JSON_UNESCAPED_UNICODE));
        config()->set('usda.datasets', [[
            'name' => 'Foundation',
            'release' => '2026-04',
            'array_key' => 'FoundationFoods',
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
    public function it_streams_official_records_and_maps_the_selected_nutrients(): void
    {
        $food = app(UsdaFoodDataCentralClient::class)->catalog()[0];

        $this->assertSame('123', $food['fdc_id']);
        $this->assertSame('Chicken, breast, raw', $food['name']);
        $this->assertSame(120.0, $food['nutrients']['energy']['value']);
        $this->assertSame('available', $food['nutrients']['protein']['status']);
        $this->assertSame(0.0, $food['nutrients']['protein']['value']);
        $this->assertSame('https://fdc.nal.usda.gov/food-details/123/nutrients', $food['source_url']);
    }
}
