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

echo "=== Adding Ingredients for Category 'เครื่องดื่มและของหวาน' (Beverages & Desserts) ===\n\n";

$catIds = IngredientCategory::pluck('id', 'name')->toArray();

$beverageDessertIngredients = [
    [
        'name' => 'Thai Tea Powder',
        'name_th' => 'ผงชาไทย',
        'category_name' => 'Beverage',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 10.0,
        'calories_100g' => 350.0,
        'protein_100g' => 1.0,
        'carbs_100g' => 85.0,
        'fat_100g' => 0.5,
        'sugar_100g' => 80.0,
        'sodium_100g' => 50.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.50,
        'supplier' => 'ตรามือ',
        'barcode' => '8850123456894',
        'notes' => 'ผงชาไทยตรามือหอมเข้มข้น',
        'is_active' => true,
        'aliases' => ['ชาไทย', 'ผงชาไทย', 'ใบชาตรามือ', 'Thai Tea', 'Thai Tea Leaves'],
    ],
    [
        'name' => 'Green Tea Powder',
        'name_th' => 'ผงชาเขียว',
        'category_name' => 'Beverage',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 10.0,
        'calories_100g' => 320.0,
        'protein_100g' => 25.0,
        'carbs_100g' => 40.0,
        'fat_100g' => 4.0,
        'sugar_100g' => 2.0,
        'sodium_100g' => 15.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 2.50,
        'supplier' => 'ตรามือ',
        'barcode' => '8850123456895',
        'notes' => 'ผงชาเขียวนมสูตรพรีเมียม',
        'is_active' => true,
        'aliases' => ['ผงชาเขียว', 'ชาเขียวมัทฉะ', 'ชาเขียวตรามือ', 'Green Tea Powder', 'Matcha'],
    ],
    [
        'name' => 'Traditional Coffee Powder',
        'name_th' => 'ผงกาแฟโบราณ',
        'category_name' => 'Beverage',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 340.0,
        'protein_100g' => 8.0,
        'carbs_100g' => 75.0,
        'fat_100g' => 1.0,
        'sugar_100g' => 65.0,
        'sodium_100g' => 40.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.20,
        'supplier' => 'ตรามังกรบิน',
        'barcode' => '8850123456896',
        'notes' => 'ผงกาแฟคั่วผสมมะพร้าวหอมกาแฟโบราณ',
        'is_active' => true,
        'aliases' => ['กาแฟโบราณ', 'ผงกาแฟโบราณ', 'โอเลี้ยง', 'Thai Traditional Coffee'],
    ],
    [
        'name' => 'Condensed Milk',
        'name_th' => 'นมข้นหวาน',
        'category_name' => 'Dairy',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 20.0,
        'calories_100g' => 321.0,
        'protein_100g' => 7.9,
        'carbs_100g' => 54.4,
        'fat_100g' => 8.7,
        'sugar_100g' => 54.4,
        'sodium_100g' => 127.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 1.00,
        'supplier' => 'มะลิ',
        'barcode' => '8850123456897',
        'notes' => 'นมข้นหวานตรามะลิ',
        'is_active' => true,
        'aliases' => ['นมข้นหวาน', 'นมข้น', 'Condensed Milk', 'Sweetened Condensed Milk'],
    ],
    [
        'name' => 'Evaporated Milk',
        'name_th' => 'นมข้นจืด',
        'category_name' => 'Dairy',
        'base_unit' => 'ml',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 134.0,
        'protein_100g' => 6.8,
        'carbs_100g' => 10.0,
        'fat_100g' => 7.6,
        'sugar_100g' => 10.0,
        'sodium_100g' => 106.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 0.80,
        'supplier' => 'คาร์เนชัน',
        'barcode' => '8850123456898',
        'notes' => 'นมข้นจืดสำหรับราดหน้าชาและเครื่องดื่ม',
        'is_active' => true,
        'aliases' => ['นมข้นจืด', 'นมจืด', 'Evaporated Milk'],
    ],
    [
        'name' => 'Watermelon',
        'name_th' => 'แตงโม',
        'category_name' => 'Fruit',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 150.0,
        'calories_100g' => 30.0,
        'protein_100g' => 0.6,
        'carbs_100g' => 7.6,
        'fat_100g' => 0.2,
        'sugar_100g' => 6.2,
        'sodium_100g' => 1.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 5.00,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456899',
        'notes' => 'เนื้อแตงโมแดงสดหวานฉ่ำ',
        'is_active' => true,
        'aliases' => ['แตงโม', 'แตงโมสด', 'Watermelon', 'Fresh Watermelon'],
    ],
    [
        'name' => 'Fresh Coconut Water',
        'name_th' => 'น้ำมะพร้าวสด',
        'category_name' => 'Fruit',
        'base_unit' => 'ml',
        'display_unit' => 'glass',
        'weight_per_unit' => 250.0,
        'calories_100g' => 19.0,
        'protein_100g' => 0.7,
        'carbs_100g' => 3.7,
        'fat_100g' => 0.2,
        'sugar_100g' => 2.6,
        'sodium_100g' => 105.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 15.00,
        'supplier' => 'สวนมะพร้าวนครปฐม',
        'barcode' => '8850123456900',
        'notes' => 'น้ำมะพร้าวหอมสดธรรมชาติ 100%',
        'is_active' => true,
        'aliases' => ['น้ำมะพร้าว', 'น้ำมะพร้าวสด', 'Coconut Water', 'Fresh Coconut Water'],
    ],
    [
        'name' => 'Grass Jelly',
        'name_th' => 'เฉาก๊วย',
        'category_name' => 'Dessert',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 100.0,
        'calories_100g' => 45.0,
        'protein_100g' => 0.2,
        'carbs_100g' => 11.0,
        'fat_100g' => 0.0,
        'sugar_100g' => 8.0,
        'sodium_100g' => 15.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 6.00,
        'supplier' => 'เฉาก๊วยชากังราว',
        'barcode' => '8850123456901',
        'notes' => 'เนื้อเฉาก๊วยหนุบหนับหั่นเต๋า',
        'is_active' => true,
        'aliases' => ['เฉาก๊วย', 'เฉาก๊วยดํา', 'Grass Jelly', 'Black Jelly'],
    ],
    [
        'name' => 'Sticky Rice',
        'name_th' => 'ข้าวเหนียวมูน',
        'category_name' => 'Rice',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 100.0,
        'calories_100g' => 230.0,
        'protein_100g' => 3.5,
        'carbs_100g' => 48.0,
        'fat_100g' => 3.2,
        'sugar_100g' => 15.0,
        'sodium_100g' => 120.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 10.00,
        'supplier' => 'ทำเอง',
        'barcode' => '8850123456902',
        'notes' => 'ข้าวเหนียวมูนกะทิสดหอมนุ่ม',
        'is_active' => true,
        'aliases' => ['ข้าวเหนียว', 'ข้าวเหนียวมูน', 'Sticky Rice', 'Glutinous Rice'],
    ],
    [
        'name' => 'Ripe Mango',
        'name_th' => 'มะม่วงสุก',
        'category_name' => 'Fruit',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 150.0,
        'calories_100g' => 60.0,
        'protein_100g' => 0.8,
        'carbs_100g' => 15.0,
        'fat_100g' => 0.4,
        'sugar_100g' => 13.7,
        'sodium_100g' => 1.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 15.00,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456903',
        'notes' => 'มะม่วงน้ำดอกไม้สุกหวานหอม',
        'is_active' => true,
        'aliases' => ['มะม่วง', 'มะม่วงสุก', 'มะม่วงน้ำดอกไม้', 'Mango', 'Ripe Mango'],
    ],
    [
        'name' => 'Bua Loy Balls',
        'name_th' => 'เม็ดบัวลอย',
        'category_name' => 'Dessert',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 100.0,
        'calories_100g' => 180.0,
        'protein_100g' => 2.0,
        'carbs_100g' => 42.0,
        'fat_100g' => 0.5,
        'sugar_100g' => 5.0,
        'sodium_100g' => 40.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 8.00,
        'supplier' => 'ทำเอง',
        'barcode' => '8850123456904',
        'notes' => 'เม็ดบัวลอยแป้งนุ่มหลากสีธรรมชาติ',
        'is_active' => true,
        'aliases' => ['บัวลอย', 'เม็ดบัวลอย', 'Bua Loy', 'Taro Rice Dumpling'],
    ],
    [
        'name' => 'Coconut Ice Cream Base',
        'name_th' => 'ไอศกรีมกะทิ',
        'category_name' => 'Dessert',
        'base_unit' => 'g',
        'display_unit' => 'scoop',
        'weight_per_unit' => 80.0,
        'calories_100g' => 210.0,
        'protein_100g' => 2.5,
        'carbs_100g' => 24.0,
        'fat_100g' => 12.0,
        'sugar_100g' => 18.0,
        'sodium_100g' => 65.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 10.00,
        'supplier' => 'ไผ่ทอง',
        'barcode' => '8850123456905',
        'notes' => 'ไอศกรีมกะทิสดสูตรโบราณหอมหวาน',
        'is_active' => true,
        'aliases' => ['ไอศกรีมกะทิ', 'ไอติมกะทิ', 'Coconut Ice Cream'],
    ],
    [
        'name' => 'Simple Syrup',
        'name_th' => 'น้ำเชื่อม',
        'category_name' => 'Seasoning',
        'base_unit' => 'ml',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 260.0,
        'protein_100g' => 0.0,
        'carbs_100g' => 67.0,
        'fat_100g' => 0.0,
        'sugar_100g' => 67.0,
        'sodium_100g' => 2.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 0.50,
        'supplier' => 'มิตรผล',
        'barcode' => '8850123456906',
        'notes' => 'น้ำเชื่อมเข้มข้นมิตรผล',
        'is_active' => true,
        'aliases' => ['น้ำเชื่อม', 'น้ำเชื่อมมิตรผล', 'Simple Syrup', 'Sugar Syrup'],
    ],
    [
        'name' => 'Crushed Ice',
        'name_th' => 'น้ำแข็งบด',
        'category_name' => 'Beverage',
        'base_unit' => 'g',
        'display_unit' => 'cup',
        'weight_per_unit' => 150.0,
        'calories_100g' => 0.0,
        'protein_100g' => 0.0,
        'carbs_100g' => 0.0,
        'fat_100g' => 0.0,
        'sugar_100g' => 0.0,
        'sodium_100g' => 0.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 0.20,
        'supplier' => 'โรงน้ำแข็ง',
        'barcode' => '8850123456907',
        'notes' => 'น้ำแข็งหลอดเล็กบดละเอียดสะอาด',
        'is_active' => true,
        'aliases' => ['น้ำแข็ง', 'น้ำแข็งบด', 'น้ำแข็งยูนิต', 'Crushed Ice', 'Ice'],
    ],
    [
        'name' => 'Toasted Mung Beans',
        'name_th' => 'ถั่วทองคั่ว',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 10.0,
        'calories_100g' => 347.0,
        'protein_100g' => 23.8,
        'carbs_100g' => 62.6,
        'fat_100g' => 1.2,
        'sugar_100g' => 6.6,
        'sodium_100g' => 15.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 0.80,
        'supplier' => 'ไร่ทิพย์',
        'barcode' => '8850123456908',
        'notes' => 'ถั่วเขียวซีกคั่วกรอบโรยหน้าขนมไทย',
        'is_active' => true,
        'aliases' => ['ถั่วทอง', 'ถั่วเขียวซีกคั่ว', 'ถั่วแปบ', 'Crispy Mung Beans', 'Toasted Mung Beans'],
    ],
];

foreach ($beverageDessertIngredients as $item) {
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

echo "\n--- Updating Recipes for เครื่องดื่มและของหวาน Foods ---\n";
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

// 1. ชาไทยเย็น (Food 30)
$updateRecipe(30, 'สูตรต้นตำรับ ชาไทยเย็น', 'ชาไทยหอมเข้มข้นผสมนมข้นหวานหวานมันกำลังดี', [
    ['name' => 'Thai Tea Powder', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Condensed Milk', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Evaporated Milk', 'qty' => 20.0, 'unit' => 'ml'],
    ['name' => 'Crushed Ice', 'qty' => 150.0, 'unit' => 'g'],
]);

// 2. ชาเขียวเย็น (Food 31)
$updateRecipe(31, 'สูตรต้นตำรับ ชาเขียวเย็น', 'ชาเขียวนมกลิ่นหอมผ่อนคลายหวานมันนุ่มลิ้น', [
    ['name' => 'Green Tea Powder', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Condensed Milk', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Evaporated Milk', 'qty' => 20.0, 'unit' => 'ml'],
    ['name' => 'Crushed Ice', 'qty' => 150.0, 'unit' => 'g'],
]);

// 3. ชามะนาว (Food 32)
$updateRecipe(32, 'สูตรต้นตำรับ ชามะนาว', 'ชาไทยเปรี้ยวหวานสดชื่นจากน้ำมะนาวสด', [
    ['name' => 'Thai Tea Powder', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Lime Juice', 'qty' => 20.0, 'unit' => 'ml'],
    ['name' => 'Simple Syrup', 'qty' => 30.0, 'unit' => 'ml'],
    ['name' => 'Crushed Ice', 'qty' => 150.0, 'unit' => 'g'],
]);

// 4. กาแฟโบราณ (Food 33)
$updateRecipe(33, 'สูตรต้นตำรับ กาแฟโบราณ', 'กาแฟโบราณยกล้อรสเข้มข้นตามตำรับดั้งเดิม', [
    ['name' => 'Traditional Coffee Powder', 'qty' => 20.0, 'unit' => 'g'],
    ['name' => 'Condensed Milk', 'qty' => 35.0, 'unit' => 'g'],
    ['name' => 'Evaporated Milk', 'qty' => 20.0, 'unit' => 'ml'],
    ['name' => 'Crushed Ice', 'qty' => 150.0, 'unit' => 'g'],
]);

// 5. น้ำแตงโมปั่น (Food 34)
$updateRecipe(34, 'สูตรต้นตำรับ น้ำแตงโมปั่น', 'น้ำแตงโมเนื้อแดงปั่นละเอียดหวานเย็นชื่นใจ', [
    ['name' => 'Watermelon', 'qty' => 200.0, 'unit' => 'g'],
    ['name' => 'Simple Syrup', 'qty' => 25.0, 'unit' => 'ml'],
    ['name' => 'Crushed Ice', 'qty' => 150.0, 'unit' => 'g'],
]);

// 6. น้ำมะพร้าวสด (Food 35)
$updateRecipe(35, 'สูตรต้นตำรับ น้ำมะพร้าวสด', 'น้ำมะพร้าวหอมสดแท้ 100% หวานชื่นใจ', [
    ['name' => 'Fresh Coconut Water', 'qty' => 250.0, 'unit' => 'ml'],
    ['name' => 'Crushed Ice', 'qty' => 100.0, 'unit' => 'g'],
]);

// 7. เฉาก๊วยนมสด (Food 36)
$updateRecipe(36, 'สูตรต้นตำรับ เฉาก๊วยนมสด', 'เฉาก๊วยชากังราวหนุบหนับราดนมสดหวานมัน', [
    ['name' => 'Grass Jelly', 'qty' => 100.0, 'unit' => 'g'],
    ['name' => 'Milk', 'qty' => 120.0, 'unit' => 'ml'],
    ['name' => 'Condensed Milk', 'qty' => 20.0, 'unit' => 'g'],
    ['name' => 'Crushed Ice', 'qty' => 100.0, 'unit' => 'g'],
]);

// 8. บัวลอยนมสด (Food 37)
$updateRecipe(37, 'สูตรต้นตำรับ บัวลอยนมสด', 'เม็ดบัวลอยนุ่มๆ ในน้ำนมสดกะทิหอมหวาน', [
    ['name' => 'Bua Loy Balls', 'qty' => 100.0, 'unit' => 'g'],
    ['name' => 'Milk', 'qty' => 150.0, 'unit' => 'ml'],
    ['name' => 'Condensed Milk', 'qty' => 25.0, 'unit' => 'g'],
    ['name' => 'Coconut Milk', 'qty' => 20.0, 'unit' => 'ml'],
]);

// 9. ข้าวเหนียวมะม่วง (Food 38)
$updateRecipe(38, 'สูตรต้นตำรับ ข้าวเหนียวมะม่วง', 'ข้าวเหนียวมูนกะทิหอมนุ่มเสิร์ฟพร้อมมะม่วงน้ำดอกไม้สุกหวาน', [
    ['name' => 'Sticky Rice', 'qty' => 120.0, 'unit' => 'g'],
    ['name' => 'Ripe Mango', 'qty' => 150.0, 'unit' => 'g'],
    ['name' => 'Coconut Milk', 'qty' => 30.0, 'unit' => 'ml'],
    ['name' => 'Toasted Mung Beans', 'qty' => 10.0, 'unit' => 'g'],
]);

// 10. ไอศกรีมกะทิสด (Food 39)
$updateRecipe(39, 'สูตรต้นตำรับ ไอศกรีมกะทิสด', 'ไอศกรีมกะทิสดทรงเครื่องถั่วลิสงและข้าวเหนียวมูน', [
    ['name' => 'Coconut Ice Cream Base', 'qty' => 160.0, 'unit' => 'g'],
    ['name' => 'Peanuts', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Sticky Rice', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Evaporated Milk', 'qty' => 10.0, 'unit' => 'ml'],
]);

echo "\n=== COMPLETED SEEDING INGREDIENTS FOR BEVERAGES & DESSERTS ===\n";
