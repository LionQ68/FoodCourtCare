<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Food;
use App\Models\Ingredient;
use App\Models\Recipe;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Str;

echo "=== Refining All 'เครื่องดื่มและของหวาน' (Beverages & Desserts) Foods & Recipes ===\n\n";

$ings = Ingredient::pluck('id', 'name')->toArray();

// Create or Update Food 41 & Food 42 for Category 13
$f41 = Food::firstOrCreate(
    ['name' => 'ข้าวเหนียวมะม่วง'],
    [
        'vendor_id' => null,
        'category_id' => 13,
        'slug' => 'mango-sticky-rice-'.Str::random(5),
        'description' => 'มะม่วงน้ำดอกไม้สุกหวานฉ่ำ เสิร์ฟพร้อมข้าวเหนียวมูนกะทิหอมนุ่ม โรยถั่วทองคั่วกรุบกรอบ',
        'price' => 60.0,
        'calories' => 420,
        'protein' => 6,
        'carbs' => 78,
        'fat' => 10,
        'sugar' => 32,
        'sodium' => 180,
        'cooking_time' => 3,
        'tastes' => json_encode(['หวาน', 'มัน']),
        'allergens' => json_encode([]),
        'image' => 'assets/images/iced_tea.jpg',
        'is_active' => true,
    ]
);
echo "✓ Verified Food ID {$f41->id}: {$f41->name}\n";

$f42 = Food::firstOrCreate(
    ['name' => 'ชาเขียวเย็นนมสด'],
    [
        'vendor_id' => null,
        'category_id' => 13,
        'slug' => 'iced-green-tea-'.Str::random(5),
        'description' => 'ชาเขียวตรามือชงสด หอมกลิ่นชาเขียวแท้ ผสมนมข้นหวานและนมข้นจืดราดบนน้ำแข็งเย็นสดชื่น',
        'price' => 35.0,
        'calories' => 210,
        'protein' => 4,
        'carbs' => 34,
        'fat' => 7,
        'sugar' => 26,
        'sodium' => 95,
        'cooking_time' => 3,
        'tastes' => json_encode(['หวาน', 'มัน']),
        'allergens' => json_encode(['Milk']),
        'image' => 'assets/images/iced_tea.jpg',
        'is_active' => true,
    ]
);
echo "✓ Verified Food ID {$f42->id}: {$f42->name}\n";

$drinkDessertRecipes = [
    // Food 28: ชาไทยเย็น / ชาเขียวเย็น
    28 => [
        'name' => 'สูตรต้นตำรับ ชาไทยเย็นนมสด',
        'desc' => 'ชาไทยตรามือชงสด ผสมนมข้นหวานและนมข้นจืด หวานมันกลมกล่อม ราดบนน้ำแข็งบด',
        'items' => [
            ['name' => 'Thai Tea Powder', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Condensed Milk', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Evaporated Milk', 'qty' => 20.0, 'unit' => 'ml'],
            ['name' => 'Simple Syrup', 'qty' => 15.0, 'unit' => 'ml'],
            ['name' => 'Crushed Ice', 'qty' => 150.0, 'unit' => 'g'],
        ],
    ],
    // Food 29: น้ำผลไม้ปั่นรวมมิตร
    29 => [
        'name' => 'สูตรต้นตำรับ น้ำผลไม้ปั่นรวมมิตร',
        'desc' => 'แตงโมสดและน้ำมะพร้าวสดปั่นเนื้อละเอียด เติมไซรัปและน้ำมะนาวสด หวานเปรี้ยวสดชื่น',
        'items' => [
            ['name' => 'Watermelon', 'qty' => 80.0, 'unit' => 'g'],
            ['name' => 'Fresh Coconut Water', 'qty' => 100.0, 'unit' => 'ml'],
            ['name' => 'Simple Syrup', 'qty' => 20.0, 'unit' => 'ml'],
            ['name' => 'Lime Juice', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Crushed Ice', 'qty' => 150.0, 'unit' => 'g'],
        ],
    ],
    // Food 30: กาแฟสด (อเมริกาโน่ / ลาเต้)
    30 => [
        'name' => 'สูตรต้นตำรับ กาแฟเย็น (เอสเพรสโซ่/ลาเต้)',
        'desc' => 'กาแฟคั่วบดเข้มข้น ผสมนมข้นหวานและนมข้นจืด หอมกลิ่นกาแฟสดกลมกล่อม',
        'items' => [
            ['name' => 'Traditional Coffee Powder', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Condensed Milk', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Evaporated Milk', 'qty' => 25.0, 'unit' => 'ml'],
            ['name' => 'Simple Syrup', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Crushed Ice', 'qty' => 150.0, 'unit' => 'g'],
        ],
    ],
    // Food 31: น้ำแข็งใส (เลือก 3 ท็อปปิ้ง)
    31 => [
        'name' => 'สูตรต้นตำรับ น้ำแข็งใสรวมมิตร',
        'desc' => 'น้ำแข็งใสเกล็ดหิมะ ท็อปด้วยเฉาก๊วย เม็ดบัวลอย ราดนมข้นหวานและน้ำหวานเฮลซ์บลูบอย',
        'items' => [
            ['name' => 'Crushed Ice', 'qty' => 200.0, 'unit' => 'g'],
            ['name' => 'Grass Jelly', 'qty' => 40.0, 'unit' => 'g'],
            ['name' => 'Bua Loy Balls', 'qty' => 40.0, 'unit' => 'g'],
            ['name' => 'Condensed Milk', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Simple Syrup', 'qty' => 30.0, 'unit' => 'ml'],
        ],
    ],
    // Food 41: ข้าวเหนียวมะม่วง
    $f41->id => [
        'name' => 'สูตรต้นตำรับ ข้าวเหนียวมะม่วง',
        'desc' => 'มะม่วงน้ำดอกไม้สุกหั่นชิ้น เสิร์ฟคู่ข้าวเหนียวมูนกะทิสด ราดน้ำกะทิเคี่ยวและถั่วทองคั่ว',
        'items' => [
            ['name' => 'Ripe Mango', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Sticky Rice', 'qty' => 120.0, 'unit' => 'g'],
            ['name' => 'Coconut Milk', 'qty' => 40.0, 'unit' => 'ml'],
            ['name' => 'Palm Sugar', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Salt', 'qty' => 1.0, 'unit' => 'g'],
            ['name' => 'Toasted Mung Beans', 'qty' => 5.0, 'unit' => 'g'],
        ],
    ],
    // Food 42: ชาเขียวเย็นนมสด
    $f42->id => [
        'name' => 'สูตรต้นตำรับ ชาเขียวเย็นนมสด',
        'desc' => 'ชาเขียวตรามือชงสด ผสมนมข้นหวานและนมข้นจืด หวานมันกลมกล่อม ราดบนน้ำแข็งบด',
        'items' => [
            ['name' => 'Green Tea Powder', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Condensed Milk', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Evaporated Milk', 'qty' => 20.0, 'unit' => 'ml'],
            ['name' => 'Simple Syrup', 'qty' => 15.0, 'unit' => 'ml'],
            ['name' => 'Crushed Ice', 'qty' => 150.0, 'unit' => 'g'],
        ],
    ],
];

foreach ($drinkDessertRecipes as $foodId => $rData) {
    $food = Food::find($foodId);
    if (! $food) {
        continue;
    }

    $recipe = $food->activeRecipe;
    if (! $recipe) {
        $recipe = Recipe::create([
            'food_id' => $food->id,
            'name' => $rData['name'],
            'description' => $rData['desc'],
            'version' => 1,
            'is_active' => true,
        ]);
    } else {
        $recipe->update([
            'name' => $rData['name'],
            'description' => $rData['desc'],
        ]);
        $recipe->ingredients()->delete();
    }

    $toCreate = [];
    $sort = 1;
    foreach ($rData['items'] as $item) {
        $ingId = $ings[$item['name']] ?? null;
        if ($ingId) {
            $toCreate[] = [
                'ingredient_id' => $ingId,
                'quantity' => $item['qty'],
                'unit' => $item['unit'],
                'loss_percent' => 0.0,
                'sort_order' => $sort++,
            ];
        } else {
            echo "⚠️ Warning: Ingredient '{$item['name']}' not found in DB\n";
        }
    }

    $recipe->ingredients()->createMany($toCreate);
    echo "✓ Updated Recipe for Food {$food->id} ({$food->name}) with ".count($toCreate)." ingredients.\n";
}

echo "\n=== ALL BEVERAGES & DESSERTS DISHES UPDATED SUCCESSFULLY ===\n";
