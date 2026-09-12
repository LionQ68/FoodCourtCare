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

echo "=== Refining All 'ของทานเล่น' (Snacks & Appetizers) Foods & Recipes ===\n\n";

$ings = Ingredient::pluck('id', 'name')->toArray();

// Create or Update Food 39 & Food 40 for Category 12
$f39 = Food::firstOrCreate(
    ['name' => 'เกี๊ยวซ่าทอดกรอบ'],
    [
        'vendor_id' => null,
        'category_id' => 12,
        'slug' => 'fried-gyoza-'.Str::random(5),
        'description' => 'เกี๊ยวซ่าไส้หมูสับผสมผัก ทอดแป้งกรอบนอกนุ่มใน เสิร์ฟพร้อมน้ำจิ้มเกี๊ยวซ่าสไตล์ญี่ปุ่น',
        'price' => 40.0,
        'calories' => 320,
        'protein' => 12,
        'carbs' => 32,
        'fat' => 16,
        'sugar' => 3,
        'sodium' => 580,
        'cooking_time' => 5,
        'tastes' => json_encode(['เค็ม', 'เปรี้ยว']),
        'allergens' => json_encode(['Wheat', 'Sesame', 'Soy']),
        'image' => 'assets/images/fried_chicken.jpg',
        'is_active' => true,
    ]
);
echo "✓ Verified Food ID {$f39->id}: {$f39->name}\n";

$f40 = Food::firstOrCreate(
    ['name' => 'นักเก็ตไก่ทอด'],
    [
        'vendor_id' => null,
        'category_id' => 12,
        'slug' => 'chicken-nuggets-'.Str::random(5),
        'description' => 'นักเก็ตเนื้อไก่แน่นๆ ชุบเกล็ดขนมปังทอดเหลืองกรอบ เสิร์ฟคู่ซอสมะเขือเทศและมายองเนส',
        'price' => 40.0,
        'calories' => 350,
        'protein' => 16,
        'carbs' => 28,
        'fat' => 18,
        'sugar' => 4,
        'sodium' => 640,
        'cooking_time' => 4,
        'tastes' => json_encode(['เค็ม', 'หวาน']),
        'allergens' => json_encode(['Wheat', 'Egg']),
        'image' => 'assets/images/fried_chicken.jpg',
        'is_active' => true,
    ]
);
echo "✓ Verified Food ID {$f40->id}: {$f40->name}\n";

$snackRecipes = [
    // Food 24: ลูกชิ้นทอด (ชุด/ไม้)
    24 => [
        'name' => 'สูตรต้นตำรับ ลูกชิ้นทอด',
        'desc' => 'ลูกชิ้นหมูเนื้อแน่นทอดกรอบนอกนุ่มใน ราดน้ำจิ้มมะขามรสหวานเผ็ด เสิร์ฟพร้อมแตงกวาเคียง',
        'items' => [
            ['name' => 'Pork Balls', 'qty' => 100.0, 'unit' => 'g'],
            ['name' => 'Cooking Oil', 'qty' => 30.0, 'unit' => 'ml'],
            ['name' => 'Sweet Chili Sauce', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Cucumber', 'qty' => 20.0, 'unit' => 'g'],
        ],
    ],
    // Food 25: ไก่ทอดสไตล์หาดใหญ่ (ชิ้น)
    25 => [
        'name' => 'สูตรต้นตำรับ ไก่ทอดสไตล์หาดใหญ่',
        'desc' => 'น่องปีกไก่หมักสามเกลอหมักเข้มข้น ชุบแป้งบางทอดกรอบ โรยหอมเจียวหอมๆ ราดน้ำจิ้มไก่',
        'items' => [
            ['name' => 'Chicken Wings', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Garlic', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Pepper', 'qty' => 3.0, 'unit' => 'g'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Soy Sauce', 'qty' => 5.0, 'unit' => 'ml'],
            ['name' => 'Tempura Flour', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Cooking Oil', 'qty' => 40.0, 'unit' => 'ml'],
            ['name' => 'Shallots', 'qty' => 15.0, 'unit' => 'g'],
        ],
    ],
    // Food 26: เฟรนช์ฟรายส์ชีส
    26 => [
        'name' => 'สูตรต้นตำรับ เฟรนช์ฟรายส์ชีส',
        'desc' => 'มันฝรั่งแท่งทอดกรอบโรยเกลือ ราดซอสชีสและมายองเนสรสเข้มข้น เสิร์ฟร้อนๆ',
        'items' => [
            ['name' => 'French Fries', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Cooking Oil', 'qty' => 40.0, 'unit' => 'ml'],
            ['name' => 'Salt', 'qty' => 2.0, 'unit' => 'g'],
            ['name' => 'Mayonnaise', 'qty' => 25.0, 'unit' => 'g'],
            ['name' => 'Tomato Ketchup', 'qty' => 15.0, 'unit' => 'g'],
        ],
    ],
    // Food 27: เซ็ตข้าวเหนียว น้ำพริกหนุ่ม ไส้อั่ว
    27 => [
        'name' => 'สูตรต้นตำรับ เซ็ตข้าวเหนียว น้ำพริกหนุ่ม ไส้อั่ว',
        'desc' => 'เซ็ตอาหารเหนือ ข้าวเหนียวนุ่มๆ เสิร์ฟคู่ไส้อั่วหมูสมุนไพร น้ำพริกหนุ่มรสเผ็ดหอม และแตงกวา',
        'items' => [
            ['name' => 'Sticky Rice', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Sliced Pork', 'qty' => 80.0, 'unit' => 'g'],
            ['name' => 'Chili', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Garlic', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Shallots', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Fish Sauce', 'qty' => 5.0, 'unit' => 'ml'],
            ['name' => 'Cucumber', 'qty' => 30.0, 'unit' => 'g'],
        ],
    ],
    // Food 39: เกี๊ยวซ่าทอดกรอบ
    $f39->id => [
        'name' => 'สูตรต้นตำรับ เกี๊ยวซ่าทอดกรอบ',
        'desc' => 'เกี๊ยวซ่าแป้งบางห่อหมูสับผสมผัก ทอดกรอบนอกนุ่มใน ทานคู่ซอสเกี๊ยวซ่าและน้ำมันงา',
        'items' => [
            ['name' => 'Gyoza Wrapper', 'qty' => 50.0, 'unit' => 'g'],
            ['name' => 'Minced Pork', 'qty' => 60.0, 'unit' => 'g'],
            ['name' => 'Chinese Cabbage', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Spring Onion', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Sesame Oil', 'qty' => 5.0, 'unit' => 'ml'],
            ['name' => 'Soy Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Cooking Oil', 'qty' => 25.0, 'unit' => 'ml'],
            ['name' => 'Sweet Chili Sauce', 'qty' => 15.0, 'unit' => 'g'],
        ],
    ],
    // Food 40: นักเก็ตไก่ทอด
    $f40->id => [
        'name' => 'สูตรต้นตำรับ นักเก็ตไก่ทอด',
        'desc' => 'นักเก็ตเนื้อไก่ชุบแป้งทอดกรอบ เสิร์ฟคู่ซอสมะเขือเทศและมายองเนส',
        'items' => [
            ['name' => 'Chicken Nuggets', 'qty' => 120.0, 'unit' => 'g'],
            ['name' => 'Cooking Oil', 'qty' => 30.0, 'unit' => 'ml'],
            ['name' => 'Tomato Ketchup', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Mayonnaise', 'qty' => 15.0, 'unit' => 'g'],
        ],
    ],
];

foreach ($snackRecipes as $foodId => $rData) {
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

echo "\n=== ALL SNACKS & APPETIZERS DISHES UPDATED SUCCESSFULLY ===\n";
