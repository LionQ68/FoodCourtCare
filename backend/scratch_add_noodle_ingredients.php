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

echo "=== Adding Ingredients for Category 'ก๋วยเตี๋ยวและเส้น' (Noodles & Noodle Dishes) ===\n\n";

$catIds = IngredientCategory::pluck('id', 'name')->toArray();

$noodleIngredients = [
    [
        'name' => 'Egg Noodles',
        'name_th' => 'บะหมี่เหลือง',
        'category_name' => 'Rice',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 100.0,
        'calories_100g' => 280.0,
        'protein_100g' => 9.5,
        'carbs_100g' => 54.0,
        'fat_100g' => 2.8,
        'sugar_100g' => 1.0,
        'sodium_100g' => 450.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 8.00,
        'supplier' => 'โรงงานบะหมี่ทำเอง',
        'barcode' => '8850123456864',
        'notes' => 'เส้นบะหมี่ไข่สดเหนียวนุ่ม',
        'is_active' => true,
        'aliases' => ['บะหมี่', 'บะหมี่เหลือง', 'บะหมี่ไข่', 'Egg Noodles'],
    ],
    [
        'name' => 'Rice Vermicelli',
        'name_th' => 'เส้นหมี่',
        'category_name' => 'Rice',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 100.0,
        'calories_100g' => 360.0,
        'protein_100g' => 7.0,
        'carbs_100g' => 80.0,
        'fat_100g' => 0.6,
        'sugar_100g' => 0.0,
        'sodium_100g' => 30.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 7.00,
        'supplier' => 'ไวไว',
        'barcode' => '8850123456865',
        'notes' => 'เส้นหมี่ขาวอบแห้ง',
        'is_active' => true,
        'aliases' => ['เส้นหมี่', 'เส้นหมี่ขาว', 'Rice Vermicelli', 'Rice Noodle Threads'],
    ],
    [
        'name' => 'Thin Rice Noodles',
        'name_th' => 'เส้นเล็ก',
        'category_name' => 'Rice',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 120.0,
        'calories_100g' => 240.0,
        'protein_100g' => 3.8,
        'carbs_100g' => 52.0,
        'fat_100g' => 1.0,
        'sugar_100g' => 0.0,
        'sodium_100g' => 20.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 8.00,
        'supplier' => 'โรงงานเส้นก๋วยเตี๋ยว',
        'barcode' => '8850123456866',
        'notes' => 'เส้นเล็กสดเหนียวนุ่ม',
        'is_active' => true,
        'aliases' => ['เส้นเล็ก', 'ก๋วยเตี๋ยวเส้นเล็ก', 'Thin Rice Noodles'],
    ],
    [
        'name' => 'Fermented Rice Noodles',
        'name_th' => 'ขนมจีน',
        'category_name' => 'Rice',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 150.0,
        'calories_100g' => 110.0,
        'protein_100g' => 1.8,
        'carbs_100g' => 25.0,
        'fat_100g' => 0.2,
        'sugar_100g' => 0.0,
        'sodium_100g' => 12.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 6.00,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456867',
        'notes' => 'เส้นขนมจีนหมักสด',
        'is_active' => true,
        'aliases' => ['ขนมจีน', 'เส้นขนมจีน', 'Khanom Chin', 'Fermented Rice Noodle'],
    ],
    [
        'name' => 'Khao Soi Noodles',
        'name_th' => 'เส้นข้าวซอย',
        'category_name' => 'Rice',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 120.0,
        'calories_100g' => 290.0,
        'protein_100g' => 10.0,
        'carbs_100g' => 55.0,
        'fat_100g' => 3.2,
        'sugar_100g' => 1.2,
        'sodium_100g' => 420.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 10.00,
        'supplier' => 'ตลาดสดเชียงใหม่',
        'barcode' => '8850123456868',
        'notes' => 'เส้นข้าวซอยสด / บะหมี่แบนเส้นทอด',
        'is_active' => true,
        'aliases' => ['เส้นข้าวซอย', 'ข้าวซอย', 'Khao Soi Noodles', 'Crispy Noodle Topping'],
    ],
    [
        'name' => 'Red Roast Pork',
        'name_th' => 'หมูแดง',
        'category_name' => 'Meat',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 100.0,
        'calories_100g' => 220.0,
        'protein_100g' => 24.0,
        'carbs_100g' => 8.0,
        'fat_100g' => 10.0,
        'sugar_100g' => 6.0,
        'sodium_100g' => 680.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 25.00,
        'supplier' => 'Betagro',
        'barcode' => '8850123456869',
        'notes' => 'หมูแดงย่างสูตรฮ่องกงหั่นแว่น',
        'is_active' => true,
        'aliases' => ['หมูแดง', 'หมูอบฮ่องกง', 'Red Roast Pork', 'Char Siu'],
    ],
    [
        'name' => 'Pork Wonton',
        'name_th' => 'เกี๊ยวหมู',
        'category_name' => 'Meat',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 20.0,
        'calories_100g' => 195.0,
        'protein_100g' => 11.0,
        'carbs_100g' => 22.0,
        'fat_100g' => 7.0,
        'sugar_100g' => 1.0,
        'sodium_100g' => 480.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 3.00,
        'supplier' => 'ทำเอง',
        'barcode' => '8850123456870',
        'notes' => 'เกี๊ยวห่อหมูสับปรุงรสสด',
        'is_active' => true,
        'aliases' => ['เกี๊ยว', 'เกี๊ยวหมู', 'เกี๊ยวสด', 'Pork Wonton', 'Wonton'],
    ],
    [
        'name' => 'Pork Balls',
        'name_th' => 'ลูกชิ้นหมู',
        'category_name' => 'Meat',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 15.0,
        'calories_100g' => 165.0,
        'protein_100g' => 14.0,
        'carbs_100g' => 8.0,
        'fat_100g' => 8.5,
        'sugar_100g' => 1.0,
        'sodium_100g' => 720.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 2.00,
        'supplier' => 'ลูกชิ้นนำชัย',
        'barcode' => '8850123456871',
        'notes' => 'ลูกชิ้นหมูเนื้อแน่นเด้ง',
        'is_active' => true,
        'aliases' => ['ลูกชิ้น', 'ลูกชิ้นหมู', 'ลูกชิ้นเนื้อ', 'Pork Ball', 'Meatball'],
    ],
    [
        'name' => 'Blood Jelly',
        'name_th' => 'เลือดหมู',
        'category_name' => 'Meat',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 50.0,
        'calories_100g' => 45.0,
        'protein_100g' => 9.0,
        'carbs_100g' => 0.5,
        'fat_100g' => 0.8,
        'sugar_100g' => 0.0,
        'sodium_100g' => 280.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 3.00,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456872',
        'notes' => 'เลือดหมูต้มสุกหั่นก้อน',
        'is_active' => true,
        'aliases' => ['เลือดหมู', 'เลือดไก่', 'เลือดก้อน', 'Blood Curd', 'Pork Blood Jelly'],
    ],
    [
        'name' => 'Nam Ngiao Paste',
        'name_th' => 'พริกแกงน้ำเงี้ยว',
        'category_name' => 'Seasoning',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 125.0,
        'protein_100g' => 3.5,
        'carbs_100g' => 15.0,
        'fat_100g' => 5.5,
        'sugar_100g' => 3.0,
        'sodium_100g' => 2400.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 2.00,
        'supplier' => 'ตลาดสดเชียงใหม่',
        'barcode' => '8850123456873',
        'notes' => 'พริกแกงน้ำเงี้ยวสูตรเหนือ',
        'is_active' => true,
        'aliases' => ['พริกแกงน้ำเงี้ยว', 'เครื่องแกงน้ำเงี้ยว', 'Nam Ngiao Paste'],
    ],
    [
        'name' => 'Red Cotton Tree Flower',
        'name_th' => 'ดอกงิ้ว',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 5.0,
        'calories_100g' => 60.0,
        'protein_100g' => 2.0,
        'carbs_100g' => 12.0,
        'fat_100g' => 0.5,
        'sugar_100g' => 1.0,
        'sodium_100g' => 10.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.00,
        'supplier' => 'ตลาดสดเชียงใหม่',
        'barcode' => '8850123456874',
        'notes' => 'ดอกงิ้วแห้งต้มเปื่อยใส่ขนมจีนน้ำเงี้ยว',
        'is_active' => true,
        'aliases' => ['ดอกงิ้ว', 'ดอกงิ้วแห้ง', 'Red Cotton Tree Flower'],
    ],
    [
        'name' => 'Bean Sprouts',
        'name_th' => 'ถั่วงอก',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'cup',
        'weight_per_unit' => 50.0,
        'calories_100g' => 30.0,
        'protein_100g' => 3.0,
        'carbs_100g' => 5.9,
        'fat_100g' => 0.2,
        'sugar_100g' => 4.1,
        'sodium_100g' => 6.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 1.00,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456875',
        'notes' => 'ถั่วงอกสดลวก / สด',
        'is_active' => true,
        'aliases' => ['ถั่วงอก', 'ถั่วงอกสด', 'Bean Sprouts', 'Mung Bean Sprouts'],
    ],
    [
        'name' => 'Chinese Chives',
        'name_th' => 'ใบกุยช่าย',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 15.0,
        'calories_100g' => 30.0,
        'protein_100g' => 3.2,
        'carbs_100g' => 4.3,
        'fat_100g' => 0.7,
        'sugar_100g' => 1.8,
        'sodium_100g' => 5.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 0.50,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456876',
        'notes' => 'ใบกุยช่ายสดหั่นท่อนใส่ผัดไทย',
        'is_active' => true,
        'aliases' => ['กุยช่าย', 'ใบกุยช่าย', 'ผักกุยช่าย', 'Garlic Chives', 'Chinese Chives'],
    ],
    [
        'name' => 'Pickled Mustard Greens',
        'name_th' => 'ผักกาดดอง',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'cup',
        'weight_per_unit' => 30.0,
        'calories_100g' => 20.0,
        'protein_100g' => 1.0,
        'carbs_100g' => 3.5,
        'fat_100g' => 0.2,
        'sugar_100g' => 1.0,
        'sodium_100g' => 1400.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.50,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456877',
        'notes' => 'ผักกาดดองเปรี้ยวซอยเคียงข้าวซอย',
        'is_active' => true,
        'aliases' => ['ผักกาดดอง', 'ผักกาดดองเปรี้ยว', 'Pickled Mustard Greens'],
    ],
    [
        'name' => 'Shallots',
        'name_th' => 'หอมแดง',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 10.0,
        'calories_100g' => 72.0,
        'protein_100g' => 2.5,
        'carbs_100g' => 16.8,
        'fat_100g' => 0.1,
        'sugar_100g' => 7.9,
        'sodium_100g' => 12.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 0.50,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456878',
        'notes' => 'หอมแดงปอกเปลือกซอย',
        'is_active' => true,
        'aliases' => ['หอมแดง', 'หอมแดงซอย', 'หอมเล็ก', 'Shallots'],
    ],
];

foreach ($noodleIngredients as $item) {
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

echo "\n--- Updating Recipes for ก๋วยเตี๋ยวและเส้น Foods ---\n";
$ings = Ingredient::pluck('id', 'name')->toArray();

// Helper to update/create recipe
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

// 1. ก๋วยเตี๋ยวหมูน้ำตก (Food 17)
$updateRecipe(17, 'สูตรต้นตำรับ ก๋วยเตี๋ยวหมูน้ำตก', 'ก๋วยเตี๋ยวหมูน้ำตกเข้มข้นรสเด็ด', [
    ['name' => 'Thin Rice Noodles', 'qty' => 120.0, 'unit' => 'g'],
    ['name' => 'Sliced Pork', 'qty' => 60.0, 'unit' => 'g'],
    ['name' => 'Pork Balls', 'qty' => 45.0, 'unit' => 'g'],
    ['name' => 'Morning Glory', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Bean Sprouts', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Blood Jelly', 'qty' => 25.0, 'unit' => 'g'],
    ['name' => 'Garlic', 'qty' => 5.0, 'unit' => 'g'],
    ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
]);

// 2. ก๋วยเตี๋ยวต้มยำทะเล (Food 18)
$updateRecipe(18, 'สูตรต้นตำรับ ก๋วยเตี๋ยวต้มยำทะเล', 'ก๋วยเตี๋ยวต้มยำทะเลรสแซ่บจัดจ้าน', [
    ['name' => 'Thin Rice Noodles', 'qty' => 120.0, 'unit' => 'g'],
    ['name' => 'Shrimp', 'qty' => 45.0, 'unit' => 'g'],
    ['name' => 'Squid', 'qty' => 40.0, 'unit' => 'g'],
    ['name' => 'Tom Yum Paste', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Lime Juice', 'qty' => 15.0, 'unit' => 'ml'],
    ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
    ['name' => 'Chili', 'qty' => 5.0, 'unit' => 'g'],
    ['name' => 'Bean Sprouts', 'qty' => 30.0, 'unit' => 'g'],
]);

// 3. บะหมี่เกี๊ยวหมูแดง (Food 19)
$updateRecipe(19, 'สูตรต้นตำรับ บะหมี่เกี๊ยวหมูแดง', 'บะหมี่ไข่เส้นสดพร้อมเกี๊ยวหมูและหมูแดงย่าง', [
    ['name' => 'Egg Noodles', 'qty' => 100.0, 'unit' => 'g'],
    ['name' => 'Pork Wonton', 'qty' => 60.0, 'unit' => 'g'],
    ['name' => 'Red Roast Pork', 'qty' => 40.0, 'unit' => 'g'],
    ['name' => 'Chinese Kale', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Garlic', 'qty' => 5.0, 'unit' => 'g'],
    ['name' => 'Soy Sauce', 'qty' => 10.0, 'unit' => 'ml'],
]);

// 4. ผัดไทยห่อไข่ (Food 20)
$updateRecipe(20, 'สูตรต้นตำรับ ผัดไทยห่อไข่', 'ผัดไทยกุ้งสดห่อด้วยไข่เจียวบางกรอบ', [
    ['name' => 'Thin Rice Noodles', 'qty' => 100.0, 'unit' => 'g'],
    ['name' => 'Egg', 'qty' => 1.0, 'unit' => 'egg'],
    ['name' => 'Shrimp', 'qty' => 45.0, 'unit' => 'g'],
    ['name' => 'Chinese Chives', 'qty' => 20.0, 'unit' => 'g'],
    ['name' => 'Bean Sprouts', 'qty' => 40.0, 'unit' => 'g'],
    ['name' => 'Tamarind Paste', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Palm Sugar', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
    ['name' => 'Cooking Oil', 'qty' => 15.0, 'unit' => 'ml'],
]);

// 5. ข้าวซอยไก่ (Food 21)
$updateRecipe(21, 'สูตรต้นตำรับ ข้าวซอยไก่', 'ข้าวซอยไก่น่องโตน้ำซุปกะทิเข้มข้นสไตล์ล้านนา', [
    ['name' => 'Khao Soi Noodles', 'qty' => 120.0, 'unit' => 'g'],
    ['name' => 'Chicken Thigh', 'qty' => 100.0, 'unit' => 'g'],
    ['name' => 'Coconut Milk', 'qty' => 100.0, 'unit' => 'ml'],
    ['name' => 'Red Curry Paste', 'qty' => 20.0, 'unit' => 'g'],
    ['name' => 'Palm Sugar', 'qty' => 10.0, 'unit' => 'g'],
    ['name' => 'Pickled Mustard Greens', 'qty' => 20.0, 'unit' => 'g'],
    ['name' => 'Shallots', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Lime Juice', 'qty' => 15.0, 'unit' => 'ml'],
]);

// 6. ข้าวซอยเนื้อ (Food 22)
$updateRecipe(22, 'สูตรต้นตำรับ ข้าวซอยเนื้อ', 'ข้าวซอยเนื้อนุ่มเปื่อยน้ำซุปแกงกะทิเข้มข้น', [
    ['name' => 'Khao Soi Noodles', 'qty' => 120.0, 'unit' => 'g'],
    ['name' => 'Beef', 'qty' => 100.0, 'unit' => 'g'],
    ['name' => 'Coconut Milk', 'qty' => 100.0, 'unit' => 'ml'],
    ['name' => 'Red Curry Paste', 'qty' => 20.0, 'unit' => 'g'],
    ['name' => 'Palm Sugar', 'qty' => 10.0, 'unit' => 'g'],
    ['name' => 'Pickled Mustard Greens', 'qty' => 20.0, 'unit' => 'g'],
    ['name' => 'Shallots', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Lime Juice', 'qty' => 15.0, 'unit' => 'ml'],
]);

// 7. ขนมจีนน้ำเงี้ยว (Food 23)
$updateRecipe(23, 'สูตรต้นตำรับ ขนมจีนน้ำเงี้ยว', 'ขนมจีนราดน้ำเงี้ยวหมูสับกระดูกหมูและดอกงิ้ว', [
    ['name' => 'Fermented Rice Noodles', 'qty' => 150.0, 'unit' => 'g'],
    ['name' => 'Minced Pork', 'qty' => 50.0, 'unit' => 'g'],
    ['name' => 'Pork Ribs', 'qty' => 50.0, 'unit' => 'g'],
    ['name' => 'Nam Ngiao Paste', 'qty' => 25.0, 'unit' => 'g'],
    ['name' => 'Red Cotton Tree Flower', 'qty' => 10.0, 'unit' => 'g'],
    ['name' => 'Blood Jelly', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Pickled Mustard Greens', 'qty' => 20.0, 'unit' => 'g'],
    ['name' => 'Bean Sprouts', 'qty' => 30.0, 'unit' => 'g'],
]);

echo "\n=== COMPLETED SEEDING INGREDIENTS FOR NOODLES & NOODLE DISHES ===\n";
