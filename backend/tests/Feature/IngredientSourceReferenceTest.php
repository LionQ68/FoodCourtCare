<?php

namespace Tests\Feature;

use App\Http\Resources\IngredientResource;
use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\IngredientSourceReference;
use App\Models\NutritionSource;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Request;
use PHPUnit\Framework\Attributes\Test;
use Tests\TestCase;

class IngredientSourceReferenceTest extends TestCase
{
    use RefreshDatabase;

    #[Test]
    public function an_ingredient_can_keep_traceable_source_ids_and_one_primary_reference(): void
    {
        $category = IngredientCategory::query()->create(['name' => 'Seasoning']);
        $ingredient = Ingredient::query()->create([
            'category_id' => $category->id,
            'name' => 'Salt',
            'name_th' => 'เกลือ',
            'base_unit' => 'g',
            'nutrition_source' => 'USDA',
            'is_active' => true,
        ]);
        $usda = NutritionSource::query()->where('code', 'USDA_FDC')->firstOrFail();
        $thaiFcd = NutritionSource::query()->where('code', 'THAIFCD')->firstOrFail();

        $usdaReference = IngredientSourceReference::query()->create([
            'ingredient_id' => $ingredient->id,
            'nutrition_source_id' => $usda->id,
            'source_record_id' => '746775',
            'reference_name' => 'Salt, table, iodized',
            'dataset_name' => 'Foundation Foods',
            'dataset_version' => '2026-04',
            'source_url' => 'https://fdc.nal.usda.gov/',
            'is_primary' => true,
            'verified_at' => now(),
        ]);
        $thaiReference = IngredientSourceReference::query()->create([
            'ingredient_id' => $ingredient->id,
            'nutrition_source_id' => $thaiFcd->id,
            'source_record_id' => 'example-food-id',
            'reference_name' => 'Example comparison',
            'is_primary' => false,
        ]);

        $thaiReference->markAsPrimary();

        $this->assertSame('746775', $usdaReference->source_record_id);
        $this->assertSame(2, $ingredient->sourceReferences()->count());
        $this->assertSame($thaiReference->id, $ingredient->primarySourceReference()->firstOrFail()->id);
        $this->assertFalse($usdaReference->fresh()->is_primary);
        $this->assertTrue($thaiReference->fresh()->is_primary);

        $payload = (new IngredientResource(
            $ingredient->fresh()->load(['category', 'aliases', 'primarySourceReference.source'])
        ))->toArray(Request::create('/api/ingredients/'.$ingredient->id));

        $this->assertSame('THAIFCD', $payload['source_reference']['source_code']);
        $this->assertSame('example-food-id', $payload['source_reference']['source_record_id']);
    }

    #[Test]
    public function deleting_an_ingredient_cascades_its_source_references(): void
    {
        $category = IngredientCategory::query()->create(['name' => 'Seasoning']);
        $ingredient = Ingredient::query()->create([
            'category_id' => $category->id,
            'name' => 'Sugar',
            'name_th' => 'น้ำตาล',
            'base_unit' => 'g',
            'is_active' => true,
        ]);
        $source = NutritionSource::query()->where('code', 'USDA_FDC')->firstOrFail();
        $reference = IngredientSourceReference::query()->create([
            'ingredient_id' => $ingredient->id,
            'nutrition_source_id' => $source->id,
            'source_record_id' => '746784',
            'reference_name' => 'Sugars, granulated',
        ]);

        $ingredient->delete();

        $this->assertDatabaseMissing('ingredient_source_references', ['id' => $reference->id]);
    }
}
