<?php

namespace Tests\Feature;

use App\Models\Ingredient;
use App\Models\IngredientCategory;
use App\Models\NutrientDefinition;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Storage;
use PHPUnit\Framework\Attributes\Test;
use Tests\TestCase;

class FinalizeSpecialIngredientNutritionTest extends TestCase
{
    use RefreshDatabase;

    #[Test]
    public function it_applies_the_three_reviewed_sources_and_preserves_commercial_fields(): void
    {
        Storage::fake('local');
        $category = IngredientCategory::query()->create(['name' => 'Test']);
        foreach (config('thaifcd.nutrients') as $index => $nutrient) {
            NutrientDefinition::query()->updateOrCreate(['code' => $nutrient['code']], [
                'name' => $nutrient['name'],
                'name_th' => $nutrient['name_th'],
                'unit' => $nutrient['unit'],
                'sort_order' => $index + 1,
                'is_active' => true,
            ]);
        }
        foreach ([
            ['MSG', 'ผงชูรส', 'อายิโนะโมะโต๊ะ'],
            ['Century Egg', 'ไข่เยี่ยวม้า', 'ตลาดสด'],
            ['Crushed Ice', 'น้ำแข็งบด', 'โรงน้ำแข็ง'],
        ] as [$name, $nameTh, $supplier]) {
            Ingredient::query()->create([
                'category_id' => $category->id,
                'name' => $name,
                'name_th' => $nameTh,
                'base_unit' => 'g',
                'display_unit' => 'g',
                'weight_per_unit' => 1,
                'cost_per_unit' => 7.5,
                'supplier' => $supplier,
                'notes' => 'preserve me',
                'is_active' => true,
            ]);
        }

        $exitCode = Artisan::call('ingredients:nutrition-finalize-special', [
            '--apply' => true,
            '--yes' => true,
        ]);

        $this->assertSame(0, $exitCode, Artisan::output());
        $centuryEgg = Ingredient::query()->where('name', 'Egg, domesticated duck, century egg (Pidan)')->firstOrFail();
        $this->assertSame('MEXT', $centuryEgg->nutrition_source);
        $this->assertSame(780.0, $centuryEgg->sodium_100g);
        $this->assertSame('ตลาดสด', $centuryEgg->supplier);
        $this->assertSame('preserve me', $centuryEgg->notes);
        $this->assertSame(26, $centuryEgg->nutrientValues()->count());
        $this->assertSame('MEXT_2023', $centuryEgg->primarySourceReference()->firstOrFail()->source->code);

        $msg = Ingredient::query()->where('name', 'MSG')->firstOrFail();
        $this->assertSame(12280.0, $msg->sodium_100g);
        $this->assertSame(1, $msg->nutrientValues()->where('status', 'available')->count());

        $ice = Ingredient::query()->where('name', 'Crushed edible ice (potable water)')->firstOrFail();
        $this->assertSame(5, $ice->nutrientValues()->where('status', 'available')->count());
        $this->assertSame(21, $ice->nutrientValues()->where('status', 'not_analysed')->count());
        $this->assertSame('โรงน้ำแข็ง', $ice->supplier);

        $secondExitCode = Artisan::call('ingredients:nutrition-finalize-special', [
            '--apply' => true,
            '--yes' => true,
        ]);
        $this->assertSame(0, $secondExitCode, Artisan::output());
        $this->assertSame(3, Ingredient::query()->count());
    }
}
