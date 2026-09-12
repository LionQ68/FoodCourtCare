<?php

namespace Database\Seeders;

use App\Models\Ingredient;
use App\Models\IngredientNutrition;
use App\Models\NutritionReference;
use Illuminate\Database\Seeder;

class IngredientNutritionSeeder extends Seeder
{
    public function run(): void
    {
        // 1. Seed Nutrition References (USDA/Thai DB values per 100g)
        $references = [
            [
                'name' => 'อกไก่',
                'category' => 'เนื้อสัตว์',
                'calories' => 165.00, 'protein' => 31.00, 'carbs' => 0.00, 'fat' => 3.60, 'sugar' => 0.00, 'sodium' => 74.00,
                'aliases' => ['chicken breast', 'chicken', 'ไก่'],
            ],
            [
                'name' => 'สะโพกไก่',
                'category' => 'เนื้อสัตว์',
                'calories' => 209.00, 'protein' => 26.00, 'carbs' => 0.00, 'fat' => 10.90, 'sugar' => 0.00, 'sodium' => 82.00,
                'aliases' => ['chicken thigh'],
            ],
            [
                'name' => 'เนื้อหมูบด',
                'category' => 'เนื้อสัตว์',
                'calories' => 242.00, 'protein' => 27.00, 'carbs' => 0.00, 'fat' => 14.00, 'sugar' => 0.00, 'sodium' => 65.00,
                'aliases' => ['minced pork', 'ground pork', 'หมูสับ'],
            ],
            [
                'name' => 'หมูสามชั้น',
                'category' => 'เนื้อสัตว์',
                'calories' => 518.00, 'protein' => 9.00, 'carbs' => 0.00, 'fat' => 53.00, 'sugar' => 0.00, 'sodium' => 32.00,
                'aliases' => ['pork belly', 'หมูกรอบ'],
            ],
            [
                'name' => 'ข้าวสวยหอมมะลิ',
                'category' => 'แป้งและธัญพืช',
                'calories' => 130.00, 'protein' => 2.70, 'carbs' => 28.20, 'fat' => 0.30, 'sugar' => 0.10, 'sodium' => 1.00,
                'aliases' => ['jasmine rice', 'rice', 'ข้าว'],
            ],
            [
                'name' => 'ไข่ไก่ เบอร์ 2',
                'category' => 'ไข่และนม',
                'calories' => 155.00, 'protein' => 13.00, 'carbs' => 1.10, 'fat' => 11.00, 'sugar' => 1.10, 'sodium' => 124.00,
                'aliases' => ['egg', 'ไข่'],
            ],
            [
                'name' => 'น้ำมันพืช',
                'category' => 'ไขมันและน้ำมัน',
                'calories' => 884.00, 'protein' => 0.00, 'carbs' => 0.00, 'fat' => 100.00, 'sugar' => 0.00, 'sodium' => 0.00,
                'aliases' => ['vegetable oil', 'oil', 'น้ำมัน'],
            ],
            [
                'name' => 'ซอสหอยนางรม',
                'category' => 'เครื่องปรุงรส',
                'calories' => 120.00, 'protein' => 1.40, 'carbs' => 27.00, 'fat' => 0.00, 'sugar' => 18.00, 'sodium' => 2700.00,
                'aliases' => ['oyster sauce', 'ซอสหอย'],
            ],
            [
                'name' => 'น้ำปลา',
                'category' => 'เครื่องปรุงรส',
                'calories' => 35.00, 'protein' => 5.00, 'carbs' => 3.60, 'fat' => 0.00, 'sugar' => 3.60, 'sodium' => 7800.00,
                'aliases' => ['fish sauce'],
            ],
            [
                'name' => 'ซีอิ๊วขาว',
                'category' => 'เครื่องปรุงรส',
                'calories' => 60.00, 'protein' => 6.00, 'carbs' => 6.00, 'fat' => 0.00, 'sugar' => 4.00, 'sodium' => 5600.00,
                'aliases' => ['light soy sauce', 'ซีอิ๊ว'],
            ],
            [
                'name' => 'น้ำตาลทราย',
                'category' => 'เครื่องปรุงรส',
                'calories' => 387.00, 'protein' => 0.00, 'carbs' => 100.00, 'fat' => 0.00, 'sugar' => 100.00, 'sodium' => 0.00,
                'aliases' => ['sugar', 'น้ำตาล'],
            ],
            [
                'name' => 'ใบกะเพรา',
                'category' => 'ผักและสมุนไพร',
                'calories' => 22.00, 'protein' => 3.00, 'carbs' => 2.70, 'fat' => 0.60, 'sugar' => 0.00, 'sodium' => 4.00,
                'aliases' => ['basil', 'กะเพรา'],
            ],
            [
                'name' => 'กระเทียมไทย',
                'category' => 'ผักและสมุนไพร',
                'calories' => 149.00, 'protein' => 6.40, 'carbs' => 33.00, 'fat' => 0.50, 'sugar' => 1.00, 'sodium' => 17.00,
                'aliases' => ['garlic', 'กระเทียม'],
            ],
            [
                'name' => 'พริกขี้หนูสวน',
                'category' => 'ผักและสมุนไพร',
                'calories' => 40.00, 'protein' => 1.90, 'carbs' => 8.80, 'fat' => 0.40, 'sugar' => 5.30, 'sodium' => 9.00,
                'aliases' => ['chili', 'พริก'],
            ],
            [
                'name' => 'น้ำสะอาดบรรจุขวด',
                'category' => 'เครื่องดื่ม',
                'calories' => 0.00, 'protein' => 0.00, 'carbs' => 0.00, 'fat' => 0.00, 'sugar' => 0.00, 'sodium' => 0.00,
                'aliases' => ['water', 'น้ำเปล่า', 'น้ำ'],
            ],
        ];

        foreach ($references as $ref) {
            NutritionReference::query()->updateOrCreate(['name' => $ref['name']], $ref);
        }

        // 2. Map and seed ingredient_nutritions for existing standard ingredients
        $ingredients = Ingredient::query()->get();

        foreach ($ingredients as $ing) {
            // Find reference data
            $ref = NutritionReference::query()->where('name', $ing->name)->first();
            if (! $ref) {
                // Try fuzzy lookup on aliases
                $ref = NutritionReference::query()->where('aliases', 'like', '%"'.strtolower($ing->name).'"%')->first();
            }

            if ($ref) {
                IngredientNutrition::query()->updateOrCreate(
                    ['ingredient_id' => $ing->id],
                    [
                        'calories' => $ref->calories,
                        'protein' => $ref->protein,
                        'carbs' => $ref->carbs,
                        'fat' => $ref->fat,
                        'sugar' => $ref->sugar,
                        'sodium' => $ref->sodium,
                        'serving_size_g' => 100.00,
                    ]
                );
            } else {
                // Fallback default nutrition (e.g. general vegetable or seasoning)
                IngredientNutrition::query()->updateOrCreate(
                    ['ingredient_id' => $ing->id],
                    [
                        'calories' => 20.00,
                        'protein' => 1.00,
                        'carbs' => 4.00,
                        'fat' => 0.10,
                        'sugar' => 0.50,
                        'sodium' => 10.00,
                        'serving_size_g' => 100.00,
                    ]
                );
            }
        }
    }
}
