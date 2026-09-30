<?php

namespace Tests\Feature;

use App\Models\Allergen;
use App\Models\Disease;
use Database\Seeders\ReferenceDataSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class HealthReferenceCatalogTest extends TestCase
{
    use RefreshDatabase;

    public function test_reference_catalog_contains_expanded_diseases_and_allergens_without_duplicates(): void
    {
        $this->seed(ReferenceDataSeeder::class);
        $this->seed(ReferenceDataSeeder::class);

        $this->assertSame(19, Disease::query()->count());
        $this->assertSame(18, Allergen::query()->count());

        $this->assertDatabaseHas('diseases', [
            'slug' => 'celiac-disease',
            'name' => 'โรคเซลิแอค (Celiac Disease)',
        ]);
        $this->assertDatabaseHas('diseases', [
            'slug' => 'gerd',
            'name' => 'โรคกรดไหลย้อน (GERD)',
        ]);
        $this->assertDatabaseHas('allergens', [
            'slug' => 'tree-nut',
            'name' => 'ถั่วเปลือกแข็ง (Tree Nuts)',
        ]);
        $this->assertDatabaseHas('allergens', [
            'slug' => 'gluten-cereal',
            'name' => 'ธัญพืชที่มีกลูเตน (Gluten Cereals)',
        ]);
    }
}
