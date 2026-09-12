<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Food;
use App\Models\Ingredient;
use App\Models\Recipe;
use Illuminate\Contracts\Console\Kernel;

echo "=== Refining All 'อาหารเพื่อสุขภาพ' (Healthy Foods) Foods & Recipes ===\n\n";

$ings = Ingredient::pluck('id', 'name')->toArray();

$healthyRecipes = [
    // Food 1: ข้าวไรซ์เบอร์รี่อกไก่นุ่มพริกไทยดำ
    1 => [
        'name' => 'สูตรคลีน ข้าวไรซ์เบอร์รี่อกไก่นุ่มพริกไทยดำ',
        'desc' => 'อกไก่นุ่มหมักพริกไทยดำ ทานคู่ข้าวไรซ์เบอร์รี่/ข้าวกล้องร้อนๆ และผักนึ่งเพื่อสุขภาพ (บล็อกโคลี่ & แครอท)',
        'items' => [
            ['name' => 'Brown Rice', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Chicken Breast', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Black Pepper Sauce', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Garlic', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Soy Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Oyster Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Olive Oil', 'qty' => 5.0, 'unit' => 'ml'],
            ['name' => 'Broccoli', 'qty' => 40.0, 'unit' => 'g'],
            ['name' => 'Carrot', 'qty' => 30.0, 'unit' => 'g'],
        ],
    ],
    // Food 2: ข้าวปลาดอลลี่นึ่งมะนาว
    2 => [
        'name' => 'สูตรต้นตำรับ ข้าวปลาดอลลี่นึ่งมะนาว (สูตรคลีน)',
        'desc' => 'เนื้อปลาดอลลี่/แซลมอนนึ่งนุ่ม ราดซอสมะนาวพริกสดรสแซ่บแคลอรีต่ำ ทานคู่ข้าวไรซ์เบอร์รี่และผักนึ่ง',
        'items' => [
            ['name' => 'Brown Rice', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Salmon Fillet', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Lime Juice', 'qty' => 20.0, 'unit' => 'ml'],
            ['name' => 'Chili', 'qty' => 8.0, 'unit' => 'g'],
            ['name' => 'Garlic', 'qty' => 10.0, 'unit' => 'g'],
            ['name' => 'Fish Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Broccoli', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Carrot', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Spring Onion', 'qty' => 5.0, 'unit' => 'g'],
        ],
    ],
    // Food 3: สลัดโรลปูอัด / ทูน่า (กล่อง)
    3 => [
        'name' => 'สูตรต้นตำรับ สลัดโรลปูอัดทูน่า (กล่อง)',
        'desc' => 'สลัดโรลแป้งบาง ห่อปูอัด ทูน่า ผักสลัดสด แครอท แตงกวาญี่ปุ่น เสิร์ฟคู่ซอสงาญี่ปุ่น',
        'items' => [
            ['name' => 'Spring Roll Wrapper', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Crab Meat', 'qty' => 50.0, 'unit' => 'g'],
            ['name' => 'Canned Tuna in Water', 'qty' => 50.0, 'unit' => 'g'],
            ['name' => 'Salad Greens', 'qty' => 40.0, 'unit' => 'g'],
            ['name' => 'Carrot', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Japanese Cucumber', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Japanese Sesame Dressing', 'qty' => 30.0, 'unit' => 'g'],
        ],
    ],
    // Food 4: สลัดผักออร์แกนิกไก่อบ
    4 => [
        'name' => 'สูตรต้นตำรับ สลัดผักออร์แกนิกไก่อบ',
        'desc' => 'อกไก่อบนุ่มหั่นชิ้น วางบนผักสลัด แตงกวาญี่ปุ่น มะเขือเทศราชินี ถั่วแระญี่ปุ่น ราดน้ำสลัดบัลซามิก',
        'items' => [
            ['name' => 'Chicken Breast', 'qty' => 120.0, 'unit' => 'g'],
            ['name' => 'Salad Greens', 'qty' => 50.0, 'unit' => 'g'],
            ['name' => 'Japanese Cucumber', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Carrot', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Cherry Tomatoes', 'qty' => 30.0, 'unit' => 'g'],
            ['name' => 'Edamame', 'qty' => 20.0, 'unit' => 'g'],
            ['name' => 'Balsamic Salad Dressing', 'qty' => 30.0, 'unit' => 'ml'],
        ],
    ],
    // Food 5: น้ำพริกอ่องอกไก่ (สูตรคลีน) + ผักนึ่ง
    5 => [
        'name' => 'สูตรต้นตำรับ น้ำพริกอ่องอกไก่ (สูตรคลีน) + ผักนึ่ง',
        'desc' => 'น้ำพริกอ่องอกไก่สับสูตรคลีน รสกลมกล่อมไม่มัน ทานคู่ชุดผักนึ่งสดใหม่ บล็อกโคลี่ แครอท แตงกวา',
        'items' => [
            ['name' => 'Chicken Breast', 'qty' => 100.0, 'unit' => 'g'],
            ['name' => 'Cherry Tomatoes', 'qty' => 60.0, 'unit' => 'g'],
            ['name' => 'Red Curry Paste', 'qty' => 15.0, 'unit' => 'g'],
            ['name' => 'Fish Sauce', 'qty' => 8.0, 'unit' => 'ml'],
            ['name' => 'Palm Sugar', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Broccoli', 'qty' => 40.0, 'unit' => 'g'],
            ['name' => 'Carrot', 'qty' => 40.0, 'unit' => 'g'],
            ['name' => 'Cucumber', 'qty' => 40.0, 'unit' => 'g'],
        ],
    ],
    // Food 6: ข้าวเต้าหู้ผัดเห็ดรวม (มังสวิรัติ)
    6 => [
        'name' => 'สูตรต้นตำรับ ข้าวเต้าหู้ผัดเห็ดรวม (มังสวิรัติ)',
        'desc' => 'เต้าหู้เหลืองผัดเห็ดฟางหอมซอสเจ ผัดน้ำมันมะกอก ทานคู่ข้าวไรซ์เบอร์รี่/ข้าวกล้องร้อนๆ เพื่อสุขภาพ',
        'items' => [
            ['name' => 'Brown Rice', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Egg Tofu', 'qty' => 100.0, 'unit' => 'g'],
            ['name' => 'Straw Mushroom', 'qty' => 60.0, 'unit' => 'g'],
            ['name' => 'Garlic', 'qty' => 5.0, 'unit' => 'g'],
            ['name' => 'Soy Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Oyster Sauce', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Olive Oil', 'qty' => 5.0, 'unit' => 'ml'],
            ['name' => 'Spring Onion', 'qty' => 10.0, 'unit' => 'g'],
        ],
    ],
    // Food 7: สมูทตี้ผลไม้รวมไม่ใส่น้ำตาล
    7 => [
        'name' => 'สูตรต้นตำรับ สมูทตี้ผลไม้รวมไม่ใส่น้ำตาล',
        'desc' => 'สมูทตี้แตงโม มะม่วงสุก และน้ำมะพร้าวสด 100% ปั่นเนื้อเนียน ไม่เติมน้ำตาล หวานธรรมชาติ',
        'items' => [
            ['name' => 'Watermelon', 'qty' => 60.0, 'unit' => 'g'],
            ['name' => 'Fresh Coconut Water', 'qty' => 120.0, 'unit' => 'ml'],
            ['name' => 'Ripe Mango', 'qty' => 50.0, 'unit' => 'g'],
            ['name' => 'Lime Juice', 'qty' => 10.0, 'unit' => 'ml'],
            ['name' => 'Crushed Ice', 'qty' => 150.0, 'unit' => 'g'],
        ],
    ],
    // Food 8: อกไก่ปั่น (สำหรับสายฟิตเนส)
    8 => [
        'name' => 'สูตรต้นตำรับ อกไก่ปั่น (สำหรับสายฟิตเนส)',
        'desc' => 'อกไก่ต้มสุก 150g ปั่นละเอียดผสมนมสดและน้ำมะพร้าวสด ให้โปรตีนสูง 35g+ ทานง่ายไม่คาว',
        'items' => [
            ['name' => 'Chicken Breast', 'qty' => 150.0, 'unit' => 'g'],
            ['name' => 'Milk', 'qty' => 150.0, 'unit' => 'ml'],
            ['name' => 'Fresh Coconut Water', 'qty' => 100.0, 'unit' => 'ml'],
            ['name' => 'Simple Syrup', 'qty' => 10.0, 'unit' => 'ml'],
        ],
    ],
];

foreach ($healthyRecipes as $foodId => $rData) {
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

echo "\n=== ALL HEALTHY FOODS UPDATED SUCCESSFULLY ===\n";
