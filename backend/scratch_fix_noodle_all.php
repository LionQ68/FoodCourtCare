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

echo "=== Refining All 'ก๋วยเตี๋ยวและเส้น' (Noodles & Pasta) Foods & Recipes ===\n\n";

$ings = Ingredient::pluck('id', 'name')->toArray();

// Create or Update Food 37 & Food 38 for Category 10
$f37 = Food::firstOrCreate(
    ['name' => 'ผัดซีอิ๊วหมูหมัก'],
    [
        'vendor_id' => null,
        'category_id' => 10,
        'slug' => 'pad-see-ew-moo-'.Str::random(5),
        'description' => 'เส้นใหญ่ผัดซีอิ๊วดำหมักหอมกระทะ หมูชิ้นนุ่ม ผักคะน้ากรอบและไข่ไก่สด',
        'price' => 45.0,
        'calories' => 510,
        'protein' => 22,
        'carbs' => 58,
        'fat' => 20,
        'sugar' => 4,
        'sodium' => 820,
        'cooking_time' => 5,
        'tastes' => json_encode(['เค็ม', 'หวาน']),
        'allergens' => json_encode(['Egg', 'Soy']),
        'image' => 'assets/images/pad_thai.jpg',
        'is_active' => true,
    ]
);
echo "✓ Verified Food ID {$f37->id}: {$f37->name}\n";

$f38 = Food::firstOrCreate(
    ['name' => 'ราดหน้าหมูหมัก'],
    [
        'vendor_id' => null,
        'category_id' => 10,
        'slug' => 'rad-na-moo-'.Str::random(5),
        'description' => 'เส้นใหญ่คั่วหอมกระทะ ราดน้ำซุปเหนียวนุ่มหมักเต้าเจี้ยว หมูชิ้นนุ่มละมุนและผักคะน้า',
        'price' => 45.0,
        'calories' => 480,
        'protein' => 24,
        'carbs' => 54,
        'fat' => 18,
        'sugar' => 5,
        'sodium' => 890,
        'cooking_time' => 6,
        'tastes' => json_encode(['เค็ม', 'หวาน']),
        'allergens' => json_encode(['Soy']),
        'image' => 'assets/images/pad_thai.jpg',
        'is_active' => true,
    ]
);
echo "✓ Verified Food ID {$f38->id}: {$f38->name}\n";

$noodleRecipes = [
    // Food 17: ก๋วยเตี๋ยวหมูน้ำตก
    17 => [
        'name' => 'สูตรต้นตำรับ ก๋วยเตี๋ยวหมูน้ำตก',
        'desc' => 'ก๋วยเตี๋ยวเส้นเล็กลวกนุ่ม น้ำซุปเลือดเข้มข้น ใส่หมูชิ้น ลูกชิ้นหมู ผักบุ้งและถั่วงอก',
        'items' => [
            ['name' => 'Thin Rice Noodles', 'qty' => 120.0, 'unit' => 'g'],
            ['name' => 'Sliced Pork', 'qty' => 60.0, 'unit' => 'g'],
            ['name' => 'Pork Balls', 'qty' => 45.0, 'unit' => 'g'],
            ['name' => 'Morning Glory', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Bean Sprouts', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Blood Jelly', 'qty' => 25.0, 'unit' => 'g'],
            ['name' => 'Garlic', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Soy Sauce', 'qty' => 5.0, 'unit' => 'ml'],
            ['name' => 'Dark Soy Sauce', 'qty' => 3.0, 'unit' => 'ml'],
            ['name' => 'Sugar', 'qty' => 2.0, 'unit' => 'g'],
            ['name' => 'Pepper', 'qty' => 1.0, 'unit' => 'g'],
        ],
    ],
    // Food 18: ก๋วยเตี๋ยวต้มยำทะเล
    18 => [
        'name' => 'สูตรต้นตำรับ ก๋วยเตี๋ยวต้มยำทะเล',
        'desc' => 'ก๋วยเตี๋ยวต้มยำทะเลรสเปรี้ยวแซ่บจัดจ้าน ใส่กุ้งสด ปลาหมึก ถั่วลิสงคั่วและน้ำมะนาวแท้',
        'items' => [
            ['name' => 'Thin Rice Noodles', 'qty' => 120.0, 'unit' => 'g'],
            ['name' => 'Shrimp', 'qty' => 45.0, 'unit' => 'g'],
            ['name' => 'Squid', 'qty' => 40.0, 'unit' => 'g'],
            ['name' => 'Tom Yum Paste', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Lime Juice', 'qty' => 15.0, 'unit' => 'ml'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Chili', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Bean Sprouts', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Peanuts', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Sugar', 'qty' => 5.0, 'unit' => 'g'],
        ],
    ],
    // Food 19: บะหมี่เกี๊ยวหมูแดง
    19 => [
        'name' => 'สูตรต้นตำรับ บะหมี่เกี๊ยวหมูแดง',
        'desc' => 'บะหมี่ไข่เส้นนุ่ม ท็อปด้วยเกี๊ยวหมูกุ้ง หมูแดงอบน้ำผึ้งและผักคะน้าสด',
        'items' => [
            ['name' => 'Egg Noodles', 'qty' => 100.0, 'unit' => 'g'],
            ['name' => 'Pork Wonton', 'qty' => 60.0, 'unit' => 'g'],
            ['name' => 'Red Roast Pork', 'qty' => 40.0, 'unit' => 'g'],
            ['name' => 'Chinese Kale', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Garlic', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Soy Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Sesame Oil', 'qty' => 2.0, 'unit' => 'ml'],
            ['name' => 'Sugar', 'qty' => 2.0, 'unit' => 'g'],
        ],
    ],
    // Food 20: ผัดไทยห่อไข่
    20 => [
        'name' => 'สูตรต้นตำรับ ผัดไทยห่อไข่',
        'desc' => 'เส้นเล็กผัดซอสมะขามเปียกและน้ำตาลปี๊บ ใส่กุ้งสด ผักกุยช่าย ถั่วงอก ห่อด้วยไข่เจียวบางกรอบ',
        'items' => [
            ['name' => 'Thin Rice Noodles', 'qty' => 100.0, 'unit' => 'g'],
            ['name' => 'Egg', 'qty' => 1.0, 'unit' => 'egg'],
            ['name' => 'Shrimp', 'qty' => 45.0, 'unit' => 'g'],
            ['name' => 'Chinese Chives', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Bean Sprouts', 'qty' => 40.0, 'unit' => 'g'],
            ['name' => 'Tamarind Paste', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Palm Sugar', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Cooking Oil', 'qty' => 15.0, 'unit' => 'ml'],
            ['name' => 'Peanuts', 'qty' => 10.0, 'unit' => 'g'],
        ],
    ],
    // Food 21: ข้าวซอยไก่
    21 => [
        'name' => 'สูตรต้นตำรับ ข้าวซอยไก่',
        'desc' => 'ข้าวซอยเส้นนุ่มลวกคู่เส้นกรอบ น่องไก่เปื่อยนุ่ม แกงกะทิข้นหอมเครื่องแกงเหนือ',
        'items' => [
            ['name' => 'Khao Soi Noodles', 'qty' => 120.0, 'unit' => 'g'],
            ['name' => 'Chicken Thigh', 'qty' => 100.0, 'unit' => 'g'],
            ['name' => 'Coconut Milk', 'qty' => 100.0, 'unit' => 'ml'],
            ['name' => 'Red Curry Paste', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Palm Sugar', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Pickled Mustard Greens', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Shallots', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Lime Juice', 'qty' => 15.0, 'unit' => 'ml'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
        ],
    ],
    // Food 22: ข้าวซอยเนื้อ
    22 => [
        'name' => 'สูตรต้นตำรับ ข้าวซอยเนื้อ',
        'desc' => 'ข้าวซอยเนื้อวัวเคี่ยวเปื่อยนุ่ม รสชาติเข้มข้นหอมกะทิและพริกแกงข้าวซอย',
        'items' => [
            ['name' => 'Khao Soi Noodles', 'qty' => 120.0, 'unit' => 'g'],
            ['name' => 'Beef', 'qty' => 100.0, 'unit' => 'g'],
            ['name' => 'Coconut Milk', 'qty' => 100.0, 'unit' => 'ml'],
            ['name' => 'Red Curry Paste', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Palm Sugar', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Pickled Mustard Greens', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Shallots', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Lime Juice', 'qty' => 15.0, 'unit' => 'ml'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
        ],
    ],
    // Food 23: ขนมจีนน้ำเงี้ยว
    23 => [
        'name' => 'สูตรต้นตำรับ ขนมจีนน้ำเงี้ยว',
        'desc' => 'ขนมจีนแป้งหมัก ทานคู่กับน้ำเงี้ยวหมูสับ ซี่โครงหมู ดอกงิ้วและเลือดหมูเคี่ยวเข้มข้น',
        'items' => [
            ['name' => 'Fermented Rice Noodles', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Minced Pork', 'qty' => 50.0, 'unit' => 'g'],
            ['name' => 'Pork Ribs', 'qty' => 50.0, 'unit' => 'g'],
            ['name' => 'Nam Ngiao Paste', 'qty' => 25.0, 'unit' => 'g'],
            ['name' => 'Red Cotton Tree Flower', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Blood Jelly', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Pickled Mustard Greens', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Bean Sprouts', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
        ],
    ],
    // Food 37: ผัดซีอิ๊วหมูหมัก
    $f37->id => [
        'name' => 'สูตรต้นตำรับ ผัดซีอิ๊วหมูหมัก',
        'desc' => 'เส้นใหญ่ผัดซีอิ๊วดำหมักหอมกระทะ หมูชิ้นนุ่ม ผักคะน้ากรอบและไข่ไก่สด',
        'items' => [
            ['name' => 'Wide Rice Noodles', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Sliced Pork', 'qty' => 80.0, 'unit' => 'g'],
            ['name' => 'Egg', 'qty' => 1.0, 'unit' => 'egg'],
            ['name' => 'Chinese Kale', 'qty' => 60.0, 'unit' => 'g'],
            ['name' => 'Garlic', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Dark Soy Sauce', 'qty' => 5.0, 'unit' => 'ml'],
            ['name' => 'Soy Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Oyster Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Sugar', 'qty' => 4.0, 'unit' => 'g'],
            ['name' => 'Cooking Oil', 'qty' => 15.0, 'unit' => 'ml'],
        ],
    ],
    // Food 38: ราดหน้าหมูหมัก
    $f38->id => [
        'name' => 'สูตรต้นตำรับ ราดหน้าหมูหมัก',
        'desc' => 'เส้นใหญ่คั่วหอมกระทะ ราดน้ำซุปเหนียวนุ่มหมักเต้าเจี้ยว หมูชิ้นนุ่มละมุนและผักคะน้า',
        'items' => [
            ['name' => 'Wide Rice Noodles', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Sliced Pork', 'qty' => 80.0, 'unit' => 'g'],
            ['name' => 'Chinese Kale', 'qty' => 60.0, 'unit' => 'g'],
            ['name' => 'Garlic', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Fermented Soybean Paste', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Soy Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Oyster Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Dark Soy Sauce', 'qty' => 3.0, 'unit' => 'ml'],
            ['name' => 'Sugar', 'qty' => 4.0, 'unit' => 'g'],
            ['name' => 'Tempura Flour', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Cooking Oil', 'qty' => 10.0, 'unit' => 'ml'],
        ],
    ],
];

foreach ($noodleRecipes as $foodId => $rData) {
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

echo "\n=== ALL NOODLES & PASTA DISHES UPDATED SUCCESSFULLY ===\n";
