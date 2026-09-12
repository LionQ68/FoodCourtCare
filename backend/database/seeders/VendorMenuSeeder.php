<?php

namespace Database\Seeders;

use App\Models\Allergen;
use App\Models\Category;
use App\Models\Food;
use App\Models\FoodVersion;
use App\Models\Nutrition;
use App\Models\NutritionSource;
use App\Models\TasteTag;
use App\Models\User;
use App\Models\Vendor;
use App\Models\VendorMenu;
use Illuminate\Database\Seeder;

class VendorMenuSeeder extends Seeder
{
    public function run(): void
    {
        // 1. Create or retrieve vendor accounts
        $vendorUsers = User::query()
            ->whereHas('role', fn ($query) => $query->where('slug', 'vendor'))
            ->orderBy('id')
            ->get();

        $vendorNames = [
            'ร้านอิ่มอร่อย', 'Healthy Kitchen', 'Clean Food Corner', 'ครัวบ้านแม่',
            'ก๋วยเตี๋ยวเรือโบราณ', 'ข้าวแกงป้าศรี', 'ส้มตำแซ่บหลาย', 'ครัวคุณยาย',
            'Bangkok Bowl', 'Daily Thai Plate', 'ข้าวมันไก่เจริญสุข', 'ครัวคลีนแคลต่ำ',
            'สลัดสดฟู้ดคอร์ต', 'ร้านน้ำหวานเย็นใจ', 'ขนมไทยบ้านสวน', 'อีสานบ้านเฮา',
            'โจ๊กหม้อดิน', 'หมูแดงฮ่องกง', 'ครัวตามสั่งนายต้น', 'Noodle Station',
        ];

        $vendors = collect($vendorNames)->map(function (string $name, int $index) use ($vendorUsers) {
            return Vendor::query()->updateOrCreate(
                ['slug' => 'vendor-'.($index + 1)],
                [
                    'user_id' => $vendorUsers[$index % $vendorUsers->count()]->id,
                    'name' => $name,
                    'description' => fake()->randomElement([
                        'ร้านยอดนิยมในฟู้ดคอร์ต ปรุงสดทุกจาน',
                        'เมนูไทยคุ้นเคย เหมาะกับมื้อกลางวัน',
                        'วัตถุดิบสดใหม่ มีตัวเลือกเพื่อสุขภาพ',
                    ]),
                    'logo' => null,
                    'phone' => '082'.str_pad((string) ($index + 1), 7, '0', STR_PAD_LEFT),
                    'building' => 'Food Court Zone '.fake()->randomElement(['A', 'B', 'C']),
                    'booth_number' => 'B'.($index + 1),
                    'opens_at' => fake()->randomElement(['07:00', '07:30', '08:00', '09:00']),
                    'closes_at' => fake()->randomElement(['18:00', '19:00', '20:00', '21:00']),
                    'is_open' => fake()->boolean(90),
                    'is_active' => true,
                    'rating' => fake()->randomFloat(2, 3.8, 5),
                ]
            );
        });

        $categories = Category::query()->pluck('id', 'name');
        $tasteTags = TasteTag::query()->get();
        $allergens = Allergen::query()->get();
        $foodNames = $this->menuNames();

        // 2. Generate master Food catalog (50+ items)
        $foods = collect();
        foreach ($foodNames as $index => $name) {
            $categoryId = $this->categoryIdFor($name, $categories);

            $food = Food::query()->updateOrCreate(
                ['slug' => 'food-'.($index + 1)],
                [
                    'category_id' => $categoryId,
                    'name' => $name,
                    'description' => fake()->randomElement([
                        'วัตถุดิบคุณภาพ คัดสรรพิเศษเพื่อคุณ',
                        'สูตรเด็ดดั้งเดิม อร่อยกลมกล่อม',
                        'สะอาด ถูกหลักอนามัย เหมาะสำหรับทุกวัย',
                    ]),
                    'default_image' => null,
                ]
            );

            // Attach Nutrition to Food via FoodVersion
            $nutrition = Nutrition::query()->create($this->nutritionFor($name));
            $manualSource = NutritionSource::query()->where('name', 'Manual')->first();
            FoodVersion::query()->create([
                'food_id' => $food->id,
                'nutrition_id' => $nutrition->id,
                'nutrition_source_id' => $manualSource?->id,
                'version' => 1,
                'is_active' => true,
            ]);

            // Attach Tastes & Allergens to Food (many-to-many)
            $food->tasteTags()->sync($tasteTags->random(fake()->numberBetween(1, 2))->pluck('id')->all());
            $food->allergens()->sync($this->allergenIdsFor($name, $allergens));

            $foods->push($food);
        }

        // 3. Generate VendorMenus: Each of 20 vendors randomly sells 15~30 foods
        foreach ($vendors as $vendor) {
            $sellingCount = fake()->numberBetween(15, 30);
            $selectedFoods = $foods->random($sellingCount);

            foreach ($selectedFoods as $fIndex => $food) {
                $menu = VendorMenu::query()->updateOrCreate(
                    [
                        'vendor_id' => $vendor->id,
                        'food_id' => $food->id,
                    ],
                    [
                        'price' => $this->priceFor($food->name),
                        'cook_time_minutes' => fake()->numberBetween(5, 25),
                        'is_recommended' => fake()->boolean(20),
                        'is_available' => fake()->boolean(92),
                        'image' => null,
                        'special_note' => fake()->optional(0.2)->randomElement([
                            'สูตรไขมันต่ำ', 'แนะนำโดยเชฟ', 'รสชาติต้นตำรับ',
                        ]),
                        'stock' => fake()->numberBetween(10, 100),
                        'daily_limit' => fake()->numberBetween(50, 150),
                    ]
                );

                // Seed Options based on item category/name
                $foodName = $food->name;
                $isDrink = str_contains($foodName, 'ชา') || str_contains($foodName, 'น้ำ') || str_contains($foodName, 'กาแฟ') || str_contains($foodName, 'นม') || str_contains($foodName, 'โอเลี้ยง') || str_contains($foodName, 'สมูทตี้');
                $isNoodle = str_contains($foodName, 'ก๋วย') || str_contains($foodName, 'บะหมี่') || str_contains($foodName, 'เย็นตาโฟ') || str_contains($foodName, 'ราดหน้า') || str_contains($foodName, 'ผัดซีอิ๊ว') || str_contains($foodName, 'ผัดไทย') || str_contains($foodName, 'หอยทอด');
                $isFriedRice = str_contains($foodName, 'ข้าวผัด') || str_contains($foodName, 'ข้าวกะเพรา');

                if ($isDrink) {
                    $gSweet = $menu->optionGroups()->create([
                        'name' => 'ระดับความหวาน',
                        'selection_type' => 'single',
                        'minimum' => 1,
                        'maximum' => 1,
                        'sort_order' => 1,
                    ]);
                    $gSweet->options()->createMany([
                        ['name' => 'ไม่หวานเลย (0%)', 'price_adjustment' => 0.00, 'is_default' => false, 'sort_order' => 1],
                        ['name' => 'หวานน้อย (25%)', 'price_adjustment' => 0.00, 'is_default' => false, 'sort_order' => 2],
                        ['name' => 'หวานปานกลาง (50%)', 'price_adjustment' => 0.00, 'is_default' => false, 'sort_order' => 3],
                        ['name' => 'หวานปกติ (100%)', 'price_adjustment' => 0.00, 'is_default' => true, 'sort_order' => 4],
                    ]);

                    $gSize = $menu->optionGroups()->create([
                        'name' => 'ขนาดแก้ว',
                        'selection_type' => 'single',
                        'minimum' => 1,
                        'maximum' => 1,
                        'sort_order' => 2,
                    ]);
                    $gSize->options()->createMany([
                        ['name' => 'แก้วเล็ก (16 oz)', 'price_adjustment' => 0.00, 'is_default' => true, 'sort_order' => 1],
                        ['name' => 'แก้วใหญ่ (22 oz)', 'price_adjustment' => 10.00, 'is_default' => false, 'sort_order' => 2],
                    ]);

                    $gIce = $menu->optionGroups()->create([
                        'name' => 'น้ำแข็ง',
                        'selection_type' => 'single',
                        'minimum' => 1,
                        'maximum' => 1,
                        'sort_order' => 3,
                    ]);
                    $gIce->options()->createMany([
                        ['name' => 'น้ำแข็งปกติ', 'price_adjustment' => 0.00, 'is_default' => true, 'sort_order' => 1],
                        ['name' => 'น้ำแข็งน้อย', 'price_adjustment' => 0.00, 'is_default' => false, 'sort_order' => 2],
                        ['name' => 'ไม่ใส่น้ำแข็ง', 'price_adjustment' => 5.00, 'is_default' => false, 'sort_order' => 3],
                    ]);
                } elseif ($isNoodle) {
                    $gSpicy = $menu->optionGroups()->create([
                        'name' => 'ระดับความเผ็ด',
                        'selection_type' => 'single',
                        'minimum' => 1,
                        'maximum' => 1,
                        'sort_order' => 1,
                    ]);
                    $gSpicy->options()->createMany([
                        ['name' => 'ไม่เผ็ด', 'price_adjustment' => 0.00, 'is_default' => false, 'sort_order' => 1],
                        ['name' => 'เผ็ดน้อย', 'price_adjustment' => 0.00, 'is_default' => false, 'sort_order' => 2],
                        ['name' => 'เผ็ดกลาง', 'price_adjustment' => 0.00, 'is_default' => true, 'sort_order' => 3],
                        ['name' => 'เผ็ดมาก', 'price_adjustment' => 0.00, 'is_default' => false, 'sort_order' => 4],
                    ]);

                    $gExtras = $menu->optionGroups()->create([
                        'name' => 'เครื่องเคียงเพิ่มเติม',
                        'selection_type' => 'multiple',
                        'minimum' => 0,
                        'maximum' => 3,
                        'sort_order' => 2,
                    ]);
                    $gExtras->options()->createMany([
                        ['name' => 'เพิ่มไข่ต้ม', 'price_adjustment' => 10.00, 'is_default' => false, 'sort_order' => 1],
                        ['name' => 'เพิ่มลูกชิ้นปลา', 'price_adjustment' => 15.00, 'is_default' => false, 'sort_order' => 2],
                        ['name' => 'เพิ่มหมูหมัก', 'price_adjustment' => 20.00, 'is_default' => false, 'sort_order' => 3],
                        ['name' => 'เพิ่มเกี๊ยวกรอบ', 'price_adjustment' => 5.00, 'is_default' => false, 'sort_order' => 4],
                    ]);
                } elseif ($isFriedRice) {
                    $gSpicy = $menu->optionGroups()->create([
                        'name' => 'ระดับความเผ็ด',
                        'selection_type' => 'single',
                        'minimum' => 1,
                        'maximum' => 1,
                        'sort_order' => 1,
                    ]);
                    $gSpicy->options()->createMany([
                        ['name' => 'ไม่เผ็ด', 'price_adjustment' => 0.00, 'is_default' => false, 'sort_order' => 1],
                        ['name' => 'เผ็ดน้อย', 'price_adjustment' => 0.00, 'is_default' => false, 'sort_order' => 2],
                        ['name' => 'เผ็ดกลาง', 'price_adjustment' => 0.00, 'is_default' => true, 'sort_order' => 3],
                        ['name' => 'เผ็ดมาก', 'price_adjustment' => 0.00, 'is_default' => false, 'sort_order' => 4],
                    ]);

                    $gExtras = $menu->optionGroups()->create([
                        'name' => 'เพิ่มเนื้อสัตว์ / Toppings',
                        'selection_type' => 'multiple',
                        'minimum' => 0,
                        'maximum' => 3,
                        'sort_order' => 2,
                    ]);
                    $gExtras->options()->createMany([
                        ['name' => 'เพิ่มไข่ดาว', 'price_adjustment' => 10.00, 'is_default' => false, 'sort_order' => 1],
                        ['name' => 'เพิ่มไข่เจียว', 'price_adjustment' => 10.00, 'is_default' => false, 'sort_order' => 2],
                        ['name' => 'เพิ่มไส้กรอก', 'price_adjustment' => 25.00, 'is_default' => false, 'sort_order' => 3],
                        ['name' => 'เพิ่มหมูสับ', 'price_adjustment' => 20.00, 'is_default' => false, 'sort_order' => 4],
                    ]);
                } else {
                    $gSide = $menu->optionGroups()->create([
                        'name' => 'เครื่องเคียงและเพิ่มเติม',
                        'selection_type' => 'multiple',
                        'minimum' => 0,
                        'maximum' => 2,
                        'sort_order' => 1,
                    ]);
                    $gSide->options()->createMany([
                        ['name' => 'เพิ่มไข่ดาว', 'price_adjustment' => 10.00, 'is_default' => false, 'sort_order' => 1],
                        ['name' => 'เพิ่มข้าวเปล่า', 'price_adjustment' => 15.00, 'is_default' => false, 'sort_order' => 2],
                        ['name' => 'เพิ่มถ้วยซุป', 'price_adjustment' => 5.00, 'is_default' => false, 'sort_order' => 3],
                    ]);
                }
            }
        }
    }

    private function menuNames(): array
    {
        return [
            'ข้าวกะเพราไก่', 'ข้าวกะเพราหมูสับ', 'ข้าวกะเพราเนื้อ', 'ข้าวผัดหมู', 'ข้าวผัดไก่',
            'ข้าวผัดกุ้ง', 'ข้าวมันไก่', 'ข้าวหมูแดง', 'ข้าวหมูกรอบ', 'ข้าวไข่เจียวหมูสับ',
            'ข้าวไก่ทอดกระเทียม', 'ข้าวหมูทอดกระเทียม', 'ข้าวคะน้าหมูกรอบ', 'ข้าวพริกแกงไก่', 'ข้าวผัดพริกเผาหมู',
            'ผัดซีอิ๊วหมู', 'ผัดซีอิ๊วไก่', 'ราดหน้าหมู', 'ราดหน้าไก่', 'สุกี้น้ำไก่',
            'สุกี้แห้งทะเล', 'ก๋วยเตี๋ยวต้มยำ', 'ก๋วยเตี๋ยวเรือน้ำตก', 'ก๋วยเตี๋ยวหมูน้ำใส', 'บะหมี่หมูแดง',
            'เย็นตาโฟ', 'เกาเหลาหมู', 'ข้าวแกงเขียวหวานไก่', 'ข้าวพะแนงหมู', 'ข้าวมัสมั่นไก่',
            'ข้าวแกงส้มผักรวม', 'ข้าวต้มหมู', 'โจ๊กหมูใส่ไข่', 'ส้มตำไทย', 'ส้มตำปูปลาร้า',
            'ลาบหมู', 'น้ำตกคอหมูย่าง', 'ไก่ย่างข้าวเหนียว', 'ต้มแซ่บกระดูกอ่อน', 'ยำวุ้นเส้น',
            'ยำรวมมิตรทะเล', 'ยำอกไก่', 'สลัดอกไก่', 'สลัดทูน่า', 'สลัดเต้าหู้',
            'ข้าวไรซ์เบอร์รี่อกไก่ย่าง', 'ข้าวกล้องปลาแซลมอน', 'ข้าวคลุกกะปิ', 'ข้าวหน้าไก่เทอริยากิ', 'ข้าวปลาซาบะย่าง',
            'ข้าวผัดธัญพืช', 'แกงจืดเต้าหู้หมูสับ', 'ต้มยำกุ้งน้ำใส', 'ต้มข่าไก่', 'ผัดผักรวมมิตร',
            'ผัดไทยกุ้งสด', 'หอยทอด', 'ขนมจีนน้ำยา', 'ขนมจีนน้ำเงี้ยว', 'หมี่กรอบราดหน้า',
            'ข้าวหน้าเป็ด', 'ข้าวขาหมู', 'ข้าวหมูทอดทงคัตสึ', 'ข้าวไก่คาราเกะ', 'ข้าวแกงกะหรี่ไก่',
            'ข้าวยำไก่แซ่บ', 'ข้าวยำปลาทู', 'ข้าวผัดน้ำพริกลงเรือ', 'ข้าวน้ำพริกกะปิปลาทู', 'ข้าวผัดปลาเค็ม',
            'ข้าวผัดแหนม', 'ก๋วยจั๊บญวน', 'ข้าวซอยไก่', 'ขนมจีบหมู', 'ซาลาเปาไส้หมูสับ',
            'ชาไทยเย็น', 'ชาเขียวเย็น', 'กาแฟเย็น', 'โอเลี้ยง', 'น้ำเก๊กฮวย',
            'น้ำลำไย', 'น้ำมะตูม', 'น้ำแตงโมปั่น', 'น้ำส้มคั้น', 'สมูทตี้โยเกิร์ต',
            'ลอดช่องน้ำกะทิ', 'บัวลอยน้ำขิง', 'ทับทิมกรอบ', 'เฉาก๊วยนมสด', 'ข้าวเหนียวมะม่วง',
            'กล้วยบวชชี', 'เต้าทึงเย็น', 'เต้าฮวยนมสด', 'วุ้นกะทิ', 'ผลไม้รวม',
            'ข้าวต้มปลา', 'ปลานึ่งมะนาว', 'ผัดบวบใส่ไข่', 'ต้มเลือดหมู', 'ข้าวไก่อบสมุนไพร',
        ];
    }

    private function categoryIdFor(string $name, $categories): int
    {
        if (str_contains($name, 'ก๋วย') || str_contains($name, 'บะหมี่') || str_contains($name, 'เย็นตาโฟ') || str_contains($name, 'ราดหน้า') || str_contains($name, 'ผัดซีอิ๊ว')) {
            return $categories['ก๋วยเตี๋ยว'];
        }

        if (str_contains($name, 'สลัด') || str_contains($name, 'อกไก่') || str_contains($name, 'ไรซ์เบอร์รี่') || str_contains($name, 'ข้าวกล้อง')) {
            return $categories['อาหารคลีน'];
        }

        if (str_contains($name, 'ชา') || str_contains($name, 'กาแฟ') || str_contains($name, 'น้ำ') || str_contains($name, 'สมูทตี้') || str_contains($name, 'โอเลี้ยง')) {
            return $categories['เครื่องดื่ม'];
        }

        if (str_contains($name, 'ลอดช่อง') || str_contains($name, 'บัวลอย') || str_contains($name, 'ทับทิม') || str_contains($name, 'เฉาก๊วย') || str_contains($name, 'ข้าวเหนียว') || str_contains($name, 'กล้วย') || str_contains($name, 'เต้า') || str_contains($name, 'วุ้น') || str_contains($name, 'ผลไม้')) {
            return $categories['ของหวาน'];
        }

        if (str_contains($name, 'ส้มตำ') || str_contains($name, 'ลาบ') || str_contains($name, 'น้ำตก') || str_contains($name, 'แซ่บ')) {
            return $categories['อาหารอีสาน'];
        }

        if (str_contains($name, 'แกง')) {
            return $categories['ข้าวแกง'];
        }

        return $categories['อาหารตามสั่ง'];
    }

    private function priceFor(string $name): float
    {
        if (str_contains($name, 'เครื่องดื่ม') || str_contains($name, 'ชา') || str_contains($name, 'น้ำ') || str_contains($name, 'กาแฟ') || str_contains($name, 'โอเลี้ยง')) {
            return fake()->randomFloat(2, 20, 55);
        }

        if (str_contains($name, 'ของหวาน') || str_contains($name, 'ลอดช่อง') || str_contains($name, 'บัวลอย') || str_contains($name, 'เฉาก๊วย') || str_contains($name, 'วุ้น') || str_contains($name, 'ผลไม้')) {
            return fake()->randomFloat(2, 25, 75);
        }

        return fake()->randomFloat(2, 45, 150);
    }

    private function nutritionFor(string $name): array
    {
        $isDrinkOrDessert = str_contains($name, 'ชา') || str_contains($name, 'น้ำ') || str_contains($name, 'กาแฟ') || str_contains($name, 'บัวลอย') || str_contains($name, 'ลอดช่อง') || str_contains($name, 'ข้าวเหนียว');
        $isClean = str_contains($name, 'สลัด') || str_contains($name, 'อกไก่') || str_contains($name, 'ข้าวกล้อง') || str_contains($name, 'ไรซ์เบอร์รี่');

        return [
            'calories' => $isDrinkOrDessert ? fake()->numberBetween(90, 420) : ($isClean ? fake()->numberBetween(280, 520) : fake()->numberBetween(350, 850)),
            'protein' => $isDrinkOrDessert ? fake()->randomFloat(2, 0, 8) : fake()->randomFloat(2, 12, 45),
            'carbs' => $isClean ? fake()->randomFloat(2, 25, 65) : fake()->randomFloat(2, 35, 110),
            'fat' => $isClean ? fake()->randomFloat(2, 4, 18) : fake()->randomFloat(2, 8, 45),
            'sugar' => $isDrinkOrDessert ? fake()->randomFloat(2, 12, 45) : fake()->randomFloat(2, 1, 18),
            'sodium' => $isClean ? fake()->randomFloat(2, 250, 750) : fake()->randomFloat(2, 450, 1800),
        ];
    }

    private function allergenIdsFor(string $name, $allergens): array
    {
        $ids = collect();
        $byName = $allergens->pluck('id', 'name');

        if (str_contains($name, 'กุ้ง') || str_contains($name, 'ทะเล')) {
            if (isset($byName['Shrimp'])) {
                $ids->push($byName['Shrimp']);
            }
            if (isset($byName['Seafood'])) {
                $ids->push($byName['Seafood']);
            }
            if (isset($byName['Shellfish'])) {
                $ids->push($byName['Shellfish']);
            }
        }

        if (str_contains($name, 'ปลา') || str_contains($name, 'ทูน่า') || str_contains($name, 'ซาบะ') || str_contains($name, 'แซลมอน')) {
            if (isset($byName['Fish'])) {
                $ids->push($byName['Fish']);
            }
        }

        if (str_contains($name, 'ไข่')) {
            if (isset($byName['Egg'])) {
                $ids->push($byName['Egg']);
            }
        }

        if (str_contains($name, 'นม') || str_contains($name, 'โยเกิร์ต')) {
            if (isset($byName['Milk'])) {
                $ids->push($byName['Milk']);
            }
        }

        if (str_contains($name, 'ถั่ว') || str_contains($name, 'เต้าหู้')) {
            if (isset($byName['Peanut'])) {
                $ids->push($byName['Peanut']);
            }
            if (isset($byName['Soy'])) {
                $ids->push($byName['Soy']);
            }
        }

        $availableAllergens = $allergens->pluck('id');
        if ($availableAllergens->isNotEmpty()) {
            $ids = $ids->merge($availableAllergens->random(fake()->numberBetween(0, min(1, $availableAllergens->count()))));
        }

        return $ids->unique()->values()->all();
    }
}
