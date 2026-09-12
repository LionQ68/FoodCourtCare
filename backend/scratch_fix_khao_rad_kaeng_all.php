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

echo "=== Refining All 'ข้าวราดแกง' (Rice with Curry / Dishes) Foods & Recipes ===\n\n";

$ings = Ingredient::pluck('id', 'name')->toArray();

// Create or Update Food 34 & Food 35 for Category 9 if not present
$f34 = Food::firstOrCreate(
    ['name' => 'แกงเขียวหวานไก่ (กับข้าว)'],
    [
        'vendor_id' => null,
        'category_id' => 9,
        'slug' => 'gang-kiew-wan-gai-'.Str::random(5),
        'description' => 'แกงเขียวหวานไก่เนื้อนุ่ม เข้มข้นกะทิสดหอมพริกแกงใต้และมะเขือเปราะ',
        'price' => 40.0,
        'calories' => 360,
        'protein' => 20,
        'carbs' => 14,
        'fat' => 24,
        'sugar' => 5,
        'sodium' => 850,
        'cooking_time' => 3,
        'tastes' => json_encode(['เผ็ด', 'เค็ม', 'หวาน']),
        'allergens' => json_encode([]),
        'image' => 'assets/images/larb_moo.jpg',
        'is_active' => true,
    ]
);
echo "✓ Verified Food ID {$f34->id}: {$f34->name}\n";

$f35 = Food::firstOrCreate(
    ['name' => 'มัสมั่นไก่ (กับข้าว)'],
    [
        'vendor_id' => null,
        'category_id' => 9,
        'slug' => 'massaman-gai-'.Str::random(5),
        'description' => 'แกงมัสมั่นไก่เนื้อนุ่ม เข้มข้นเครื่องเทศ มะพร้าว มันฝรั่งและถั่วลิสงคั่ว',
        'price' => 45.0,
        'calories' => 420,
        'protein' => 24,
        'carbs' => 22,
        'fat' => 26,
        'sugar' => 8,
        'sodium' => 880,
        'cooking_time' => 3,
        'tastes' => json_encode(['หวาน', 'เค็ม', 'เผ็ด']),
        'allergens' => json_encode(['Peanut']),
        'image' => 'assets/images/larb_moo.jpg',
        'is_active' => true,
    ]
);
echo "✓ Verified Food ID {$f35->id}: {$f35->name}\n";

$khaoRadKaengRecipes = [
    // Food 13: ข้าวราดแกง 1 อย่าง
    13 => [
        'name' => 'สูตรต้นตำรับ ข้าวราดแกง 1 อย่าง (ราดพะแนงหมู)',
        'desc' => 'ข้าวสวยร้อนๆ ราดพะแนงหมูเนื้อนุ่มแกงกะทิข้นหอมพริกแกงพะแนง',
        'items' => [
            ['name' => 'Rice', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Sliced Pork', 'qty' => 70.0, 'unit' => 'g'],
            ['name' => 'Coconut Milk', 'qty' => 50.0, 'unit' => 'ml'],
            ['name' => 'Panang Curry Paste', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Kaffir Lime Leaf', 'qty' => 2.0, 'unit' => 'g'],
            ['name' => 'Sweet Pepper', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Palm Sugar', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Fish Sauce', 'qty' => 5.0, 'unit' => 'ml'],
        ],
    ],
    // Food 14: ข้าวราดแกง 2 อย่าง
    14 => [
        'name' => 'สูตรต้นตำรับ ข้าวราดแกง 2 อย่าง (ราดพะแนงหมู + แกงเขียวหวานไก่)',
        'desc' => 'ข้าวสวยร้อนๆ ราดแกงรสเด็ด 2 อย่าง ทานคู่พะแนงหมูและแกงเขียวหวานไก่',
        'items' => [
            ['name' => 'Rice', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Sliced Pork', 'qty' => 50.0, 'unit' => 'g'],
            ['name' => 'Chicken Thigh', 'qty' => 50.0, 'unit' => 'g'],
            ['name' => 'Coconut Milk', 'qty' => 60.0, 'unit' => 'ml'],
            ['name' => 'Panang Curry Paste', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Green Curry Paste', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Thai Eggplant', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Kaffir Lime Leaf', 'qty' => 2.0, 'unit' => 'g'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Palm Sugar', 'qty' => 8.0, 'unit' => 'g'],
        ],
    ],
    // Food 15: พะแนงหมู (กับข้าว)
    15 => [
        'name' => 'สูตรต้นตำรับ พะแนงหมู (กับข้าว)',
        'desc' => 'พะแนงหมูเนื้อนุ่ม แกงกะทิข้นหอมใบมะกรูดและพริกชี้ฟ้า',
        'items' => [
            ['name' => 'Sliced Pork', 'qty' => 120.0, 'unit' => 'g'],
            ['name' => 'Coconut Milk', 'qty' => 100.0, 'unit' => 'ml'],
            ['name' => 'Panang Curry Paste', 'qty' => 25.0, 'unit' => 'g'],
            ['name' => 'Palm Sugar', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Kaffir Lime Leaf', 'qty' => 2.0, 'unit' => 'g'],
            ['name' => 'Sweet Pepper', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Cooking Oil', 'qty' => 10.0, 'unit' => 'ml'],
        ],
    ],
    // Food 16: แกงฮังเล (กับข้าว)
    16 => [
        'name' => 'สูตรต้นตำรับ แกงฮังเล (กับข้าว)',
        'desc' => 'แกงฮังเลหมูสามชั้นและซี่โครงหมูเปื่อยนุ่ม รสเข้มข้นหอมขิงและถั่วลิสง',
        'items' => [
            ['name' => 'Pork Belly', 'qty' => 80.0, 'unit' => 'g'],
            ['name' => 'Pork Ribs', 'qty' => 80.0, 'unit' => 'g'],
            ['name' => 'Hung Lay Curry Paste', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Tamarind Paste', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Palm Sugar', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Pickled Garlic', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Ginger', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Peanuts', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Soy Sauce', 'qty' => 10.0, 'unit' => 'ml'],
        ],
    ],
    // Food 34: แกงเขียวหวานไก่ (กับข้าว)
    $f34->id => [
        'name' => 'สูตรต้นตำรับ แกงเขียวหวานไก่ (กับข้าว)',
        'desc' => 'แกงเขียวหวานไก่เนื้อนุ่ม เข้มข้นกะทิสดหอมพริกแกงใต้และมะเขือเปราะ',
        'items' => [
            ['name' => 'Chicken Thigh', 'qty' => 120.0, 'unit' => 'g'],
            ['name' => 'Green Curry Paste', 'qty' => 25.0, 'unit' => 'g'],
            ['name' => 'Coconut Milk', 'qty' => 100.0, 'unit' => 'ml'],
            ['name' => 'Thai Eggplant', 'qty' => 60.0, 'unit' => 'g'],
            ['name' => 'Kaffir Lime Leaf', 'qty' => 2.0, 'unit' => 'g'],
            ['name' => 'Sweet Pepper', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Palm Sugar', 'qty' => 8.0, 'unit' => 'g'],
            ['name' => 'Cooking Oil', 'qty' => 10.0, 'unit' => 'ml'],
        ],
    ],
    // Food 35: มัสมั่นไก่ (กับข้าว)
    $f35->id => [
        'name' => 'สูตรต้นตำรับ มัสมั่นไก่ (กับข้าว)',
        'desc' => 'แกงมัสมั่นไก่เนื้อนุ่ม เข้มข้นเครื่องเทศ มะพร้าว มันฝรั่งและถั่วลิสงคั่ว',
        'items' => [
            ['name' => 'Chicken Thigh', 'qty' => 140.0, 'unit' => 'g'],
            ['name' => 'Massaman Curry Paste', 'qty' => 25.0, 'unit' => 'g'],
            ['name' => 'Coconut Milk', 'qty' => 100.0, 'unit' => 'ml'],
            ['name' => 'Potato', 'qty' => 80.0, 'unit' => 'g'],
            ['name' => 'Onion', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Peanuts', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Tamarind Paste', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Palm Sugar', 'qty' => 12.0, 'unit' => 'g'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
        ],
    ],
];

foreach ($khaoRadKaengRecipes as $foodId => $rData) {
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

echo "\n=== ALL RICE WITH CURRY DISHES UPDATED SUCCESSFULLY ===\n";
