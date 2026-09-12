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

echo "=== Adding Ingredients for Category 'ของทานเล่น' (Appetizers & Snacks) ===\n\n";

$catIds = IngredientCategory::pluck('id', 'name')->toArray();

$appetizerIngredients = [
    [
        'name' => 'Chicken Wings',
        'name_th' => 'ปีกไก่',
        'category_name' => 'Meat',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 100.0,
        'calories_100g' => 203.0,
        'protein_100g' => 18.3,
        'carbs_100g' => 0.0,
        'fat_100g' => 14.2,
        'sugar_100g' => 0.0,
        'sodium_100g' => 82.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 18.00,
        'supplier' => 'CP FreshMart',
        'barcode' => '8850123456879',
        'notes' => 'ปีกกลางไก่สดทำสะอาด',
        'is_active' => true,
        'aliases' => ['ปีกไก่', 'ปีกกลางไก่', 'ปีกบนไก่', 'Chicken Wing', 'Chicken Wings'],
    ],
    [
        'name' => 'Gyoza Wrapper',
        'name_th' => 'แผ่นเกี๊ยวซ่า',
        'category_name' => 'Rice',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 10.0,
        'calories_100g' => 285.0,
        'protein_100g' => 8.5,
        'carbs_100g' => 58.0,
        'fat_100g' => 1.2,
        'sugar_100g' => 0.5,
        'sodium_100g' => 380.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 0.50,
        'supplier' => 'โรงงานแผ่นเกี๊ยว',
        'barcode' => '8850123456880',
        'notes' => 'แผ่นเกี๊ยวซ่าสดวงกลม',
        'is_active' => true,
        'aliases' => ['แผ่นเกี๊ยวซ่า', 'แผ่นเกี๊ยว', 'Gyoza Wrapper', 'Dumpling Wrapper'],
    ],
    [
        'name' => 'French Fries',
        'name_th' => 'เฟรนช์ฟรายส์',
        'category_name' => 'Vegetable',
        'base_unit' => 'g',
        'display_unit' => 'pack',
        'weight_per_unit' => 100.0,
        'calories_100g' => 312.0,
        'protein_100g' => 3.4,
        'carbs_100g' => 41.0,
        'fat_100g' => 15.0,
        'sugar_100g' => 0.3,
        'sodium_100g' => 210.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 12.00,
        'supplier' => 'McCain',
        'barcode' => '8850123456881',
        'notes' => 'มันฝรั่งแท่งแช่แข็งสำหรับทอด',
        'is_active' => true,
        'aliases' => ['เฟรนช์ฟรายส์', 'มันฝรั่งทอด', 'French Fries', 'Fries'],
    ],
    [
        'name' => 'Chicken Nuggets',
        'name_th' => 'นักเก็ตไก่',
        'category_name' => 'Meat',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 20.0,
        'calories_100g' => 296.0,
        'protein_100g' => 15.0,
        'carbs_100g' => 18.0,
        'fat_100g' => 18.0,
        'sugar_100g' => 0.5,
        'sodium_100g' => 540.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 2.50,
        'supplier' => 'CP',
        'barcode' => '8850123456882',
        'notes' => 'นักเก็ตเนื้อไก่บดชุบแป้งทอดแช่แข็ง',
        'is_active' => true,
        'aliases' => ['นักเก็ต', 'นักเก็ตไก่', 'Chicken Nugget', 'Nuggets'],
    ],
    [
        'name' => 'Spring Roll Wrapper',
        'name_th' => 'แผ่นเปาะเปี๊ยะ',
        'category_name' => 'Rice',
        'base_unit' => 'g',
        'display_unit' => 'piece',
        'weight_per_unit' => 15.0,
        'calories_100g' => 290.0,
        'protein_100g' => 7.0,
        'carbs_100g' => 62.0,
        'fat_100g' => 1.0,
        'sugar_100g' => 0.5,
        'sodium_100g' => 350.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 0.80,
        'supplier' => 'ตลาดสด',
        'barcode' => '8850123456883',
        'notes' => 'แผ่นแป้งเปาะเปี๊ยะสดแผ่นสี่เหลี่ยม',
        'is_active' => true,
        'aliases' => ['แผ่นเปาะเปี๊ยะ', 'แผ่นปอเปี๊ยะ', 'Spring Roll Wrapper', 'Pastry Sheet'],
    ],
    [
        'name' => 'Pork Satay Paste',
        'name_th' => 'เครื่องหมักสะเต๊ะ',
        'category_name' => 'Seasoning',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 320.0,
        'protein_100g' => 8.0,
        'carbs_100g' => 52.0,
        'fat_100g' => 9.0,
        'sugar_100g' => 15.0,
        'sodium_100g' => 1800.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.50,
        'supplier' => 'งอบกวน',
        'barcode' => '8850123456884',
        'notes' => 'ผงเครื่องหมักหมูสะเต๊ะสำเร็จรูป',
        'is_active' => true,
        'aliases' => ['ผงสะเต๊ะ', 'เครื่องหมักสะเต๊ะ', 'Satay Powder', 'Satay Seasoning'],
    ],
    [
        'name' => 'Satay Peanut Sauce',
        'name_th' => 'น้ำจิ้มสะเต๊ะ',
        'category_name' => 'Sauce',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 20.0,
        'calories_100g' => 240.0,
        'protein_100g' => 6.0,
        'carbs_100g' => 22.0,
        'fat_100g' => 15.0,
        'sugar_100g' => 16.0,
        'sodium_100g' => 950.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 2.00,
        'supplier' => 'ทำเอง',
        'barcode' => '8850123456885',
        'notes' => 'น้ำราดสะเต๊ะถั่วลิสงบดเข้มข้น',
        'is_active' => true,
        'aliases' => ['น้ำจิ้มสะเต๊ะ', 'น้ำราดสะเต๊ะ', 'Satay Sauce', 'Peanut Satay Sauce'],
    ],
    [
        'name' => 'Sweet Chili Sauce',
        'name_th' => 'น้ำจิ้มไก่',
        'category_name' => 'Sauce',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 20.0,
        'calories_100g' => 190.0,
        'protein_100g' => 0.5,
        'carbs_100g' => 46.0,
        'fat_100g' => 0.2,
        'sugar_100g' => 42.0,
        'sodium_100g' => 1400.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.20,
        'supplier' => 'แม่ประนอม',
        'barcode' => '8850123456886',
        'notes' => 'น้ำจิ้มไก่สูตรดั้งเดิม',
        'is_active' => true,
        'aliases' => ['น้ำจิ้มไก่', 'น้ำจิ้มไก่แม่ประนอม', 'Sweet Chili Sauce'],
    ],
    [
        'name' => 'Plum Sauce',
        'name_th' => 'น้ำจิ้มบ๊วย',
        'category_name' => 'Sauce',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 20.0,
        'calories_100g' => 210.0,
        'protein_100g' => 0.3,
        'carbs_100g' => 51.0,
        'fat_100g' => 0.1,
        'sugar_100g' => 48.0,
        'sodium_100g' => 850.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.50,
        'supplier' => 'เด็กสมบูรณ์',
        'barcode' => '8850123456887',
        'notes' => 'น้ำจิ้มบ๊วยเจี่ยหวานอมเปรี้ยว',
        'is_active' => true,
        'aliases' => ['น้ำจิ้มบ๊วย', 'น้ำจิ้มบ๊วยเจี่ย', 'Plum Sauce', 'Sweet Plum Sauce'],
    ],
    [
        'name' => 'Ajad Cucumber Dip',
        'name_th' => 'น้ำจิ้มอาจาด',
        'category_name' => 'Sauce',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 20.0,
        'calories_100g' => 120.0,
        'protein_100g' => 0.4,
        'carbs_100g' => 29.0,
        'fat_100g' => 0.1,
        'sugar_100g' => 27.0,
        'sodium_100g' => 650.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.00,
        'supplier' => 'ทำเอง',
        'barcode' => '8850123456888',
        'notes' => 'น้ำอาจาดแตงกวาพริกชีฟ้าหอมแดง',
        'is_active' => true,
        'aliases' => ['น้ำจิ้มอาจาด', 'อาจาด', 'Cucumber Relish', 'Ajad Dip'],
    ],
    [
        'name' => 'Tempura Flour',
        'name_th' => 'แป้งทอดกรอบ',
        'category_name' => 'Rice',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 355.0,
        'protein_100g' => 8.0,
        'carbs_100g' => 78.0,
        'fat_100g' => 0.8,
        'sugar_100g' => 1.0,
        'sodium_100g' => 680.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 0.80,
        'supplier' => 'โกกิ',
        'barcode' => '8850123456889',
        'notes' => 'แป้งประกอบอาหารทอดกรอบ',
        'is_active' => true,
        'aliases' => ['แป้งทอดกรอบ', 'แป้งโกกิ', 'Crispy Flour', 'Tempura Batter'],
    ],
    [
        'name' => 'Breadcrumbs',
        'name_th' => 'เกล็ดขนมปัง',
        'category_name' => 'Rice',
        'base_unit' => 'g',
        'display_unit' => 'cup',
        'weight_per_unit' => 30.0,
        'calories_100g' => 395.0,
        'protein_100g' => 13.0,
        'carbs_100g' => 72.0,
        'fat_100g' => 5.0,
        'sugar_100g' => 5.0,
        'sodium_100g' => 730.0,
        'nutrition_source' => 'ThaiFDA',
        'cost_per_unit' => 1.20,
        'supplier' => 'ตราฟาร์มเฮ้าส์',
        'barcode' => '8850123456890',
        'notes' => 'เกล็ดขนมปังอบแห้งสีขาว',
        'is_active' => true,
        'aliases' => ['เกล็ดขนมปัง', 'Panko', 'Breadcrumbs'],
    ],
    [
        'name' => 'Tomato Ketchup',
        'name_th' => 'ซอสมะเขือเทศ',
        'category_name' => 'Sauce',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 112.0,
        'protein_100g' => 1.2,
        'carbs_100g' => 26.0,
        'fat_100g' => 0.3,
        'sugar_100g' => 22.0,
        'sodium_100g' => 1110.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 0.80,
        'supplier' => 'ไฮนซ์',
        'barcode' => '8850123456891',
        'notes' => 'ซอสมะเขือเทศเข้มข้น',
        'is_active' => true,
        'aliases' => ['ซอสมะเขือเทศ', 'Ketchup', 'Tomato Ketchup'],
    ],
    [
        'name' => 'Mayonnaise',
        'name_th' => 'มายองเนส',
        'category_name' => 'Sauce',
        'base_unit' => 'g',
        'display_unit' => 'tablespoon',
        'weight_per_unit' => 15.0,
        'calories_100g' => 680.0,
        'protein_100g' => 1.0,
        'carbs_100g' => 2.5,
        'fat_100g' => 75.0,
        'sugar_100g' => 1.5,
        'sodium_100g' => 630.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 1.20,
        'supplier' => 'คิวพี',
        'barcode' => '8850123456892',
        'notes' => 'มายองเนสรสกลมกล่อม',
        'is_active' => true,
        'aliases' => ['มายองเนส', 'น้ำสลัดมายองเนส', 'Mayonnaise', 'Mayo'],
    ],
    [
        'name' => 'Sesame Oil',
        'name_th' => 'น้ำมันงา',
        'category_name' => 'Sauce',
        'base_unit' => 'ml',
        'display_unit' => 'teaspoon',
        'weight_per_unit' => 5.0,
        'calories_100g' => 884.0,
        'protein_100g' => 0.0,
        'carbs_100g' => 0.0,
        'fat_100g' => 100.0,
        'sugar_100g' => 0.0,
        'sodium_100g' => 0.0,
        'nutrition_source' => 'USDA',
        'cost_per_unit' => 1.50,
        'supplier' => 'มังกรคู่',
        'barcode' => '8850123456893',
        'notes' => 'น้ำมันงาบริสุทธิ์หอมปรุงอาหาร',
        'is_active' => true,
        'aliases' => ['น้ำมันงา', 'น้ำมันงาบริสุทธิ์', 'Sesame Oil'],
    ],
];

foreach ($appetizerIngredients as $item) {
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

echo "\n--- Updating Recipes for ของทานเล่น Foods ---\n";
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

// 1. ปีกไก่ทอดน้ำปลา (Food 24)
$updateRecipe(24, 'สูตรต้นตำรับ ปีกไก่ทอดน้ำปลา', 'ปีกไก่หมักน้ำปลาแท้ทอดกรอบเหลืองทอง', [
    ['name' => 'Chicken Wings', 'qty' => 150.0, 'unit' => 'g'],
    ['name' => 'Fish Sauce', 'qty' => 15.0, 'unit' => 'ml'],
    ['name' => 'Tempura Flour', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Cooking Oil', 'qty' => 30.0, 'unit' => 'ml'],
    ['name' => 'Sweet Chili Sauce', 'qty' => 20.0, 'unit' => 'g'],
]);

// 2. เกี๊ยวซ่าทอด (Food 25)
$updateRecipe(25, 'สูตรต้นตำรับ เกี๊ยวซ่าทอด', 'เกี๊ยวซ่าไส้หมูสับผสมผักทอดกรอบนอกนุ่มใน', [
    ['name' => 'Gyoza Wrapper', 'qty' => 50.0, 'unit' => 'g'],
    ['name' => 'Minced Pork', 'qty' => 60.0, 'unit' => 'g'],
    ['name' => 'Cabbage', 'qty' => 20.0, 'unit' => 'g'],
    ['name' => 'Spring Onion', 'qty' => 5.0, 'unit' => 'g'],
    ['name' => 'Sesame Oil', 'qty' => 5.0, 'unit' => 'ml'],
    ['name' => 'Soy Sauce', 'qty' => 10.0, 'unit' => 'ml'],
    ['name' => 'Cooking Oil', 'qty' => 25.0, 'unit' => 'ml'],
]);

// 3. เฟรนช์ฟรายส์ (Food 26)
$updateRecipe(26, 'สูตรต้นตำรับ เฟรนช์ฟรายส์', 'มันฝรั่งทอดกรอบโรยเกลือเสิร์ฟพร้อมซอสมะเขือเทศ', [
    ['name' => 'French Fries', 'qty' => 150.0, 'unit' => 'g'],
    ['name' => 'Salt', 'qty' => 2.0, 'unit' => 'g'],
    ['name' => 'Cooking Oil', 'qty' => 40.0, 'unit' => 'ml'],
    ['name' => 'Tomato Ketchup', 'qty' => 20.0, 'unit' => 'g'],
]);

// 4. นักเก็ตไก่ (Food 27)
$updateRecipe(27, 'สูตรต้นตำรับ นักเก็ตไก่', 'นักเก็ตเนื้อไก่บดทอดกรอบเสิร์ฟพร้อมดิปมายองเนสและซอสมะเขือเทศ', [
    ['name' => 'Chicken Nuggets', 'qty' => 120.0, 'unit' => 'g'],
    ['name' => 'Cooking Oil', 'qty' => 30.0, 'unit' => 'ml'],
    ['name' => 'Tomato Ketchup', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Mayonnaise', 'qty' => 15.0, 'unit' => 'g'],
]);

// 5. ปอเปี๊ยะทอด (Food 28)
$updateRecipe(28, 'สูตรต้นตำรับ ปอเปี๊ยะทอด', 'ปอเปี๊ยะไส้วุ้นเส้นและหมูสับทอดกรอบเสิร์ฟพร้อมน้ำจิ้มบ๊วย', [
    ['name' => 'Spring Roll Wrapper', 'qty' => 45.0, 'unit' => 'g'],
    ['name' => 'Minced Pork', 'qty' => 40.0, 'unit' => 'g'],
    ['name' => 'Glass Noodles', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Carrot', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Cabbage', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Cooking Oil', 'qty' => 30.0, 'unit' => 'ml'],
    ['name' => 'Plum Sauce', 'qty' => 20.0, 'unit' => 'g'],
]);

// 6. หมูสะเต๊ะ (Food 29)
$updateRecipe(29, 'สูตรต้นตำรับ หมูสะเต๊ะ', 'หมูสะเต๊ะย่างถ่านหอมนุ่มเสิร์ฟพร้อมน้ำจิ้มถั่วและอาจาด', [
    ['name' => 'Sliced Pork', 'qty' => 120.0, 'unit' => 'g'],
    ['name' => 'Coconut Milk', 'qty' => 30.0, 'unit' => 'ml'],
    ['name' => 'Pork Satay Paste', 'qty' => 15.0, 'unit' => 'g'],
    ['name' => 'Satay Peanut Sauce', 'qty' => 30.0, 'unit' => 'g'],
    ['name' => 'Ajad Cucumber Dip', 'qty' => 30.0, 'unit' => 'g'],
]);

echo "\n=== COMPLETED SEEDING INGREDIENTS FOR APPETIZERS & SNACKS ===\n";
