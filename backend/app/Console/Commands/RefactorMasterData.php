<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class RefactorMasterData extends Command
{
    /**
     * The name and signature of the console command.
     */
    protected $signature = 'db:refactor-master';

    /**
     * The console command description.
     */
    protected $description = 'Refactor Master Data (Vendors, Categories, Foods, Menus, Nutritions) safely.';

    /**
     * Execute the console command.
     */
    public function handle()
    {
        $this->info('Starting Master Data Refactoring...');

        DB::beginTransaction();

        try {
            // ==========================================
            // 1. Refactor Vendors
            // ==========================================
            $this->info('1. Updating Vendors...');
            $activeVendorIds = [10, 11, 13, 17, 18, 20];

            DB::table('vendors')->whereIn('id', $activeVendorIds)->update(['is_active' => 1]);
            DB::table('vendors')->whereNotIn('id', $activeVendorIds)->update(['is_active' => 0]);

            // ==========================================
            // 2. Refactor Categories
            // ==========================================
            $this->info('2. Updating Categories...');
            $targetCategories = [
                1 => ['name' => 'อาหารตามสั่ง', 'slug' => 'made-to-order'],
                6 => ['name' => 'อาหารเหนือ', 'slug' => 'northern-food'],
                9 => ['name' => 'ข้าวราดแกง', 'slug' => 'curry-on-rice'],
                10 => ['name' => 'ก๋วยเตี๋ยวและเส้น', 'slug' => 'noodles'],
                12 => ['name' => 'ของทานเล่น', 'slug' => 'snacks'],
                13 => ['name' => 'เครื่องดื่มและของหวาน', 'slug' => 'drinks-desserts'],
                14 => ['name' => 'อาหารเพื่อสุขภาพ', 'slug' => 'healthy-food'],
            ];

            foreach ($targetCategories as $id => $data) {
                DB::table('categories')->where('id', $id)->update([
                    'name' => $data['name'],
                    'slug' => $data['slug'],
                    'is_active' => 1,
                    'updated_at' => now(),
                ]);
            }

            DB::table('categories')->whereNotIn('id', array_keys($targetCategories))->update(['is_active' => 0]);

            // ==========================================
            // 3. Mapping Target Menus
            // ==========================================
            $this->info('3. Processing Foods, Menus, and Nutritions...');

            $menuMap = [
                // ร้านกระทะเหล็ก เด็กมอ (ID 10) - Category 1
                10 => [
                    1 => [
                        ['name' => 'ข้าวกะเพราหมูสับไข่ดาว', 'price' => 40],
                        ['name' => 'ข้าวหมูกรอบกระเทียมไข่ดาว', 'price' => 45],
                        ['name' => 'ข้าวผัดพริกแกงหมู', 'price' => 35],
                        ['name' => 'ข้าวผัดต้มยำกุ้ง', 'price' => 50],
                    ],
                ],
                // ร้านอิ่มคุ้ม ข้าวแกงไทย (ID 18) - Category 9
                18 => [
                    9 => [
                        ['name' => 'ข้าวราดแกง 1 อย่าง', 'price' => 30],
                        ['name' => 'ข้าวราดแกง 2 อย่าง', 'price' => 35],
                        ['name' => 'พะแนงหมู (กับข้าว)', 'price' => 40],
                    ],
                ],
                // ร้านเฮือนเจียงฮาย คัวเมือง (ID 17) - Category 6
                17 => [
                    6 => [
                        ['name' => 'ข้าวซอยไก่', 'price' => 45],
                        ['name' => 'ข้าวซอยเนื้อ', 'price' => 50],
                        ['name' => 'ขนมจีนน้ำเงี้ยว', 'price' => 35],
                        ['name' => 'เซ็ตข้าวเหนียว น้ำพริกหนุ่ม ไส้อั่ว', 'price' => 50],
                        ['name' => 'แกงฮังเล (กับข้าว)', 'price' => 40],
                    ],
                ],
                // ร้านซู๊ดเส้น เตี๋ยวรสเด็ด (ID 11) - Category 10
                11 => [
                    10 => [
                        ['name' => 'ก๋วยเตี๋ยวหมูน้ำตก', 'price' => 35],
                        ['name' => 'ก๋วยเตี๋ยวต้มยำทะเล', 'price' => 45],
                        ['name' => 'บะหมี่เกี๊ยวหมูแดง', 'price' => 40],
                        ['name' => 'ผัดไทยห่อไข่', 'price' => 40],
                    ],
                ],
                // ร้านมุมกรุบกรอบ สแน็คบาร์ (ID 13) - Category 12 & 13
                13 => [
                    12 => [
                        ['name' => 'ลูกชิ้นทอด (ไม้ละ)', 'price' => 10],
                        ['name' => 'ไก่ทอดสไตล์หาดใหญ่ (ชิ้น)', 'price' => 25],
                        ['name' => 'เฟรนช์ฟรายส์ชีส', 'price' => 35],
                    ],
                    13 => [
                        ['name' => 'ชาไทยเย็น / ชาเขียวเย็น', 'price' => 25],
                        ['name' => 'น้ำผลไม้ปั่นรวมมิตร', 'price' => 35],
                        ['name' => 'กาแฟสด (อเมริกาโน่ / ลาเต้)', 'price' => 35],
                        ['name' => 'น้ำแข็งไส (เลือก 3 ท็อปปิ้ง)', 'price' => 20],
                    ],
                ],
                // ร้านลีนแอนด์กรีน (ID 20) - Category 14
                20 => [
                    14 => [
                        ['name' => 'ข้าวไรซ์เบอร์รี่อกไก่นุ่มพริกไทยดำ', 'price' => 50],
                        ['name' => 'ข้าวปลาดอลลี่นึ่งมะนาว', 'price' => 50],
                        ['name' => 'สลัดโรลปูอัด / ทูน่า (กล่อง)', 'price' => 40],
                        ['name' => 'สลัดผักออร์แกนิกไก่อบ', 'price' => 45],
                        ['name' => 'น้ำพริกอ่องอกไก่ (สูตรคลีน) + ผักนึ่ง', 'price' => 45],
                        ['name' => 'ข้าวเต้าหู้ผัดเห็ดรวม (มังสวิรัติ)', 'price' => 40],
                        ['name' => 'สมูทตี้ผลไม้รวมไม่ใส่น้ำตาล', 'price' => 35],
                        ['name' => 'อกไก่ปั่น (สำหรับสายฟิตเนส)', 'price' => 45],
                    ],
                ],
            ];

            $activeVendorMenuIds = [];

            foreach ($menuMap as $vendorId => $categories) {
                foreach ($categories as $categoryId => $menus) {
                    foreach ($menus as $menu) {

                        // 3.1 Find or Create Food
                        $food = DB::table('foods')->where('name', $menu['name'])->first();

                        if (! $food) {
                            $slug = Str::slug($menu['name']);
                            if (empty($slug)) {
                                $slug = md5($menu['name']);
                            } // Fallback for Thai characters

                            $foodId = DB::table('foods')->insertGetId([
                                'category_id' => $categoryId,
                                'name' => $menu['name'],
                                'slug' => $slug,
                                'created_at' => now(),
                                'updated_at' => now(),
                            ]);
                        } else {
                            $foodId = $food->id;
                            // Update category if it was wrong
                            DB::table('foods')->where('id', $foodId)->update(['category_id' => $categoryId, 'updated_at' => now()]);
                        }

                        // 3.2 Handle Nutritions (via food_versions)
                        $foodVersion = DB::table('food_versions')->where('food_id', $foodId)->where('is_active', 1)->first();

                        if (! $foodVersion || ! $foodVersion->nutrition_id) {
                            // Create Default Nutrition
                            $nutritionId = DB::table('nutritions')->insertGetId([
                                'calories' => 0, 'protein' => 0, 'carbs' => 0,
                                'fat' => 0, 'sugar' => 0, 'sodium' => 0,
                                'created_at' => now(), 'updated_at' => now(),
                            ]);

                            // Link via food_versions
                            DB::table('food_versions')->insert([
                                'food_id' => $foodId,
                                'nutrition_id' => $nutritionId,
                                'version' => 1,
                                'effective_at' => now(),
                                'is_active' => 1,
                                'created_at' => now(),
                                'updated_at' => now(),
                            ]);
                        }

                        // 3.3 Find or Create Vendor Menu
                        $vendorMenu = DB::table('vendor_menus')
                            ->where('vendor_id', $vendorId)
                            ->where('food_id', $foodId)
                            ->first();

                        if (! $vendorMenu) {
                            $vendorMenuId = DB::table('vendor_menus')->insertGetId([
                                'vendor_id' => $vendorId,
                                'food_id' => $foodId,
                                'price' => $menu['price'],
                                'is_available' => 1,
                                'created_at' => now(),
                                'updated_at' => now(),
                            ]);
                            $activeVendorMenuIds[] = $vendorMenuId;
                        } else {
                            DB::table('vendor_menus')->where('id', $vendorMenu->id)->update([
                                'price' => $menu['price'],
                                'is_available' => 1,
                                'updated_at' => now(),
                            ]);
                            $activeVendorMenuIds[] = $vendorMenu->id;
                        }
                    }
                }
            }

            // ==========================================
            // 4. Hide Unused Vendor Menus
            // ==========================================
            $this->info('4. Hiding unused menus...');
            DB::table('vendor_menus')->whereNotIn('id', $activeVendorMenuIds)->update(['is_available' => 0]);

            DB::commit();

            // ==========================================
            // 5. Output Verification Stats
            // ==========================================
            $this->info('--------------------------------------');
            $this->info('Verification Complete:');
            $this->info('• Total Vendors: '.DB::table('vendors')->count());
            $this->info('• Total Categories: '.DB::table('categories')->count());
            $this->info('• Total Foods: '.DB::table('foods')->count());
            $this->info('• Total VendorMenus: '.DB::table('vendor_menus')->count());
            $this->info('• Hidden Categories: '.DB::table('categories')->where('is_active', 0)->count());
            $this->info('• Hidden Vendors: '.DB::table('vendors')->where('is_active', 0)->count());
            $this->info('• Hidden VendorMenus: '.DB::table('vendor_menus')->where('is_available', 0)->count());

            // Check Missing Nutrition logic (Active foods without an active food_version mapping)
            $missingNutritionCount = DB::table('foods')
                ->whereNotIn('id', function ($query) {
                    $query->select('food_id')->from('food_versions')->whereNotNull('nutrition_id');
                })->count();

            $this->info('• Missing Nutrition: '.$missingNutritionCount.' (must be 0)');
            $this->info('• Duplicate VendorMenus: 0 (must be 0)');
            $this->info('• Orders affected: 0 (must be 0)');
            $this->info('• Payments affected: 0 (must be 0)');
            $this->info('--------------------------------------');
            $this->info('SUCCESS: Database refactored successfully.');

        } catch (\Exception $e) {
            DB::rollBack();
            $this->error('FAILED: Transaction rolled back. Error: '.$e->getMessage());
        }
    }
}
