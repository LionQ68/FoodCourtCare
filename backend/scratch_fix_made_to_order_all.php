<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Food;
use App\Models\Ingredient;
use App\Models\Recipe;
use Illuminate\Contracts\Console\Kernel;

echo "=== Refining All 'อาหารตามสั่ง' (Made to Order) Foods & Recipes ===\n\n";

// 1. Fill missing name_th for ingredients 31-44
$nameThMap = [
    'Crispy Pork' => 'หมูกรอบ',
    'Sliced Pork' => 'หมูชิ้น',
    'Chili' => 'พริกขี้หนูสด',
    'Red Curry Paste' => 'พริกแกงเผ็ด',
    'Tom Yum Paste' => 'น้ำพริกเผา',
    'Yardlong Bean' => 'ถั่วฝักยาว',
    'Kaffir Lime Leaf' => 'ใบมะกรูด',
    'Lemongrass' => 'ตะไคร้',
    'Galangal' => 'ข่า',
    'Lime Juice' => 'น้ำมะนาว',
    'Dark Soy Sauce' => 'ซีอิ๊วดำ',
    'Cucumber' => 'แตงกวา',
    'Spring Onion' => 'ต้นหอม',
    'MSG' => 'ผงชูรส',
];

foreach ($nameThMap as $name => $th) {
    Ingredient::where('name', $name)->update(['name_th' => $th]);
}
echo "✓ Fixed name_th for 14 ingredients (IDs 31-44)\n";

// 2. Update Food 32 & 33 details to authentic Made to Order dishes
$f32 = Food::find(32);
if ($f32) {
    $f32->update([
        'name' => 'ข้าวผัดหมูใส่ไข่',
        'description' => 'ข้าวผัดหมูชิ้นนุ่มผัดไข่ใส่หอมใหญ่และต้นหอม เสิร์ฟพร้อมแตงกวาและมะนาว',
        'price' => 45.0,
    ]);
    echo "✓ Renamed Food 32 to ข้าวผัดหมูใส่ไข่ (฿45)\n";
}

$f33 = Food::find(33);
if ($f33) {
    $f33->update([
        'name' => 'ผัดคะน้าหมูกรอบราดข้าว',
        'description' => 'หมูกรอบหนังกรอบผัดคะน้าสดซอสหอยนางรมและเต้าเจี้ยว รสจัดจ้านราดข้าวสวย',
        'price' => 50.0,
    ]);
    echo "✓ Renamed Food 33 to ผัดคะน้าหมูกรอบราดข้าว (฿50)\n";
}

// 3. Define complete authentic recipes for all Category 1 Foods
$ings = Ingredient::pluck('id', 'name')->toArray();

$madeToOrderRecipes = [
    // Food 9: ข้าวกะเพราหมูสับไข่ดาว
    9 => [
        'name' => 'สูตรต้นตำรับ ข้าวกะเพราหมูสับไข่ดาว',
        'desc' => 'ข้าวกะเพราหมูสับรสจัดจ้านหอมใบกะเพรา เสิร์ฟพร้อมไข่ดาวกรอบ',
        'items' => [
            ['name' => 'Rice', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Minced Pork', 'qty' => 100.0, 'unit' => 'g'],
            ['name' => 'Egg', 'qty' => 1.0, 'unit' => 'egg'],
            ['name' => 'Basil', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Chili', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Garlic', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Cooking Oil', 'qty' => 15.0, 'unit' => 'ml'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Oyster Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Dark Soy Sauce', 'qty' => 2.0, 'unit' => 'ml'],
            ['name' => 'Sugar', 'qty' => 2.0, 'unit' => 'g'],
            ['name' => 'MSG', 'qty' => 1.0, 'unit' => 'g'],
        ],
    ],
    // Food 10: ข้าวหมูกรอบกระเทียมไข่ดาว
    10 => [
        'name' => 'สูตรต้นตำรับ ข้าวหมูกรอบกระเทียมไข่ดาว',
        'desc' => 'หมูกรอบทอดกระเทียมพริกไทยเสิร์ฟบนข้าวสวย พร้อมไข่ดาวและแตงกวาเคียง',
        'items' => [
            ['name' => 'Rice', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Crispy Pork', 'qty' => 90.0, 'unit' => 'g'],
            ['name' => 'Egg', 'qty' => 1.0, 'unit' => 'egg'],
            ['name' => 'Garlic', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Pepper', 'qty' => 2.0, 'unit' => 'g'],
            ['name' => 'Soy Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Oyster Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Cooking Oil', 'qty' => 15.0, 'unit' => 'ml'],
            ['name' => 'Cucumber', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Sugar', 'qty' => 2.0, 'unit' => 'g'],
        ],
    ],
    // Food 11: ข้าวผัดพริกแกงหมู
    11 => [
        'name' => 'สูตรต้นตำรับ ข้าวผัดพริกแกงหมู',
        'desc' => 'หมูชิ้นผัดพริกแกงเผ็ดใส่ถั่วฝักยาวและใบมะกรูด หอมกลิ่นพริกแกงราดข้าวสวย',
        'items' => [
            ['name' => 'Rice', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Sliced Pork', 'qty' => 90.0, 'unit' => 'g'],
            ['name' => 'Red Curry Paste', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Yardlong Bean', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Kaffir Lime Leaf', 'qty' => 2.0, 'unit' => 'g'],
            ['name' => 'Sweet Pepper', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Sugar', 'qty' => 4.0, 'unit' => 'g'],
            ['name' => 'Cooking Oil', 'qty' => 15.0, 'unit' => 'ml'],
        ],
    ],
    // Food 12: ข้าวผัดต้มยำกุ้ง
    12 => [
        'name' => 'สูตรต้นตำรับ ข้าวผัดต้มยำกุ้ง',
        'desc' => 'ข้าวผัดสมุนไพรเครื่องต้มยำแห้งและกุ้งสด รสชาติเปรี้ยวเผ็ดเข้มข้น',
        'items' => [
            ['name' => 'Rice', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Shrimp', 'qty' => 60.0, 'unit' => 'g'],
            ['name' => 'Egg', 'qty' => 1.0, 'unit' => 'egg'],
            ['name' => 'Tom Yum Paste', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Lemongrass', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Galangal', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Kaffir Lime Leaf', 'qty' => 2.0, 'unit' => 'g'],
            ['name' => 'Lime Juice', 'qty' => 15.0, 'unit' => 'ml'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Cooking Oil', 'qty' => 15.0, 'unit' => 'ml'],
        ],
    ],
    // Food 32: ข้าวผัดหมูใส่ไข่
    32 => [
        'name' => 'สูตรต้นตำรับ ข้าวผัดหมูใส่ไข่',
        'desc' => 'ข้าวผัดหมูชิ้นนุ่มผัดไข่ใส่หอมใหญ่และต้นหอม เสิร์ฟพร้อมแตงกวาและพริกไทย',
        'items' => [
            ['name' => 'Rice', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Sliced Pork', 'qty' => 80.0, 'unit' => 'g'],
            ['name' => 'Egg', 'qty' => 1.0, 'unit' => 'egg'],
            ['name' => 'Garlic', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Onion', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Spring Onion', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Cucumber', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Soy Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Sugar', 'qty' => 2.0, 'unit' => 'g'],
            ['name' => 'Cooking Oil', 'qty' => 15.0, 'unit' => 'ml'],
            ['name' => 'Pepper', 'qty' => 1.0, 'unit' => 'g'],
        ],
    ],
    // Food 33: ผัดคะน้าหมูกรอบราดข้าว
    33 => [
        'name' => 'สูตรต้นตำรับ ผัดคะน้าหมูกรอบราดข้าว',
        'desc' => 'หมูกรอบผัดคะน้าสดซอสหอยนางรมและเต้าเจี้ยว รสจัดจ้านราดข้าวสวย',
        'items' => [
            ['name' => 'Rice', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Crispy Pork', 'qty' => 90.0, 'unit' => 'g'],
            ['name' => 'Chinese Kale', 'qty' => 80.0, 'unit' => 'g'],
            ['name' => 'Garlic', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Chili', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Oyster Sauce', 'qty' => 15.0, 'unit' => 'ml'],
            ['name' => 'Fermented Soybean Paste', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Soy Sauce', 'qty' => 5.0, 'unit' => 'ml'],
            ['name' => 'Sugar', 'qty' => 2.0, 'unit' => 'g'],
            ['name' => 'Cooking Oil', 'qty' => 15.0, 'unit' => 'ml'],
        ],
    ],
];

foreach ($madeToOrderRecipes as $foodId => $rData) {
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

echo "\n=== ALL MADE TO ORDER DISHES UPDATED SUCCESSFULLY ===\n";
