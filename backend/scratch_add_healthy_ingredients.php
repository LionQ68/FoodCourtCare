<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Food;
use App\Models\Ingredient;
use App\Models\IngredientAlias;
use App\Models\IngredientCategory;
use App\Models\Recipe;
use Illuminate\Contracts\Console\Kernel;

echo "=== Adding Ingredients for Category 'อาหารเพื่อสุขภาพ' (Healthy Food) ===\n\n";

$catIds = IngredientCategory::pluck('id', 'name')->toArray();

$healthyIngredients = [
    [
        'name' => 'Salmon Fillet',
        'name_th' => 'ปลาแซลมอน',
        'category_name' => 'Meat',
        'base_unit' => 'g',
        'display_unit' => 'fillet',
        'weight_per_unit' => 150.0,
        'calories_100g' => 208.0,
        'protein_100g' => 20.4,
        'carbs_100g' => 0.0,
        'fat_100g' => 13.4,
        'sugar_100g' => 0.0,
        'sodium_100g' => 59.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 45.00,
        'supplier' => 'Makro',
        'barcode' => '8850123456909',
        'notes' => 'เนื้อปลาแซลมอนสดนอร์เวย์ตัดชิ้น',
        'is_active' => true,
        'aliases' => ['ปลาแซลมอน', 'แซลมอน', 'แซลมอนสด', 'Salmon', 'Salmon Fillet'],
    ],
    [
        'name' => 'Canned Tuna in Water',
        'name_th' => 'ทูน่าในน้ำแร่',
        'category_name' => 'Meat',
        'base_unit' => 'g',
        'display_unit' => 'can',
        'weight_per_unit' => 140.0,
        'calories_100g' => 116.0,
        'protein_100g' => 25.5,
        'carbs_100g' => 0.0,
        'fat_100g' => 1.0,
        'sugar_100g' => 0.0,
        'sodium_100g' => 338.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 35.00,
        'supplier' => 'ซีเล็คทูน่า',
        'barcode' => '8850123456910',
        'notes' => 'เนื้อทูน่าชนิดแซนวิชในน้ำแร่',
        'is_active' => true,
        'aliases' => ['ทูน่า', 'ทูน่าในน้ำแร่', 'ทูน่ากระป๋อง', 'Canned Tuna', 'Tuna in Water'],
    ],
    [
        'name' => 'Brown Rice',
        'name_th' => 'ข้าวกล้อง',
        'category_name' => 'Rice',
        'base_unit' => 'g',
        'display_unit' => 'cup',
        'weight_per_unit' => 150.0,
        'calories_100g' => 111.0,
        'protein_100g' => 2.6,
        'carbs_100g' => 23.0,
        'fat_100g' => 0.9,
        'sugar_100g' => 0.4,
        'sodium_100g' => 5.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 6.00,
        'supplier' => 'ตราฉัตร',
        'barcode' => '8850123456911',
        'notes' => 'ข้าวกล้องหอมมะลิหุงสุกนุ่ม',
        'is_active' => true,
        'aliases' => ['ข้าวกล้อง', 'ข้าวไรซ์เบอร์รี่', 'Brown Rice', 'Riceberry'],
    ],
    [
        'name' => 'Quinoa',
        'name_th' => 'คีนัว',
        'category_name' => 'Rice',
        'base_unit' => 'g',
        'display_unit' => 'cup',
        'weight_per_unit' => 100.0,
        'calories_100g' => 120.0,
        'protein_100g' => 4.4,
        'carbs_100g' => 21.3,
        'fat_100g' => 1.9,
        'sugar_100g' => 0.9,
        'sodium_100g' => 7.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 12.00,
        'supplier' => 'Heritage',
        'barcode' => '8850123456912',
        'notes' => 'เมล็ดคีนัวสามสีหุงสุกพร้อมทาน',
        'is_active' => true,
        'aliases' => ['คีนัว', 'คีนัวหุงสุก', 'Quinoa', 'Cooked Quinoa'],
    ],
    [
        'name' => 'Avocado',
        'name_th' => 'อะโวคาโด',
        'category_name' => 'Fruit',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 100.0,
        'calories_100g' => 160.0,
        'protein_100g' => 2.0,
        'carbs_100g' => 8.5,
        'fat_100g' => 14.7,
        'sugar_100g' => 0.7,
        'sodium_100g' => 7.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 25.00,
        'supplier' => 'โครงการหลวง',
        'barcode' => '8850123456913',
        'notes' => 'เนื้ออะโวคาโดพันธุ์ฮัสส์สุกหั่นเต๋า',
        'is_active' => true,
        'aliases' => ['อะโวคาโด', 'อโวคาโดสด', 'Avocado', 'Fresh Avocado'],
    ],
    [
        'name' => 'Salad Greens',
        'name_th' => 'ผักสลัด',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 100.0,
        'calories_100g' => 15.0,
        'protein_100g' => 1.4,
        'carbs_100g' => 2.9,
        'fat_100g' => 0.2,
        'sugar_100g' => 0.8,
        'sodium_100g' => 28.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 15.00,
        'supplier' => 'ฟาร์มไฮโดรโปนิกส์',
        'barcode' => '8850123456914',
        'notes' => 'ผักสลัดกรีนโอ๊ค เรดโอ๊ค คอสออร์แกนิก',
        'is_active' => true,
        'aliases' => ['ผักสลัด', 'กรีนโอ๊ค', 'เรดโอ๊ค', 'Salad Greens', 'Green Oak Lettuce'],
    ],
    [
        'name' => 'Cherry Tomatoes',
        'name_th' => 'มะเขือเทศราชินี',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'cup',
        'weight_per_unit' => 50.0,
        'calories_100g' => 18.0,
        'protein_100g' => 0.9,
        'carbs_100g' => 3.9,
        'fat_100g' => 0.2,
        'sugar_100g' => 2.6,
        'sodium_100g' => 5.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 8.00,
        'supplier' => 'โครงการหลวง',
        'barcode' => '8850123456915',
        'notes' => 'มะเขือเทศราชินีแดงสดหวานกรอบ',
        'is_active' => true,
        'aliases' => ['มะเขือเทศราชินี', 'มะเขือเทศเชอร์รี่', 'Cherry Tomatoes'],
    ],
    [
        'name' => 'Japanese Cucumber',
        'name_th' => 'แตงกวาญี่ปุ่น',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 80.0,
        'calories_100g' => 15.0,
        'protein_100g' => 0.7,
        'carbs_100g' => 3.6,
        'fat_100g' => 0.1,
        'sugar_100g' => 1.7,
        'sodium_100g' => 2.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 6.00,
        'supplier' => 'โครงการหลวง',
        'barcode' => '8850123456916',
        'notes' => 'แตงกวาญี่ปุ่นสดหั่นแว่นกรอบ',
        'is_active' => true,
        'aliases' => ['แตงกวาญี่ปุ่น', 'Japanese Cucumber'],
    ],
    [
        'name' => 'Edamame',
        'name_th' => 'ถั่วแระญี่ปุ่น',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'cup',
        'weight_per_unit' => 50.0,
        'calories_100g' => 122.0,
        'protein_100g' => 11.0,
        'carbs_100g' => 9.9,
        'fat_100g' => 5.2,
        'sugar_100g' => 2.2,
        'sodium_100g' => 6.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 10.00,
        'supplier' => 'Fuji',
        'barcode' => '8850123456917',
        'notes' => 'เมล็ดถั่วแระญี่ปุ่นลวกสุกพร้อมแกะเปลือก',
        'is_active' => true,
        'aliases' => ['ถั่วแระญี่ปุ่น', 'ถั่วแระ', 'Edamame'],
    ],
    [
        'name' => 'Olive Oil',
        'name_th' => 'น้ำมันมะกอก',
        'category_name' => 'Sauce',
        'base_unit' => 'ml',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 884.0,
        'protein_100g' => 0.0,
        'carbs_100g' => 0.0,
        'fat_100g' => 100.0,
        'sugar_100g' => 0.0,
        'sodium_100g' => 0.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 2.50,
        'supplier' => 'Borges',
        'barcode' => '8850123456918',
        'notes' => 'น้ำมันมะกอกเอ็กซ์ตร้าเวอร์จิ้นสกัดเย็น',
        'is_active' => true,
        'aliases' => ['น้ำมันมะกอก', 'Extra Virgin Olive Oil', 'Olive Oil'],
    ],
    [
        'name' => 'Balsamic Salad Dressing',
        'name_th' => 'น้ำสลัดบัลซามิก',
        'category_name' => 'Sauce',
        'base_unit' => 'ml',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 150.0,
        'protein_100g' => 0.2,
        'carbs_100g' => 18.0,
        'fat_100g' => 8.0,
        'sugar_100g' => 15.0,
        'sodium_100g' => 450.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 2.00,
        'supplier' => 'คิวพี',
        'barcode' => '8850123456919',
        'notes' => 'น้ำสลัดใสบัลซามิกลดแคลอรี',
        'is_active' => true,
        'aliases' => ['น้ำสลัดบัลซามิก', 'น้ำสลัดน้ำใส', 'Balsamic Vinaigrette', 'Balsamic Dressing'],
    ],
    [
        'name' => 'Japanese Sesame Dressing',
        'name_th' => 'น้ำสลัดงาญี่ปุ่น',
        'category_name' => 'Sauce',
        'base_unit' => 'ml',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 380.0,
        'protein_100g' => 3.0,
        'carbs_100g' => 15.0,
        'fat_100g' => 35.0,
        'sugar_100g' => 12.0,
        'sodium_100g' => 780.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 2.20,
        'supplier' => 'คิวพี',
        'barcode' => '8850123456920',
        'notes' => 'น้ำสลัดงาคั่วญี่ปุ่นกลิ่นหอมกลมกล่อม',
        'is_active' => true,
        'aliases' => ['น้ำสลัดงาญี่ปุ่น', 'น้ำสลัดงาขาว', 'Sesame Dressing', 'Japanese Sesame Dressing'],
    ],
    [
        'name' => 'Black Pepper Sauce',
        'name_th' => 'ซอสพริกไทยดำ',
        'category_name' => 'Sauce',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 85.0,
        'protein_100g' => 1.5,
        'carbs_100g' => 16.0,
        'fat_100g' => 1.2,
        'sugar_100g' => 10.0,
        'sodium_100g' => 1250.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.50,
        'supplier' => 'ตราปลากระพง',
        'barcode' => '8850123456921',
        'notes' => 'ซอสสเต๊กพริกไทยดำหอมเข้มข้น',
        'is_active' => true,
        'aliases' => ['ซอสพริกไทยดำ', 'ซอสสเต๊กพริกไทยดำ', 'Black Pepper Sauce'],
    ],
    [
        'name' => 'Steamed Pumpkin',
        'name_th' => 'ฟักทองนึ่ง',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'cup',
        'weight_per_unit' => 80.0,
        'calories_100g' => 26.0,
        'protein_100g' => 1.0,
        'carbs_100g' => 6.5,
        'fat_100g' => 0.1,
        'sugar_100g' => 2.8,
        'sodium_100g' => 1.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 4.00,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456922',
        'notes' => 'ฟักทองญี่ปุ่นนึ่งสุกเนื้อหวานมัน',
        'is_active' => true,
        'aliases' => ['ฟักทอง', 'ฟักทองนึ่ง', 'ฟักทองญี่ปุ่น', 'Steamed Pumpkin', 'Pumpkin'],
    ],
    [
        'name' => 'Almond Flakes',
        'name_th' => 'อัลมอนด์สไลซ์',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 10.0,
        'calories_100g' => 579.0,
        'protein_100g' => 21.2,
        'carbs_100g' => 21.7,
        'fat_100g' => 49.9,
        'sugar_100g' => 4.4,
        'sodium_100g' => 1.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 3.00,
        'supplier' => 'Heritage',
        'barcode' => '8850123456923',
        'notes' => 'อัลมอนด์สไลซ์อบกรอบไร้น้ำมัน',
        'is_active' => true,
        'aliases' => ['อัลมอนด์', 'อัลมอนด์สไลซ์', 'อัลมอนด์อบ', 'Almond Flakes', 'Sliced Almonds'],
    ],
];

foreach ($healthyIngredients as $item) {
    $catId = $catIds[$item['category_name']] ?? 1;
    $ing = Ingredient::firstOrCreate(
        ['name' => $item['name']],
        [
            'vendor_id' => null,
            'category_id' => $catId,
            'name_th' => $item['name_th'],
            'image' => null,
            'base_unit' => $item['base_unit'],
            'display_unit' => $item['display_unit'],
            'weight_per_unit' => $item['weight_per_unit'],
            'calories_100g' => $item['calories_100g'],
            'protein_100g' => $item['protein_100g'],
            'carbs_100g' => $item['carbs_100g'],
            'fat_100g' => $item['fat_100g'],
            'sugar_100g' => $item['sugar_100g'],
            'sodium_100g' => $item['sodium_100g'],
            'nutrition_source' => $item['nutrition_source'],
            'cost_per_unit' => $item['cost_per_unit'],
            'supplier' => $item['supplier'],
            'barcode' => $item['barcode'],
            'notes' => $item['notes'],
            'is_active' => $item['is_active'],
        ]
    );

    foreach ($item['aliases'] as $alias) {
        IngredientAlias::firstOrCreate([
            'ingredient_id' => $ing->id,
            'alias' => $alias,
        ]);
    }
    echo "✓ Added/Verified Ingredient ID {$ing->id}: {$ing->name} ({$item['name_th']})\n";
}

$totalGlobal = Ingredient::whereNull('vendor_id')->count();
echo "\nTotal Global Ingredients in Master Library: {$totalGlobal}\n";

echo "\n--- Updating Recipes for อาหารเพื่อสุขภาพ Foods ---\n";
$ings = Ingredient::pluck('id', 'name')->toArray();

$updateRecipe = function ($foodId, $recipeName, $recipeDesc, $ingredientsList) use ($ings) {
    $food = Food::find($foodId);
    if (! $food) {
        return;
    }

    $r = $food->activeRecipe;
    if (! $r) {
        $r = Recipe::create([
            'food_id' => $food->id,
            'name' => $recipeName,
            'description' => $recipeDesc,
            'version' => 1,
            'is_active' => true,
        ]);
    } else {
        $r->ingredients()->delete();
    }

    $toCreate = [];
    $order = 1;
    foreach ($ingredientsList as $item) {
        $ingId = $ings[$item['name']] ?? null;
        if ($ingId) {
            $toCreate[] = [
                'ingredient_id' => $ingId,
                'quantity' => $item['qty'],
                'unit' => $item['unit'],
                'loss_percent' => $item['loss'] ?? 0.0,
                'sort_order' => $order++,
            ];
        }
    }
    $r->ingredients()->createMany($toCreate);
    echo "✓ Updated Recipe for Food {$food->id}: {$food->name}\n";
};

// 1. สลัดอกไก่ย่าง (Food 40)
$updateRecipe(40, 'สูตรต้นตำรับ สลัดอกไก่ย่าง', 'สลัดผักสดไฮโดรโปนิกส์พร้อมอกไก่ย่างนุ่มราดน้ำสลัดงาญี่ปุ่น', [
    ['name' => 'Chicken Breast', 'qty' => 150.0, 'unit' => 'g'],
    ['name' => 'Salad Greens', 'qty' => 100.0, 'unit' => 'g'],
    ['name' => 'Cherry Tomatoes', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Japanese Cucumber', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Japanese Sesame Dressing', 'qty' => 30.0, 'unit' => 'ml'],
]);

// 2. สลัดทูน่าพริกไทยดำ (Food 41)
$updateRecipe(41, 'สูตรต้นตำรับ สลัดทูน่าพริกไทยดำ', 'สลัดทูน่าในน้ำแร่เสริมโปรตีนราดซอสพริกไทยดำและบัลซามิก', [
    ['name' => 'Canned Tuna in Water', 'qty' => 100.0, 'unit' => 'g'],
    ['name' => 'Salad Greens', 'qty' => 100.0, 'unit' => 'g'],
    ['name' => 'Cherry Tomatoes', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Black Pepper Sauce', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Balsamic Salad Dressing', 'qty' => 20.0, 'unit' => 'ml'],
]);

// 3. สเต๊กอกไก่พริกไทยดำ (Food 42)
$updateRecipe(42, 'สูตรต้นตำรับ สเต๊กอกไก่พริกไทยดำ', 'สเต๊กอกไก่ย่างพริกไทยดำเสิร์ฟพร้อมผักบรอกโคลี แครอท ฟักทองนึ่ง', [
    ['name' => 'Chicken Breast', 'qty' => 180.0, 'unit' => 'g'],
    ['name' => 'Black Pepper Sauce', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Olive Oil', 'qty' => 10.0, 'unit' => 'ml'],
    ['name' => 'Broccoli', 'qty' => 40.0, 'unit' => 'g'],
    ['name' => 'Carrot', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Steamed Pumpkin', 'qty' => 40.0, 'unit' => 'g'],
]);

// 4. สเต๊กแซลมอนย่าง (Food 43)
$updateRecipe(43, 'สูตรต้นตำรับ สเต๊กแซลมอนย่าง', 'แซลมอนนอร์เวย์ย่างสุกกำลังดีเสิร์ฟพร้อมผักเคียงออร์แกนิก', [
    ['name' => 'Salmon Fillet', 'qty' => 160.0, 'unit' => 'g'],
    ['name' => 'Olive Oil', 'qty' => 10.0, 'unit' => 'ml'],
    ['name' => 'Lime Juice', 'qty' => 10.0, 'unit' => 'ml'],
    ['name' => 'Black Pepper', 'qty' => 2.0, 'unit' => 'g'],
    ['name' => 'Broccoli', 'qty' => 40.0, 'unit' => 'g'],
    ['name' => 'Cherry Tomatoes', 'qty' => 30.0, 'unit' => 'g'],
]);

// 5. ข้าวกล้องอกไก่นึ่งผักต้ม (Food 44)
$updateRecipe(44, 'สูตรต้นตำรับ ข้าวกล้องอกไก่นึ่งผักต้ม', 'เมนูคลีนเพื่อสุขภาพ ข้าวกล้องหอมมะลิเสิร์ฟพร้อมอกไก่นึ่งและผักต้มสามสี', [
    ['name' => 'Brown Rice', 'qty' => 150.0, 'unit' => 'g'],
    ['name' => 'Chicken Breast', 'qty' => 140.0, 'unit' => 'g'],
    ['name' => 'Broccoli', 'qty' => 40.0, 'unit' => 'g'],
    ['name' => 'Carrot', 'qty' => 40.0, 'unit' => 'g'],
    ['name' => 'Steamed Pumpkin', 'qty' => 40.0, 'unit' => 'g'],
]);

// 6. โปเกโบวล์แซลมอนสด (Food 45)
$updateRecipe(45, 'สูตรต้นตำรับ โปเกโบวล์แซลมอนสด', 'คีนัวผสมแซลมอนหั่นเต๋า อะโวคาโด ถั่วแระญี่ปุ่น โรยอัลมอนด์สไลซ์', [
    ['name' => 'Salmon Fillet', 'qty' => 120.0, 'unit' => 'g'],
    ['name' => 'Quinoa', 'qty' => 100.0, 'unit' => 'g'],
    ['name' => 'Avocado', 'qty' => 50.0, 'unit' => 'g'],
    ['name' => 'Edamame', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Japanese Cucumber', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Japanese Sesame Dressing', 'qty' => 20.0, 'unit' => 'ml'],
    ['name' => 'Almond Flakes', 'qty' => 10.0, 'unit' => 'g'],
]);

echo "\n=== COMPLETED SEEDING INGREDIENTS FOR HEALTHY FOOD ===\n";
