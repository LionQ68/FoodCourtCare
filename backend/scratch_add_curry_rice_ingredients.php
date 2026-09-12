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

echo "=== Adding Ingredients for Category 'ข้าวราดแกง' (Curry on Rice) ===\n\n";

$catIds = IngredientCategory::pluck('id', 'name')->toArray();

$curryIngredients = [
    [
        'name' => 'Coconut Milk',
        'name_th' => 'กะทิ',
        'category_name' => 'Dairy',
        'base_unit' => 'ml',
        'display_unit' => 'cup',
        'weight_per_unit' => 240.0,
        'calories_100g' => 230.0,
        'protein_100g' => 2.3,
        'carbs_100g' => 5.5,
        'fat_100g' => 24.0,
        'sugar_100g' => 3.3,
        'sodium_100g' => 15.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 15.00,
        'supplier' => 'ชาวเกาะ',
        'barcode' => '8850123456849',
        'notes' => 'กะทิสด 100% / หัวกะทิสำเร็จรูป',
        'is_active' => true,
        'aliases' => ['กะทิ', 'น้ำกะทิ', 'หัวกะทิ', 'หางกะทิ', 'Coconut Milk', 'Coconut Cream'],
    ],
    [
        'name' => 'Panang Curry Paste',
        'name_th' => 'พริกแกงพะแนง',
        'category_name' => 'Seasoning',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 135.0,
        'protein_100g' => 3.8,
        'carbs_100g' => 16.0,
        'fat_100g' => 6.0,
        'sugar_100g' => 3.0,
        'sodium_100g' => 2900.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.80,
        'supplier' => 'น้ำพริกแกงแม่พลอย',
        'barcode' => '8850123456850',
        'notes' => 'พริกแกงพะแนงสำเร็จรูป',
        'is_active' => true,
        'aliases' => ['พริกแกงพะแนง', 'เครื่องแกงพะแนง', 'Panang Curry Paste'],
    ],
    [
        'name' => 'Green Curry Paste',
        'name_th' => 'พริกแกงเขียวหวาน',
        'category_name' => 'Seasoning',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 110.0,
        'protein_100g' => 3.2,
        'carbs_100g' => 14.0,
        'fat_100g' => 4.5,
        'sugar_100g' => 2.5,
        'sodium_100g' => 2700.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.80,
        'supplier' => 'น้ำพริกแกงแม่พลอย',
        'barcode' => '8850123456851',
        'notes' => 'พริกแกงเขียวหวานสำเร็จรูป',
        'is_active' => true,
        'aliases' => ['พริกแกงเขียวหวาน', 'เครื่องแกงเขียวหวาน', 'Green Curry Paste'],
    ],
    [
        'name' => 'Hung Lay Curry Paste',
        'name_th' => 'พริกแกงฮังเล',
        'category_name' => 'Seasoning',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 145.0,
        'protein_100g' => 4.0,
        'carbs_100g' => 18.0,
        'fat_100g' => 6.5,
        'sugar_100g' => 4.0,
        'sodium_100g' => 2600.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 2.00,
        'supplier' => 'น้ำพริกแกงแม่วนิดา',
        'barcode' => '8850123456852',
        'notes' => 'พริกแกงฮังเลสูตรเหนือเข้มข้น',
        'is_active' => true,
        'aliases' => ['พริกแกงฮังเล', 'เครื่องแกงฮังเล', 'Hung Lay Paste'],
    ],
    [
        'name' => 'Palm Sugar',
        'name_th' => 'น้ำตาลปี๊บ',
        'category_name' => 'Seasoning',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 20.0,
        'calories_100g' => 383.0,
        'protein_100g' => 0.1,
        'carbs_100g' => 98.0,
        'fat_100g' => 0.0,
        'sugar_100g' => 90.0,
        'sodium_100g' => 40.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.00,
        'supplier' => 'มิตรผล',
        'barcode' => '8850123456853',
        'notes' => 'น้ำตาลปี๊บ / น้ำตาลมะพร้าวแท้',
        'is_active' => true,
        'aliases' => ['น้ำตาลปี๊บ', 'น้ำตาลมะพร้าว', 'น้ำตาลโตนด', 'Palm Sugar', 'Coconut Sugar'],
    ],
    [
        'name' => 'Tamarind Paste',
        'name_th' => 'น้ำมะขามเปียก',
        'category_name' => 'Seasoning',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 239.0,
        'protein_100g' => 2.8,
        'carbs_100g' => 62.5,
        'fat_100g' => 0.6,
        'sugar_100g' => 38.0,
        'sodium_100g' => 28.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 0.80,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456854',
        'notes' => 'น้ำมะขามเปียกเข้มข้นคั้นสด',
        'is_active' => true,
        'aliases' => ['น้ำมะขามเปียก', 'มะขามเปียก', 'Tamarind Paste', 'Tamarind Concentrate'],
    ],
    [
        'name' => 'Thai Eggplant',
        'name_th' => 'มะเขือเปราะ',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 30.0,
        'calories_100g' => 24.0,
        'protein_100g' => 1.0,
        'carbs_100g' => 5.7,
        'fat_100g' => 0.2,
        'sugar_100g' => 2.3,
        'sodium_100g' => 2.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.00,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456855',
        'notes' => 'มะเขือเปราะสดผ่าสี่',
        'is_active' => true,
        'aliases' => ['มะเขือเปราะ', 'มะเขือพวง', 'มะเขือ', 'Thai Eggplant', 'Pea Eggplant'],
    ],
    [
        'name' => 'Pickled Garlic',
        'name_th' => 'กระเทียมดอง',
        'category_name' => 'Seasoning',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 10.0,
        'calories_100g' => 110.0,
        'protein_100g' => 3.0,
        'carbs_100g' => 24.0,
        'fat_100g' => 0.2,
        'sugar_100g' => 18.0,
        'sodium_100g' => 1200.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.50,
        'supplier' => 'ตรานกพิราบ',
        'barcode' => '8850123456856',
        'notes' => 'กระเทียมดองพร้อมน้ำปรุง',
        'is_active' => true,
        'aliases' => ['กระเทียมดอง', 'น้ำกระเทียมดอง', 'Pickled Garlic'],
    ],
    [
        'name' => 'Ginger',
        'name_th' => 'ขิง',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 20.0,
        'calories_100g' => 80.0,
        'protein_100g' => 1.8,
        'carbs_100g' => 17.8,
        'fat_100g' => 0.8,
        'sugar_100g' => 1.7,
        'sodium_100g' => 13.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 1.00,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456857',
        'notes' => 'ขิงแก่สดซอยเส้น',
        'is_active' => true,
        'aliases' => ['ขิง', 'ขิงสด', 'ขิงซอย', 'Ginger', 'Fresh Ginger'],
    ],
    [
        'name' => 'Sweet Pepper',
        'name_th' => 'พริกชี้ฟ้า',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 80.0,
        'calories_100g' => 26.0,
        'protein_100g' => 1.0,
        'carbs_100g' => 6.0,
        'fat_100g' => 0.3,
        'sugar_100g' => 4.2,
        'sodium_100g' => 4.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 3.00,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456858',
        'notes' => 'พริกชี้ฟ้าแดงหั่นเฉียง / พริกหยวก',
        'is_active' => true,
        'aliases' => ['พริกหยวก', 'พริกชี้ฟ้า', 'พริกหวาน', 'Sweet Pepper', 'Bell Pepper'],
    ],
    [
        'name' => 'Pork Ribs',
        'name_th' => 'ซี่โครงหมู',
        'category_name' => 'Meat',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 100.0,
        'calories_100g' => 277.0,
        'protein_100g' => 18.6,
        'carbs_100g' => 0.0,
        'fat_100g' => 22.4,
        'sugar_100g' => 0.0,
        'sodium_100g' => 86.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 20.00,
        'supplier' => 'Betagro',
        'barcode' => '8850123456859',
        'notes' => 'ซี่โครงหมูอ่อนหั่นท่อน',
        'is_active' => true,
        'aliases' => ['ซี่โครงหมู', 'กระดูกหมู', 'กระดูกอ่อนหมู', 'Pork Ribs', 'Pork Spare Ribs'],
    ],
    [
        'name' => 'Massaman Curry Paste',
        'name_th' => 'พริกแกงมัสมั่น',
        'category_name' => 'Seasoning',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 150.0,
        'protein_100g' => 3.5,
        'carbs_100g' => 16.0,
        'fat_100g' => 8.0,
        'sugar_100g' => 4.0,
        'sodium_100g' => 2500.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 2.00,
        'supplier' => 'น้ำพริกแกงแม่พลอย',
        'barcode' => '8850123456860',
        'notes' => 'พริกแกงมัสมั่นเข้มข้น',
        'is_active' => true,
        'aliases' => ['พริกแกงมัสมั่น', 'เครื่องแกงมัสมั่น', 'Massaman Curry Paste'],
    ],
    [
        'name' => 'Potato',
        'name_th' => 'มันฝรั่ง',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 150.0,
        'calories_100g' => 77.0,
        'protein_100g' => 2.0,
        'carbs_100g' => 17.5,
        'fat_100g' => 0.1,
        'sugar_100g' => 0.8,
        'sodium_100g' => 6.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 4.00,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456861',
        'notes' => 'มันฝรั่งสดปอกเปลือกหั่นก้อน',
        'is_active' => true,
        'aliases' => ['มันฝรั่ง', 'Potato'],
    ],
    [
        'name' => 'Peanuts',
        'name_th' => 'ถั่วลิสง',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 567.0,
        'protein_100g' => 25.8,
        'carbs_100g' => 16.1,
        'fat_100g' => 49.2,
        'sugar_100g' => 4.7,
        'sodium_100g' => 18.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 1.50,
        'supplier' => 'ไร่ทิพย์',
        'barcode' => '8850123456862',
        'notes' => 'ถั่วลิสงคั่วสุกแกะเปลือก',
        'is_active' => true,
        'aliases' => ['ถั่วลิสง', 'ถั่วลิสงคั่ว', 'Peanuts', 'Roasted Peanuts'],
    ],
    [
        'name' => 'Sour Curry Paste',
        'name_th' => 'พริกแกงส้ม',
        'category_name' => 'Seasoning',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 95.0,
        'protein_100g' => 3.0,
        'carbs_100g' => 18.0,
        'fat_100g' => 1.2,
        'sugar_100g' => 3.0,
        'sodium_100g' => 3100.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.80,
        'supplier' => 'น้ำพริกแกงแม่พลอย',
        'barcode' => '8850123456863',
        'notes' => 'พริกแกงส้มสำเร็จรูป',
        'is_active' => true,
        'aliases' => ['พริกแกงส้ม', 'เครื่องแกงส้ม', 'Sour Curry Paste'],
    ],
];

foreach ($curryIngredients as $item) {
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

echo "\n--- Updating Recipes for ข้าวราดแกง Foods ---\n";
$ings = Ingredient::pluck('id', 'name')->toArray();

// 1. พะแนงหมู (Food ID 15)
$f15 = Food::where('name', 'like', '%พะแนงหมู%')->first();
if ($f15) {
    $r = $f15->activeRecipe;
    if (! $r) {
        $r = Recipe::create([
            'food_id' => $f15->id,
            'name' => "สูตรต้นตำรับ {$f15->name}",
            'description' => 'สูตรพะแนงหมูเข้มข้นกลมกล่อม',
            'version' => 1,
            'is_active' => true,
        ]);
    } else {
        $r->ingredients()->delete();
    }
    $r->ingredients()->createMany([
        ['ingredient_id' => $ings['Sliced Pork'], 'quantity' => 90.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 1],
        ['ingredient_id' => $ings['Coconut Milk'], 'quantity' => 80.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 2],
        ['ingredient_id' => $ings['Panang Curry Paste'], 'quantity' => 20.0, 'unit' => 'g', 'loss_percent' => 0.0, 'sort_order' => 3],
        ['ingredient_id' => $ings['Palm Sugar'], 'quantity' => 10.0, 'unit' => 'g', 'loss_percent' => 0.0, 'sort_order' => 4],
        ['ingredient_id' => $ings['Fish Sauce'], 'quantity' => 10.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 5],
        ['ingredient_id' => $ings['Kaffir Lime Leaf'], 'quantity' => 2.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 6],
        ['ingredient_id' => $ings['Sweet Pepper'], 'quantity' => 15.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 7],
        ['ingredient_id' => $ings['Cooking Oil'], 'quantity' => 10.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 8],
    ]);
    echo "✓ Updated Recipe for Food {$f15->id}: {$f15->name}\n";
}

// 2. แกงฮังเล (Food ID 16)
$f16 = Food::where('name', 'like', '%แกงฮังเล%')->first();
if ($f16) {
    $r = $f16->activeRecipe;
    if (! $r) {
        $r = Recipe::create([
            'food_id' => $f16->id,
            'name' => "สูตรต้นตำรับ {$f16->name}",
            'description' => 'สูตรแกงฮังเลหมูสามชั้นและซี่โครงหมูสไตล์ล้านนา',
            'version' => 1,
            'is_active' => true,
        ]);
    } else {
        $r->ingredients()->delete();
    }
    $r->ingredients()->createMany([
        ['ingredient_id' => $ings['Pork Belly'], 'quantity' => 60.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 1],
        ['ingredient_id' => $ings['Pork Ribs'], 'quantity' => 60.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 2],
        ['ingredient_id' => $ings['Hung Lay Curry Paste'], 'quantity' => 25.0, 'unit' => 'g', 'loss_percent' => 0.0, 'sort_order' => 3],
        ['ingredient_id' => $ings['Tamarind Paste'], 'quantity' => 15.0, 'unit' => 'g', 'loss_percent' => 0.0, 'sort_order' => 4],
        ['ingredient_id' => $ings['Palm Sugar'], 'quantity' => 15.0, 'unit' => 'g', 'loss_percent' => 0.0, 'sort_order' => 5],
        ['ingredient_id' => $ings['Pickled Garlic'], 'quantity' => 15.0, 'unit' => 'g', 'loss_percent' => 5.0, 'sort_order' => 6],
        ['ingredient_id' => $ings['Ginger'], 'quantity' => 10.0, 'unit' => 'g', 'loss_percent' => 10.0, 'sort_order' => 7],
        ['ingredient_id' => $ings['Peanuts'], 'quantity' => 15.0, 'unit' => 'g', 'loss_percent' => 0.0, 'sort_order' => 8],
        ['ingredient_id' => $ings['Soy Sauce'], 'quantity' => 10.0, 'unit' => 'ml', 'loss_percent' => 0.0, 'sort_order' => 9],
    ]);
    echo "✓ Updated Recipe for Food {$f16->id}: {$f16->name}\n";
}

echo "\n=== COMPLETED SEEDING INGREDIENTS FOR CURRY ON RICE ===\n";
