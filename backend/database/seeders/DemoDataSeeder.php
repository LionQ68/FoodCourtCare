<?php

namespace Database\Seeders;

use App\Models\Allergen;
use App\Models\Category;
use App\Models\Food;
use App\Models\FoodVersion;
use App\Models\Nutrition;
use App\Models\NutritionSource;
use App\Models\Recipe;
use App\Models\TasteTag;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use App\Models\VendorMenuOption;
use App\Models\VendorMenuOptionGroup;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

class DemoDataSeeder extends Seeder
{
    public function run(): void
    {
        $this->command->info('=== DemoDataSeeder: Refreshing menu catalog according to user specifications ===');

        // 1. Taste Tags
        $tastes = [];
        foreach (['เผ็ด', 'หวาน', 'เค็ม', 'จืด', 'เปรี้ยว'] as $t) {
            $slug = Str::slug($t, '-', 'th') ?: Str::random(6);
            $tastes[$t] = TasteTag::where('name', $t)->first() ?? TasteTag::create([
                'name' => $t,
                'slug' => $slug,
            ]);
        }

        // 2. Allergens
        $allergens = [];
        foreach (['Peanut', 'Seafood', 'Milk', 'Egg', 'Wheat', 'Soy', 'Shrimp', 'Fish', 'Shellfish', 'Sesame'] as $a) {
            $slug = Str::slug($a);
            $allergens[$a] = Allergen::where('slug', $slug)->first() ?? Allergen::create([
                'name' => $a,
                'slug' => $slug,
                'description' => $a,
            ]);
        }

        // 3. NutritionSource
        $aiSource = NutritionSource::firstOrCreate(
            ['name' => 'AI Estimate'],
            ['publisher' => 'AI', 'is_active' => true]
        );

        // 4. Categories
        $categoryDefs = [
            'อาหารเพื่อสุขภาพ' => 'healthy-food',
            'อาหารตามสั่ง' => 'made-to-order',
            'ข้าวราดแกง' => 'curry-on-rice',
            'ก๋วยเตี๋ยวและเส้น' => 'noodles',
            'ของทานเล่น' => 'snacks',
            'เครื่องดื่มและของหวาน' => 'drinks-desserts',
        ];

        $cats = [];
        foreach ($categoryDefs as $name => $slug) {
            $cats[$name] = Category::updateOrCreate(
                ['name' => $name],
                [
                    'slug' => $slug,
                    'is_active' => true,
                ]
            );
        }

        // 5. Active Vendors linked to UserSeeder emails
        $vendorDefs = [
            [
                'slug' => 'vendor-owner-list-final-ver8-1',
                'email' => 'vendor01@foodcourtcare.test',
                'name' => 'ร้านกระทะเหล็ก เด็กมอ',
                'desc' => 'อาหารตามสั่งและข้าวจานเดียวรสเด็ด',
                'phone' => '0810000001',
                'building' => 'Food Court Zone A',
                'booth_number' => 'A-1',
                'logo' => 'assets/images/kapow_moo_krob.jpg',
                'is_active' => true,
            ],
            [
                'slug' => 'vendor-owner-list-final-ver8-9',
                'email' => 'vendor02@foodcourtcare.test',
                'name' => 'ร้านอิ่มคุ้ม ข้าวแกงไทย',
                'desc' => 'ข้าวราดแกงและอาหารราดข้าวรสไทยแท้',
                'phone' => '0810000009',
                'building' => 'Food Court Zone A',
                'booth_number' => 'A-2',
                'logo' => 'assets/images/khao_man_gai.jpg',
                'is_active' => true,
            ],
            [
                'slug' => 'vendor-owner-list-final-ver8-2',
                'email' => 'vendor03@foodcourtcare.test',
                'name' => 'ร้านซู้ดเส้น เตี๋ยวรสเด็ด',
                'desc' => 'ก๋วยเตี๋ยวและเมนูเส้นน้ำซุปเข้มข้น',
                'phone' => '0810000002',
                'building' => 'Food Court Zone B',
                'booth_number' => 'B-2',
                'logo' => 'assets/images/tom_yum_goong.jpg',
                'is_active' => true,
            ],
            [
                'slug' => 'vendor-owner-list-final-ver8-4',
                'email' => 'vendor04@foodcourtcare.test',
                'name' => 'ร้านมุมกรุบกรอบ สแน็คบาร์',
                'desc' => 'ของทานเล่น ทอดร้อนๆ และเครื่องดื่มเติมความสดชื่น',
                'phone' => '0810000004',
                'building' => 'Food Court Zone C',
                'booth_number' => 'C-2',
                'logo' => 'assets/images/fried_chicken.jpg',
                'is_active' => true,
            ],
            [
                'slug' => 'vendor-owner-list-final-ver8-11',
                'email' => 'vendor05@foodcourtcare.test',
                'name' => 'ร้านลีนแอนด์กรีน',
                'desc' => 'อาหารเพื่อสุขภาพ แคลอรี่ต่ำ สำหรับคนรักสุขภาพ',
                'phone' => '0810000011',
                'building' => 'Food Court Zone B',
                'booth_number' => 'B-3',
                'logo' => 'assets/images/larb_moo.jpg',
                'is_active' => true,
            ],
        ];

        $activeVendorIds = [];
        foreach ($vendorDefs as $def) {
            $user = User::where('email', $def['email'])->first();
            $userId = $user ? $user->id : null;

            $vendor = Vendor::updateOrCreate(
                ['slug' => $def['slug']],
                [
                    'user_id' => $userId,
                    'name' => $def['name'],
                    'description' => $def['desc'],
                    'logo' => $this->databaseMediaPath($def['logo'], 'vendors'),
                    'phone' => $def['phone'],
                    'building' => $def['building'],
                    'booth_number' => $def['booth_number'],
                    'opens_at' => '08:00',
                    'closes_at' => '20:00',
                    'is_open' => $def['is_active'],
                    'is_active' => $def['is_active'],
                    'rating' => 4.5,
                ]
            );
            if ($def['is_active']) {
                $activeVendorIds[] = $vendor->id;
            }
        }

        // Soft-disable (deactivate) all other legacy vendors
        Vendor::whereNotIn('id', $activeVendorIds)->update([
            'is_active' => false,
            'is_open' => false,
        ]);

        // 6. Menu Catalog (Exactly 31 Items matching user images)
        $menuCatalog = [
            // ── อาหารเพื่อสุขภาพ ──
            [
                'cat' => 'อาหารเพื่อสุขภาพ', 'name' => 'ข้าวไรซ์เบอร์รี่อกไก่นุ่มพริกไทยดำ', 'price' => 50,
                'desc' => 'ข้าวไรซ์เบอร์รี่ร้อนๆ ทานคู่กับอกไก่นุ่มพริกไทยดำสูตรไขมันต่ำ',
                'cal' => 380, 'protein' => 32, 'carbs' => 45, 'fat' => 8, 'sugar' => 3, 'sodium' => 480,
                'cook' => 8, 'tastes' => ['จืด'], 'allergens' => [],
                'image' => 'assets/images/khao_man_gai.jpg',
                'options' => [],
            ],
            [
                'cat' => 'อาหารเพื่อสุขภาพ', 'name' => 'ข้าวปลาดอลลี่นึ่งมะนาว', 'price' => 50,
                'desc' => 'ข้าวกล้องเสิร์ฟพร้อมเนื้อปลาดอลลี่นึ่งมะนาว รสเปรี้ยวเผ็ดกำลังดี',
                'cal' => 320, 'protein' => 24, 'carbs' => 40, 'fat' => 6, 'sugar' => 4, 'sodium' => 620,
                'cook' => 10, 'tastes' => ['เปรี้ยว', 'เผ็ด'], 'allergens' => ['Fish'],
                'image' => 'assets/images/tom_yum_goong.jpg',
                'options' => [],
            ],
            [
                'cat' => 'อาหารเพื่อสุขภาพ', 'name' => 'สลัดโรลปูอัด / ทูน่า (กล่อง)', 'price' => 40,
                'desc' => 'สลัดโรลแป้งบางห่อปูอัดและทูน่ากระป๋องในน้ำแร่ เสิร์ฟพร้อมน้ำสลัดครีมซีฟู้ด',
                'cal' => 260, 'protein' => 12, 'carbs' => 35, 'fat' => 9, 'sugar' => 5, 'sodium' => 540,
                'cook' => 5, 'tastes' => ['เปรี้ยว', 'หวาน'], 'allergens' => ['Egg', 'Seafood', 'Fish'],
                'image' => 'assets/images/som_tam_thai.jpg',
                'options' => [],
            ],
            [
                'cat' => 'อาหารเพื่อสุขภาพ', 'name' => 'สลัดผักออร์แกนิกไก่อบ', 'price' => 45,
                'desc' => 'ผักสลัดออร์แกนิกหลากสี ท็อปด้วยไก่อบเนื้อนุ่ม น้ำสลัดใสงาซีอิ๊วญี่ปุ่น',
                'cal' => 290, 'protein' => 22, 'carbs' => 30, 'fat' => 8, 'sugar' => 4, 'sodium' => 450,
                'cook' => 6, 'tastes' => ['เค็ม', 'หวาน'], 'allergens' => ['Sesame'],
                'image' => 'assets/images/larb_moo.jpg',
                'options' => [],
            ],
            [
                'cat' => 'อาหารเพื่อสุขภาพ', 'name' => 'น้ำพริกอ่องอกไก่ (สูตรคลีน) + ผักนึ่ง', 'price' => 45,
                'desc' => 'น้ำพริกอ่องทำจากอกไก่สับและมะเขือเทศรสชาติกลมกล่อม ทานคู่กับผักนึ่งหลากชนิด',
                'cal' => 240, 'protein' => 18, 'carbs' => 25, 'fat' => 7, 'sugar' => 5, 'sodium' => 580,
                'cook' => 9, 'tastes' => ['เปรี้ยว', 'หวาน', 'เผ็ด'], 'allergens' => [],
                'image' => 'assets/images/larb_moo.jpg',
                'options' => [],
            ],
            [
                'cat' => 'อาหารเพื่อสุขภาพ', 'name' => 'ข้าวเต้าหู้ผัดเห็ดรวม (มังสวิรัติ)', 'price' => 40,
                'desc' => 'ข้าวสวยร้อนๆ เสิร์ฟพร้อมเต้าหู้ขาวและเห็ดออรินจิ เห็ดหอมผัดซอสถั่วเหลืองเจ',
                'cal' => 310, 'protein' => 14, 'carbs' => 48, 'fat' => 9, 'sugar' => 3, 'sodium' => 420,
                'cook' => 7, 'tastes' => ['จืด', 'เค็ม'], 'allergens' => ['Soy'],
                'image' => 'assets/images/pad_thai.jpg',
                'options' => [],
            ],
            [
                'cat' => 'อาหารเพื่อสุขภาพ', 'name' => 'สมูทตี้ผลไม้รวมไม่ใส่น้ำตาล', 'price' => 35,
                'desc' => 'น้ำปั่นผลไม้รวมสดแท้ 100% ปั่นเนื้อละเอียด หวานธรรมชาติไม่เติมไซรัป',
                'cal' => 120, 'protein' => 1, 'carbs' => 28, 'fat' => 0.5, 'sugar' => 18, 'sodium' => 45,
                'cook' => 3, 'tastes' => ['เปรี้ยว', 'หวาน'], 'allergens' => [],
                'image' => 'assets/images/iced_tea.jpg',
                'options' => [],
            ],
            [
                'cat' => 'อาหารเพื่อสุขภาพ', 'name' => 'อกไก่ปั่น (สำหรับสายฟิตเนส)', 'price' => 45,
                'desc' => 'อกไก่ต้มสุกปั่นละเอียดผสมนมเปรี้ยวและผลไม้ ดื่มง่าย ได้โปรตีนเน้นๆ',
                'cal' => 340, 'protein' => 42, 'carbs' => 30, 'fat' => 4, 'sugar' => 12, 'sodium' => 180,
                'cook' => 3, 'tastes' => ['หวาน'], 'allergens' => ['Milk'],
                'image' => 'assets/images/iced_tea.jpg',
                'options' => [],
            ],

            // ── อาหารตามสั่ง ──
            [
                'cat' => 'อาหารตามสั่ง', 'name' => 'ข้าวกะเพราหมูสับไข่ดาว', 'price' => 40,
                'desc' => 'ข้าวสวยร้อนๆ ราดกะเพราหมูสับผัดพริกกระเทียม เสิร์ฟพร้อมไข่ดาวกรอบ',
                'cal' => 520, 'protein' => 22, 'carbs' => 58, 'fat' => 22, 'sugar' => 3, 'sodium' => 820,
                'cook' => 8, 'tastes' => ['เผ็ด', 'เค็ม'], 'allergens' => ['Egg'],
                'image' => 'assets/images/kapow_moo_krob.jpg',
                'options' => [
                    ['group' => 'ระดับความเผ็ด', 'type' => 'single', 'min' => 1, 'max' => 1, 'items' => [
                        ['name' => 'ไม่เผ็ด', 'price' => 0], ['name' => 'เผ็ดน้อย', 'price' => 0],
                        ['name' => 'เผ็ดปกติ', 'price' => 0, 'default' => true], ['name' => 'เผ็ดมาก', 'price' => 0],
                    ]],
                    ['group' => 'ตัวเลือกเพิ่มเติม', 'type' => 'multiple', 'min' => 0, 'max' => 2, 'items' => [
                        ['name' => 'เพิ่มไข่ดาว', 'price' => 10], ['name' => 'ไม่ใส่ผัก', 'price' => 0],
                    ]],
                ],
            ],
            [
                'cat' => 'อาหารตามสั่ง', 'name' => 'ข้าวหมูกรอบกระเทียมไข่ดาว', 'price' => 45,
                'desc' => 'หมูกรอบทอดกระเทียมพริกไทยเสิร์ฟบนข้าวสวย พร้อมไข่ดาวและน้ำจิ้มแจ่ว',
                'cal' => 580, 'protein' => 25, 'carbs' => 55, 'fat' => 28, 'sugar' => 4, 'sodium' => 750,
                'cook' => 10, 'tastes' => ['เค็ม'], 'allergens' => ['Egg'],
                'image' => 'assets/images/kapow_moo_krob.jpg',
                'options' => [
                    ['group' => 'ระดับความเผ็ด', 'type' => 'single', 'min' => 1, 'max' => 1, 'items' => [
                        ['name' => 'ไม่เผ็ด', 'price' => 0], ['name' => 'เผ็ดน้อย', 'price' => 0],
                        ['name' => 'เผ็ดปกติ', 'price' => 0, 'default' => true], ['name' => 'เผ็ดมาก', 'price' => 0],
                    ]],
                    ['group' => 'ตัวเลือกเพิ่มเติม', 'type' => 'multiple', 'min' => 0, 'max' => 2, 'items' => [
                        ['name' => 'เพิ่มไข่ดาว', 'price' => 10], ['name' => 'ไม่ใส่ผัก', 'price' => 0],
                    ]],
                ],
            ],
            [
                'cat' => 'อาหารตามสั่ง', 'name' => 'ข้าวผัดพริกแกงหมู', 'price' => 35,
                'desc' => 'ข้าวราดผัดพริกแกงหมูใส่ถั่วฝักยาว รสชาติจัดจ้านหอมพริกแกงใต้',
                'cal' => 480, 'protein' => 18, 'carbs' => 60, 'fat' => 18, 'sugar' => 3, 'sodium' => 780,
                'cook' => 8, 'tastes' => ['เผ็ด', 'เค็ม'], 'allergens' => [],
                'image' => 'assets/images/kapow_moo_krob.jpg',
                'options' => [],
            ],
            [
                'cat' => 'อาหารตามสั่ง', 'name' => 'ข้าวผัดต้มยำกุ้ง', 'price' => 50,
                'desc' => 'ข้าวผัดสมุนไพรเครื่องต้มยำแห้งและกุ้งสด รสชาติเปรี้ยวเผ็ดเข้มข้น',
                'cal' => 510, 'protein' => 24, 'carbs' => 56, 'fat' => 20, 'sugar' => 4, 'sodium' => 900,
                'cook' => 10, 'tastes' => ['เผ็ด', 'เปรี้ยว'], 'allergens' => ['Seafood', 'Shrimp'],
                'image' => 'assets/images/tom_yum_goong.jpg',
                'options' => [],
            ],

            // ── ข้าวราดแกง ──
            [
                'cat' => 'ข้าวราดแกง', 'name' => 'ข้าวราดแกง 1 อย่าง', 'price' => 30,
                'desc' => 'เลือกราดกับข้าวสูตรโบราณที่คุณชื่นชอบ 1 อย่าง',
                'cal' => 420, 'protein' => 14, 'carbs' => 55, 'fat' => 16, 'sugar' => 3, 'sodium' => 680,
                'cook' => 2, 'tastes' => ['จืด', 'เค็ม'], 'allergens' => [],
                'image' => 'assets/images/khao_man_gai.jpg',
                'options' => [],
            ],
            [
                'cat' => 'ข้าวราดแกง', 'name' => 'ข้าวราดแกง 2 อย่าง', 'price' => 35,
                'desc' => 'เลือกราดกับข้าวรสเด็ดที่คุณชื่นชอบจุใจ 2 อย่าง',
                'cal' => 540, 'protein' => 18, 'carbs' => 62, 'fat' => 22, 'sugar' => 4, 'sodium' => 890,
                'cook' => 2, 'tastes' => ['เผ็ด', 'เค็ม'], 'allergens' => [],
                'image' => 'assets/images/khao_man_gai.jpg',
                'options' => [],
            ],
            [
                'cat' => 'ข้าวราดแกง', 'name' => 'พะแนงหมู (กับข้าว)', 'price' => 40,
                'desc' => 'พะแนงหมูเนื้อนุ่ม แกงกะทิข้นหอมใบมะกรูดและพริกชี้ฟ้า',
                'cal' => 380, 'protein' => 16, 'carbs' => 12, 'fat' => 28, 'sugar' => 6, 'sodium' => 920,
                'cook' => 3, 'tastes' => ['หวาน', 'เค็ม', 'เผ็ด'], 'allergens' => ['Milk'],
                'image' => 'assets/images/larb_moo.jpg',
                'options' => [],
            ],
            [
                'cat' => 'ข้าวราดแกง', 'name' => 'แกงฮังเล (กับข้าว)', 'price' => 40,
                'desc' => 'แกงฮังเลหมูสามชั้นเปื่อยยุ่ย รสเปรี้ยวเค็มหวาน กลมกล่อมเข้าเนื้อ',
                'cal' => 410, 'protein' => 15, 'carbs' => 10, 'fat' => 34, 'sugar' => 5, 'sodium' => 880,
                'cook' => 4, 'tastes' => ['หวาน', 'เค็ม', 'เปรี้ยว'], 'allergens' => [],
                'image' => 'assets/images/larb_moo.jpg',
                'options' => [],
            ],

            // ── ก๋วยเตี๋ยวและเส้น ──
            [
                'cat' => 'ก๋วยเตี๋ยวและเส้น', 'name' => 'ก๋วยเตี๋ยวหมูน้ำตก', 'price' => 35,
                'desc' => 'ก๋วยเตี๋ยวน้ำตกสูตรโบราณน้ำซุปเข้มข้น พร้อมหมูชิ้นและลูกชิ้นแป้งน้อย',
                'cal' => 410, 'protein' => 18, 'carbs' => 45, 'fat' => 12, 'sugar' => 4, 'sodium' => 1280,
                'cook' => 5, 'tastes' => ['เค็ม', 'เผ็ด'], 'allergens' => [],
                'image' => 'assets/images/tom_yum_goong.jpg',
                'options' => [
                    ['group' => 'ประเภทเส้น', 'type' => 'single', 'min' => 1, 'max' => 1, 'items' => [
                        ['name' => 'เส้นเล็ก', 'price' => 0, 'default' => true], ['name' => 'บะหมี่', 'price' => 0],
                        ['name' => 'วุ้นเส้น', 'price' => 0],
                    ]],
                ],
            ],
            [
                'cat' => 'ก๋วยเตี๋ยวและเส้น', 'name' => 'ก๋วยเตี๋ยวต้มยำทะเล', 'price' => 45,
                'desc' => 'ก๋วยเตี๋ยวต้มยำน้ำข้นครบรสเปรี้ยวเผ็ดมัน ท็อปด้วยกุ้งและปลาหมึกสด',
                'cal' => 460, 'protein' => 22, 'carbs' => 52, 'fat' => 13, 'sugar' => 9, 'sodium' => 1390,
                'cook' => 6, 'tastes' => ['เผ็ด', 'เปรี้ยว', 'หวาน'], 'allergens' => ['Seafood', 'Shrimp'],
                'image' => 'assets/images/tom_yum_goong.jpg',
                'options' => [],
            ],
            [
                'cat' => 'ก๋วยเตี๋ยวและเส้น', 'name' => 'บะหมี่เกี๊ยวหมูแดง', 'price' => 40,
                'desc' => 'บะหมี่ไข่โฮมเมด หมูแดงย่างหอมน้ำผึ้ง ทานคู่กับเกี๊ยวหมูคำโต',
                'cal' => 510, 'protein' => 24, 'carbs' => 58, 'fat' => 15, 'sugar' => 4, 'sodium' => 1150,
                'cook' => 5, 'tastes' => ['หวาน', 'จืด'], 'allergens' => ['Wheat'],
                'image' => 'assets/images/tom_yum_goong.jpg',
                'options' => [],
            ],
            [
                'cat' => 'ก๋วยเตี๋ยวและเส้น', 'name' => 'ผัดไทยห่อไข่', 'price' => 40,
                'desc' => 'เส้นจันท์เหนียวนุ่มผัดน้ำซอสมะขามสูตรเฉพาะ ห่อไข่บางสีทองเสิร์ฟร้อนๆ',
                'cal' => 580, 'protein' => 19, 'carbs' => 72, 'fat' => 21, 'sugar' => 14, 'sodium' => 980,
                'cook' => 7, 'tastes' => ['หวาน', 'เปรี้ยว'], 'allergens' => ['Egg', 'Peanut', 'Shrimp'],
                'image' => 'assets/images/pad_thai.jpg',
                'options' => [],
            ],
            [
                'cat' => 'ก๋วยเตี๋ยวและเส้น', 'name' => 'ข้าวซอยไก่', 'price' => 45,
                'desc' => 'ข้าวซอยไก่รสเข้มข้นแบบเชียงใหม่ เส้นข้าวซอยเหนียวนุ่ม น่องไก่ตุ๋นจนเปื่อย',
                'cal' => 540, 'protein' => 25, 'carbs' => 56, 'fat' => 24, 'sugar' => 6, 'sodium' => 1120,
                'cook' => 8, 'tastes' => ['เผ็ด', 'หวาน', 'เค็ม'], 'allergens' => ['Milk'],
                'image' => 'assets/images/khao_man_gai.jpg',
                'options' => [],
            ],
            [
                'cat' => 'ก๋วยเตี๋ยวและเส้น', 'name' => 'ข้าวซอยเนื้อ', 'price' => 50,
                'desc' => 'ข้าวซอยเนื้อน่องลายตุ๋นกะทิหอมเครื่องแกง โรยหน้าด้วยหมี่กรอบกรุบกรอบ',
                'cal' => 580, 'protein' => 28, 'carbs' => 54, 'fat' => 28, 'sugar' => 5, 'sodium' => 1180,
                'cook' => 9, 'tastes' => ['เผ็ด', 'หวาน', 'เค็ม'], 'allergens' => ['Milk'],
                'image' => 'assets/images/khao_man_gai.jpg',
                'options' => [],
            ],
            [
                'cat' => 'ก๋วยเตี๋ยวและเส้น', 'name' => 'ขนมจีนน้ำเงี้ยว', 'price' => 35,
                'desc' => 'ขนมจีนราดน้ำเงี้ยวเชียงราย ใส่กระดูกหมูอ่อน ดอกงิ้วแห้ง และเลือดหมูก้อนพอดีคำ',
                'cal' => 380, 'protein' => 16, 'carbs' => 44, 'fat' => 15, 'sugar' => 3, 'sodium' => 1240,
                'cook' => 5, 'tastes' => ['เผ็ด', 'เค็ม', 'เปรี้ยว'], 'allergens' => [],
                'image' => 'assets/images/som_tam_thai.jpg',
                'options' => [],
            ],

            // ── ของทานเล่น ──
            [
                'cat' => 'ของทานเล่น', 'name' => 'ลูกชิ้นทอด (ไม้ละ)', 'price' => 10,
                'desc' => 'ลูกชิ้นหมูและเอ็นทอดกรอบ รสชาติกลมกล่อม ราดน้ำจิ้มมะขามหวานเปรี้ยวเผ็ด',
                'cal' => 115, 'protein' => 6, 'carbs' => 7, 'fat' => 7, 'sugar' => 1, 'sodium' => 350,
                'cook' => 4, 'tastes' => ['หวาน', 'เผ็ด'], 'allergens' => [],
                'image' => 'assets/images/fried_chicken.jpg',
                'options' => [],
            ],
            [
                'cat' => 'ของทานเล่น', 'name' => 'ไก่ทอดสไตล์หาดใหญ่ (ชิ้น)', 'price' => 25,
                'desc' => 'ไก่ทอดหมักเครื่องเทศรากผักชี กระเทียม พริกไทย โรยหอมเจียวกรอบกรุบ',
                'cal' => 350, 'protein' => 23, 'carbs' => 10, 'fat' => 24, 'sugar' => 1, 'sodium' => 650,
                'cook' => 6, 'tastes' => ['เค็ม', 'จืด'], 'allergens' => [],
                'image' => 'assets/images/fried_chicken.jpg',
                'options' => [],
            ],
            [
                'cat' => 'ของทานเล่น', 'name' => 'เฟรนช์ฟรายส์ชีส', 'price' => 35,
                'desc' => 'มันฝรั่งทอดร้อนๆ กรอบนอกนุ่มใน ราดชีสซอสเข้มข้นรสเค็มมันกลมกล่อม',
                'cal' => 400, 'protein' => 5, 'carbs' => 45, 'fat' => 22, 'sugar' => 4, 'sodium' => 600,
                'cook' => 5, 'tastes' => ['เค็ม', 'หวาน'], 'allergens' => ['Milk'],
                'image' => 'assets/images/fried_chicken.jpg',
                'options' => [],
            ],
            [
                'cat' => 'ของทานเล่น', 'name' => 'เซ็ตข้าวเหนียว น้ำพริกหนุ่ม ไส้อั่ว', 'price' => 50,
                'desc' => 'ข้าวเหนียวนุ่ม ทานคู่กับน้ำพริกหนุ่มเผ็ดกำลังดีและไส้อั่วสมุนไพรเชียงใหม่',
                'cal' => 500, 'protein' => 13, 'carbs' => 57, 'fat' => 24, 'sugar' => 3, 'sodium' => 850,
                'cook' => 7, 'tastes' => ['เผ็ด', 'เค็ม'], 'allergens' => [],
                'image' => 'assets/images/larb_moo.jpg',
                'options' => [],
            ],

            // ── เครื่องดื่มและของหวาน ──
            [
                'cat' => 'เครื่องดื่มและของหวาน', 'name' => 'ชาไทยเย็น / ชาเขียวเย็น', 'price' => 25,
                'desc' => 'ชาเย็นปั่นสูตรดั้งเดิมชงสดใหม่ รสหอมชาแท้และนมข้นหวานมัน',
                'cal' => 180, 'protein' => 2, 'carbs' => 32, 'fat' => 5, 'sugar' => 26, 'sodium' => 80,
                'cook' => 3, 'tastes' => ['หวาน'], 'allergens' => ['Milk'],
                'image' => 'assets/images/iced_tea.jpg',
                'options' => [],
            ],
            [
                'cat' => 'เครื่องดื่มและของหวาน', 'name' => 'น้ำผลไม้ปั่นรวมมิตร', 'price' => 35,
                'desc' => 'น้ำปั่นจากส้ม สับปะรด แตงโม แอปเปิ้ล ปั่นสดเติมพลังความกระปรี้กระเปร่า',
                'cal' => 140, 'protein' => 1, 'carbs' => 34, 'fat' => 0.5, 'sugar' => 28, 'sodium' => 25,
                'cook' => 3, 'tastes' => ['เปรี้ยว', 'หวาน'], 'allergens' => [],
                'image' => 'assets/images/iced_tea.jpg',
                'options' => [],
            ],
            [
                'cat' => 'เครื่องดื่มและของหวาน', 'name' => 'กาแฟลาเต้เย็น', 'price' => 35,
                'desc' => 'เอสเพรสโซสกัดสดผสมนมสดและน้ำเชื่อมเล็กน้อย เสิร์ฟเย็น',
                'cal' => 136, 'protein' => 5, 'carbs' => 16, 'fat' => 6, 'sugar' => 16, 'sodium' => 68,
                'cook' => 4, 'tastes' => ['จืด', 'หวาน'], 'allergens' => ['Milk'],
                'image' => 'assets/images/iced_tea.jpg',
                'options' => [],
            ],
            [
                'cat' => 'เครื่องดื่มและของหวาน', 'name' => 'น้ำแข็งใส (เลือก 3 ท็อปปิ้ง)', 'price' => 20,
                'desc' => 'น้ำแข็งไสโบราณราดน้ำแดงนมข้นหวาน ท็อปปิ้งด้วยเฉาก๊วย ข้าวโพด และลูกชิด',
                'cal' => 220, 'protein' => 1, 'carbs' => 52, 'fat' => 1, 'sugar' => 44, 'sodium' => 35,
                'cook' => 3, 'tastes' => ['หวาน'], 'allergens' => [],
                'image' => 'assets/images/iced_tea.jpg',
                'options' => [],
            ],
        ];

        // ── Vendor assignment map ──
        $vendorAssignments = [
            'อาหารตามสั่ง' => 'vendor-owner-list-final-ver8-1',
            'ข้าวราดแกง' => 'vendor-owner-list-final-ver8-9',
            'ก๋วยเตี๋ยวและเส้น' => 'vendor-owner-list-final-ver8-2',
            'ของทานเล่น' => 'vendor-owner-list-final-ver8-4',
            'เครื่องดื่มและของหวาน' => 'vendor-owner-list-final-ver8-4',
            'อาหารเพื่อสุขภาพ' => 'vendor-owner-list-final-ver8-11',
        ];

        // 7. Seed foods + vendor_menus + options
        $stats = ['categories' => count($cats), 'foods' => 0, 'vendor_menus' => 0, 'options' => 0, 'recipes' => 0, 'images' => 0];
        $activeMenuIds = [];

        foreach ($menuCatalog as $item) {
            $cat = $cats[$item['cat']];
            $slug = Str::slug($item['name'], '-', 'th') ?: 'food-'.Str::random(8);

            // Food
            $food = Food::updateOrCreate(
                ['name' => $item['name']],
                [
                    'category_id' => $cat->id,
                    'slug' => $slug,
                    'description' => $item['desc'],
                    'default_image' => $this->databaseMediaPath($item['image'], 'menus'),
                ]
            );
            $stats['foods']++;

            // Nutrition
            $nutrition = Nutrition::create([
                'calories' => $item['cal'],
                'protein' => $item['protein'],
                'carbs' => $item['carbs'],
                'fat' => $item['fat'],
                'sugar' => $item['sugar'],
                'sodium' => $item['sodium'],
            ]);

            FoodVersion::updateOrCreate(
                ['food_id' => $food->id, 'is_active' => true],
                [
                    'nutrition_id' => $nutrition->id,
                    'nutrition_source_id' => $aiSource->id,
                    'version' => 1,
                    'description' => 'Demo v1',
                    'effective_at' => now(),
                ]
            );

            // Taste Tags
            $food->tasteTags()->sync(
                collect($item['tastes'])->map(fn ($t) => $tastes[$t]->id)->toArray()
            );

            // Allergens
            if (! empty($item['allergens'])) {
                $food->allergens()->sync(
                    collect($item['allergens'])->map(fn ($a) => $allergens[$a]->id)->toArray()
                );
            } else {
                $food->allergens()->sync([]);
            }

            // Vendor Menus — assign to matched vendor
            $vendorSlug = $vendorAssignments[$item['cat']];
            $vendor = Vendor::where('slug', $vendorSlug)->first();
            if ($vendor) {
                $vendorMenu = VendorMenu::updateOrCreate(
                    ['vendor_id' => $vendor->id, 'food_id' => $food->id],
                    [
                        'price' => $item['price'],
                        'cook_time_minutes' => $item['cook'],
                        'is_available' => true,
                        'is_recommended' => true,
                        'image' => $food->default_image,
                        'stock' => 100,
                        'daily_limit' => 80,
                    ]
                );
                $activeMenuIds[] = $vendorMenu->id;
                $stats['vendor_menus']++;

                // Menu Options
                $vendorMenu->optionGroups()->delete();
                if (! empty($item['options'])) {
                    foreach ($item['options'] as $gIdx => $group) {
                        $optGroup = VendorMenuOptionGroup::create([
                            'vendor_menu_id' => $vendorMenu->id,
                            'name' => $group['group'],
                            'selection_type' => $group['type'],
                            'minimum' => $group['min'],
                            'maximum' => $group['max'],
                            'sort_order' => $gIdx,
                        ]);

                        foreach ($group['items'] as $oIdx => $opt) {
                            VendorMenuOption::create([
                                'option_group_id' => $optGroup->id,
                                'name' => $opt['name'],
                                'price_adjustment' => $opt['price'],
                                'is_default' => $opt['default'] ?? false,
                                'sort_order' => $oIdx,
                            ]);
                            $stats['options']++;
                        }
                    }
                }
            }
        }

        // Clean up old VendorMenus
        VendorMenu::whereNotIn('id', $activeMenuIds)->delete();
        VendorMenuOptionGroup::whereNotIn('vendor_menu_id', $activeMenuIds)->delete();

        // 9. Simple recipes for key dishes
        $recipeDefs = [
            'ข้าวกะเพราหมูสับไข่ดาว' => 'สูตรกะเพราหมูสับ ผัดกับพริก กระเทียม น้ำมันหอย ซีอิ๊วดำ น้ำตาล ใบกะเพราสด',
            'ก๋วยเตี๋ยวหมูน้ำตก' => 'เส้นเล็กน้ำตก ใส่ตับ เลือด น้ำต้มกระดูกหอมน้ำตก',
            'ผัดไทยห่อไข่' => 'เส้นจันท์ผัดซอสมะขาม ห่อไข่บาง',
            'ข้าวซอยไก่' => 'เครื่องแกงข้าวซอยผัดใส่กะทิและน่องไก่ เสิร์ฟพร้อมบะหมี่ทอดกรอบ',
            'ข้าวไรซ์เบอร์รี่อกไก่นุ่มพริกไทยดำ' => 'อกไก่ต้มสมุนไพรพริกไทยดำ ทานคู่กับข้าวไรซ์เบอร์รี่',
        ];

        Recipe::query()->update(['is_active' => false]);

        foreach ($recipeDefs as $foodName => $recipeDesc) {
            $food = Food::where('name', $foodName)->first();
            if (! $food) {
                continue;
            }

            Recipe::updateOrCreate(
                ['food_id' => $food->id],
                [
                    'name' => "สูตร{$foodName}",
                    'description' => $recipeDesc,
                    'version' => 1,
                    'is_active' => true,
                ]
            );
            $stats['recipes']++;
        }

        $this->command->info("✅ Categories: {$stats['categories']}");
        $this->command->info("✅ Foods:      {$stats['foods']}");
        $this->command->info("✅ VendorMenus: {$stats['vendor_menus']}");
        $this->command->info("✅ MenuOptions: {$stats['options']}");
        $this->command->info("✅ Recipes:      {$stats['recipes']}");
    }

    private function databaseMediaPath(string $legacyPath, string $directory): string
    {
        return 'media/'.$directory.'/'.basename(str_replace('\\', '/', $legacyPath));
    }
}
