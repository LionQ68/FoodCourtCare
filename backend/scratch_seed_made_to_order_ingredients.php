<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Food;
use App\Models\Ingredient;
use App\Models\IngredientAlias;
use App\Models\IngredientCategory;
use Illuminate\Contracts\Console\Kernel;

echo "=== Seeding Ingredients for Category 'อาหารตามสั่ง' (Made to Order) ===\n\n";

$catIds = IngredientCategory::pluck('id', 'name')->toArray();

$newIngredients = [
    [
        'name' => 'Crispy Pork',
        'category_name' => 'Meat',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 100.0,
        'calories_100g' => 420.0,
        'protein_100g' => 14.0,
        'carbs_100g' => 1.5,
        'fat_100g' => 39.0,
        'sugar_100g' => 0.0,
        'sodium_100g' => 450.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 35.00,
        'supplier' => 'Betagro',
        'barcode' => '8850123456820',
        'notes' => 'หมูกรอบทอดหนังกรอบ',
        'is_active' => true,
        'aliases' => ['หมูกรอบ', 'หมูกรอบทอด', 'Crispy Pork'],
    ],
    [
        'name' => 'Sliced Pork',
        'category_name' => 'Meat',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 100.0,
        'calories_100g' => 143.0,
        'protein_100g' => 26.0,
        'carbs_100g' => 0.0,
        'fat_100g' => 3.5,
        'sugar_100g' => 0.0,
        'sodium_100g' => 55.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 18.00,
        'supplier' => 'CP FreshMart',
        'barcode' => '8850123456821',
        'notes' => 'เนื้อหมูสันนอกหั่นชิ้น',
        'is_active' => true,
        'aliases' => ['หมูชิ้น', 'เนื้อหมู', 'หมูสันนอก', 'Sliced Pork', 'Pork Slice'],
    ],
    [
        'name' => 'Chili',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 5.0,
        'calories_100g' => 40.0,
        'protein_100g' => 1.9,
        'carbs_100g' => 8.8,
        'fat_100g' => 0.4,
        'sugar_100g' => 5.3,
        'sodium_100g' => 9.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 0.50,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456822',
        'notes' => 'พริกขี้หนูสด / พริกจินดาแดง',
        'is_active' => true,
        'aliases' => ['พริก', 'พริกขี้หนู', 'พริกขี้หนูสด', 'พริกจินดา', 'Red Chili', 'Chili'],
    ],
    [
        'name' => 'Red Curry Paste',
        'category_name' => 'Seasoning',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 120.0,
        'protein_100g' => 3.5,
        'carbs_100g' => 15.0,
        'fat_100g' => 5.0,
        'sugar_100g' => 2.0,
        'sodium_100g' => 2800.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.50,
        'supplier' => 'น้ำพริกแกงแม่พลอย',
        'barcode' => '8850123456823',
        'notes' => 'พริกแกงเผ็ดสำเร็จรูป',
        'is_active' => true,
        'aliases' => ['พริกแกง', 'พริกแกงเผ็ด', 'พริกแกงแดง', 'Red Curry Paste'],
    ],
    [
        'name' => 'Tom Yum Paste',
        'category_name' => 'Sauce',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 380.0,
        'protein_100g' => 3.0,
        'carbs_100g' => 45.0,
        'fat_100g' => 20.0,
        'sugar_100g' => 35.0,
        'sodium_100g' => 1900.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 2.00,
        'supplier' => 'ฉั่วฮะเส็ง',
        'barcode' => '8850123456824',
        'notes' => 'น้ำพริกเผา / เครื่องต้มยำสำเร็จรูป',
        'is_active' => true,
        'aliases' => ['น้ำพริกเผา', 'พริกเผา', 'ซอตต้มยำ', 'Tom Yum Paste', 'Thai Chili Paste'],
    ],
    [
        'name' => 'Yardlong Bean',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 10.0,
        'calories_100g' => 47.0,
        'protein_100g' => 2.8,
        'carbs_100g' => 8.0,
        'fat_100g' => 0.4,
        'sugar_100g' => 2.0,
        'sodium_100g' => 4.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 0.60,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456825',
        'notes' => 'ถั่วฝักยาวสดหั่นท่อน',
        'is_active' => true,
        'aliases' => ['ถั่วฝักยาว', 'ถั่ว', 'Yardlong Bean', 'Long Bean'],
    ],
    [
        'name' => 'Kaffir Lime Leaf',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 2.0,
        'calories_100g' => 80.0,
        'protein_100g' => 3.0,
        'carbs_100g' => 16.0,
        'fat_100g' => 1.0,
        'sugar_100g' => 0.0,
        'sodium_100g' => 5.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 0.20,
        'supplier' => 'สวนท้องถิ่น',
        'barcode' => '8850123456826',
        'notes' => 'ใบมะกรูดสดฉีกใบ',
        'is_active' => true,
        'aliases' => ['ใบมะกรูด', 'มะกรูด', 'Kaffir Lime Leaf'],
    ],
    [
        'name' => 'Lemongrass',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 15.0,
        'calories_100g' => 99.0,
        'protein_100g' => 1.8,
        'carbs_100g' => 25.0,
        'fat_100g' => 0.5,
        'sugar_100g' => 0.0,
        'sodium_100g' => 6.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 1.00,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456827',
        'notes' => 'ตะไคร้สดหั่นเฉียง',
        'is_active' => true,
        'aliases' => ['ตะไคร้', 'ต้นตะไคร้', 'Lemongrass'],
    ],
    [
        'name' => 'Galangal',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 10.0,
        'calories_100g' => 71.0,
        'protein_100g' => 1.0,
        'carbs_100g' => 15.0,
        'fat_100g' => 1.0,
        'sugar_100g' => 0.0,
        'sodium_100g' => 5.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 0.80,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456828',
        'notes' => 'ข่าแก่หั่นแว่น',
        'is_active' => true,
        'aliases' => ['ข่า', 'ข่าแก่', 'Galangal'],
    ],
    [
        'name' => 'Lime Juice',
        'category_name' => 'Seasoning',
        'base_unit' => 'ml',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 25.0,
        'protein_100g' => 0.4,
        'carbs_100g' => 8.4,
        'fat_100g' => 0.1,
        'sugar_100g' => 1.7,
        'sodium_100g' => 2.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 1.20,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456829',
        'notes' => 'น้ำมะนาวคั้นสด 100%',
        'is_active' => true,
        'aliases' => ['น้ำมะนาว', 'มะนาว', 'Lime Juice', 'Fresh Lime'],
    ],
    [
        'name' => 'Dark Soy Sauce',
        'category_name' => 'Sauce',
        'base_unit' => 'ml',
        'display_unit' => 'teaspoon',
        'weight_per_unit' => 5.0,
        'calories_100g' => 150.0,
        'protein_100g' => 4.0,
        'carbs_100g' => 33.0,
        'fat_100g' => 0.0,
        'sugar_100g' => 30.0,
        'sodium_100g' => 4500.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 0.40,
        'supplier' => 'เด็กสมบูรณ์',
        'barcode' => '8850123456830',
        'notes' => 'ซีอิ๊วดำหวานปรุงแต่งสีและรส',
        'is_active' => true,
        'aliases' => ['ซีอิ๊วดำ', 'ซีอิ๊วดำหวาน', 'ซีอิ๊วดำเค็ม', 'Dark Soy Sauce'],
    ],
    [
        'name' => 'Cucumber',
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
        'cost_per_unit' => 2.00,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456831',
        'notes' => 'แตงกวาสดหั่นแว่นเคียงจาน',
        'is_active' => true,
        'aliases' => ['แตงกวา', 'แตงกวาสด', 'Cucumber'],
    ],
    [
        'name' => 'Spring Onion',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 10.0,
        'calories_100g' => 32.0,
        'protein_100g' => 1.8,
        'carbs_100g' => 7.3,
        'fat_100g' => 0.2,
        'sugar_100g' => 2.3,
        'sodium_100g' => 16.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 0.50,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456832',
        'notes' => 'ต้นหอมสดซอย',
        'is_active' => true,
        'aliases' => ['ต้นหอม', 'ต้นหอมสด', 'Spring Onion'],
    ],
    [
        'name' => 'MSG',
        'category_name' => 'Seasoning',
        'base_unit' => 'g',
        'display_unit' => 'teaspoon',
        'weight_per_unit' => 4.0,
        'calories_100g' => 0.0,
        'protein_100g' => 0.0,
        'carbs_100g' => 0.0,
        'fat_100g' => 0.0,
        'sugar_100g' => 0.0,
        'sodium_100g' => 12000.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 0.20,
        'supplier' => 'อายิโนะโมะโต๊ะ',
        'barcode' => '8850123456833',
        'notes' => 'ผงชูรสปรุงรสอาหาร',
        'is_active' => true,
        'aliases' => ['ผงชูรส', 'ชูรส', 'ผงปรุงรส', 'MSG'],
    ],
];

foreach ($newIngredients as $item) {
    $catId = $catIds[$item['category_name']] ?? 1;
    $ing = Ingredient::firstOrCreate(
        ['name' => $item['name']],
        [
            'vendor_id' => null,
            'category_id' => $catId,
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
    echo "✓ Added/Verified Ingredient ID {$ing->id}: {$ing->name} ({$item['category_name']})\n";
}

echo "\n--- Updating Recipes for Made to Order Foods ---\n";

$ings = Ingredient::pluck('id', 'name')->toArray();

// 1. ข้าวกะเพราหมูสับไข่ดาว
$f1 = Food::where('name', 'like', '%กะเพราหมูสับ%')->first();
if ($f1 && $f1->activeRecipe) {
    $r = $f1->activeRecipe;
    $r->ingredients()->delete();
    $r->ingredients()->createMany([
        ['ingredient_id' => $ings['Rice'], 'quantity' => 150.0, 'unit' => 'g', 'loss_percent' => 2.0, 'sort_order' => 1],
        ['ingredient_id' => $ings['Minced Pork'], 'quantity' => 100.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 2],
        ['ingredient_id' => $ings['Egg'], 'quantity' => 1.0, 'unit' => 'egg', 'loss_percent' => 0.0, 'sort_order' => 3],
        ['ingredient_id' => $ings['Basil'], 'quantity' => 15.0, 'unit' => 'g', 'loss_percent' => 10.0, 'sort_order' => 4],
        ['ingredient_id' => $ings['Chili'], 'quantity' => 5.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 5],
        ['ingredient_id' => $ings['Garlic'], 'quantity' => 5.0, 'unit' => 'g', 'loss_percent' => 10.0, 'sort_order' => 6],
        ['ingredient_id' => $ings['Cooking Oil'], 'quantity' => 15.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 7],
        ['ingredient_id' => $ings['Fish Sauce'], 'quantity' => 10.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 8],
        ['ingredient_id' => $ings['Oyster Sauce'], 'quantity' => 10.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 9],
        ['ingredient_id' => $ings['Sugar'], 'quantity' => 2.0, 'unit' => 'g', 'loss_percent' => 0.0, 'sort_order' => 10],
    ]);
    echo "✓ Updated Recipe for Food {$f1->id}: {$f1->name}\n";
}

// 2. ข้าวหมูกรอบกระเทียมไข่ดาว
$f2 = Food::where('name', 'like', '%หมูกรอบกระเทียม%')->first();
if ($f2 && $f2->activeRecipe) {
    $r = $f2->activeRecipe;
    $r->ingredients()->delete();
    $r->ingredients()->createMany([
        ['ingredient_id' => $ings['Rice'], 'quantity' => 150.0, 'unit' => 'g', 'loss_percent' => 2.0, 'sort_order' => 1],
        ['ingredient_id' => $ings['Crispy Pork'], 'quantity' => 90.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 2],
        ['ingredient_id' => $ings['Egg'], 'quantity' => 1.0, 'unit' => 'egg', 'loss_percent' => 0.0, 'sort_order' => 3],
        ['ingredient_id' => $ings['Garlic'], 'quantity' => 15.0, 'unit' => 'g', 'loss_percent' => 10.0, 'sort_order' => 4],
        ['ingredient_id' => $ings['Pepper'], 'quantity' => 2.0, 'unit' => 'g', 'loss_percent' => 0.0, 'sort_order' => 5],
        ['ingredient_id' => $ings['Soy Sauce'], 'quantity' => 10.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 6],
        ['ingredient_id' => $ings['Oyster Sauce'], 'quantity' => 10.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 7],
        ['ingredient_id' => $ings['Cooking Oil'], 'quantity' => 15.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 8],
        ['ingredient_id' => $ings['Cucumber'], 'quantity' => 30.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 9],
    ]);
    echo "✓ Updated Recipe for Food {$f2->id}: {$f2->name}\n";
}

// 3. ข้าวผัดพริกแกงหมู
$f3 = Food::where('name', 'like', '%ผัดพริกแกงหมู%')->first();
if ($f3 && $f3->activeRecipe) {
    $r = $f3->activeRecipe;
    $r->ingredients()->delete();
    $r->ingredients()->createMany([
        ['ingredient_id' => $ings['Rice'], 'quantity' => 150.0, 'unit' => 'g', 'loss_percent' => 2.0, 'sort_order' => 1],
        ['ingredient_id' => $ings['Sliced Pork'], 'quantity' => 90.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 2],
        ['ingredient_id' => $ings['Red Curry Paste'], 'quantity' => 15.0, 'unit' => 'g', 'loss_percent' => 0.0, 'sort_order' => 3],
        ['ingredient_id' => $ings['Yardlong Bean'], 'quantity' => 20.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 4],
        ['ingredient_id' => $ings['Kaffir Lime Leaf'], 'quantity' => 2.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 5],
        ['ingredient_id' => $ings['Fish Sauce'], 'quantity' => 10.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 6],
        ['ingredient_id' => $ings['Sugar'], 'quantity' => 4.0, 'unit' => 'g', 'loss_percent' => 0.0, 'sort_order' => 7],
        ['ingredient_id' => $ings['Cooking Oil'], 'quantity' => 15.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 8],
    ]);
    echo "✓ Updated Recipe for Food {$f3->id}: {$f3->name}\n";
}

// 4. ข้าวผัดต้มยำกุ้ง
$f4 = Food::where('name', 'like', '%ต้มยำกุ้ง%')->first();
if ($f4 && $f4->activeRecipe) {
    $r = $f4->activeRecipe;
    $r->ingredients()->delete();
    $r->ingredients()->createMany([
        ['ingredient_id' => $ings['Rice'], 'quantity' => 150.0, 'unit' => 'g', 'loss_percent' => 2.0, 'sort_order' => 1],
        ['ingredient_id' => $ings['Shrimp'], 'quantity' => 60.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 2],
        ['ingredient_id' => $ings['Egg'], 'quantity' => 1.0, 'unit' => 'egg', 'loss_percent' => 0.0, 'sort_order' => 3],
        ['ingredient_id' => $ings['Tom Yum Paste'], 'quantity' => 15.0, 'unit' => 'g', 'loss_percent' => 0.0, 'sort_order' => 4],
        ['ingredient_id' => $ings['Lemongrass'], 'quantity' => 10.0, 'unit' => 'g', 'loss_percent' => 10.0, 'sort_order' => 5],
        ['ingredient_id' => $ings['Galangal'], 'quantity' => 5.0, 'unit' => 'g', 'loss_percent' => 10.0, 'sort_order' => 6],
        ['ingredient_id' => $ings['Kaffir Lime Leaf'], 'quantity' => 2.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 7],
        ['ingredient_id' => $ings['Lime Juice'], 'quantity' => 15.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 8],
        ['ingredient_id' => $ings['Fish Sauce'], 'quantity' => 10.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 9],
        ['ingredient_id' => $ings['Cooking Oil'], 'quantity' => 15.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 10],
    ]);
    echo "✓ Updated Recipe for Food {$f4->id}: {$f4->name}\n";
}

echo "\n=== COMPLETED SEEDING INGREDIENTS FOR MADE TO ORDER ===\n";
