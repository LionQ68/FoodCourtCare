<?php

namespace Database\Seeders;

use App\Models\NutritionSource;
use Illuminate\Database\Seeder;

class NutritionSourceSeeder extends Seeder
{
    public function run(): void
    {
        $sources = [
            ['name' => 'Manual'],
            ['name' => 'ThaiFCD'],
            ['name' => 'USDA'],
            ['name' => 'AI Estimate'],
        ];

        foreach ($sources as $source) {
            NutritionSource::query()->firstOrCreate(
                ['name' => $source['name']],
                ['is_active' => true]
            );
        }
    }
}
