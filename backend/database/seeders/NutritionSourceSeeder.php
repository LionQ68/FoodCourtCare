<?php

namespace Database\Seeders;

use App\Models\NutritionSource;
use Illuminate\Database\Seeder;

class NutritionSourceSeeder extends Seeder
{
    public function run(): void
    {
        $sources = [
            ['code' => 'MANUAL', 'name' => 'Manual'],
            [
                'code' => 'THAIFCD',
                'name' => 'ThaiFCD',
                'publisher' => 'Institute of Nutrition, Mahidol University',
                'website' => 'https://inmu.mahidol.ac.th/thaifcd/',
            ],
            [
                'code' => 'USDA_FDC',
                'name' => 'USDA',
                'publisher' => 'USDA Agricultural Research Service',
                'website' => 'https://fdc.nal.usda.gov/',
            ],
            [
                'code' => 'THAI_FDA',
                'name' => 'ThaiFDA',
                'publisher' => 'Thai Food and Drug Administration',
                'website' => 'https://food.fda.moph.go.th/',
            ],
            [
                'code' => 'AJINOMOTO_LABEL',
                'name' => 'Ajinomoto Product Label',
                'publisher' => 'Ajinomoto Co. (Thailand) Ltd.',
                'website' => 'https://www.ajinomoto.co.th/',
            ],
            [
                'code' => 'MEXT_2023',
                'name' => 'MEXT Japan Food Composition Database',
                'publisher' => 'Ministry of Education, Culture, Sports, Science and Technology, Japan',
                'website' => 'https://fooddb.mext.go.jp/',
            ],
            [
                'code' => 'WATER_RULE',
                'name' => 'Edible Ice Water Rule',
                'publisher' => 'FoodCourtCare',
                'website' => 'https://food.fda.moph.go.th/food-law/f2-ice',
            ],
            [
                'code' => 'FCC_STD_RECIPE',
                'name' => 'FoodCourtCare Standard Recipe',
                'publisher' => 'FoodCourtCare',
                'website' => null,
            ],
            ['code' => 'AI_ESTIMATE', 'name' => 'AI Estimate'],
        ];

        foreach ($sources as $source) {
            NutritionSource::query()->updateOrCreate(
                ['name' => $source['name']],
                [...$source, 'is_active' => true]
            );
        }
    }
}
