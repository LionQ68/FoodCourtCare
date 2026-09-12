<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class MasterDataRefactorSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        DB::beginTransaction();

        try {
            // ==========================================
            // 1. จัดการตาราง Vendors (ร้านค้า)
            // ==========================================
            $this->command->info('Refactoring Vendors...');

            $activeVendorIds = [10, 11, 13, 17, 18, 20];

            // เปิดการใช้งานเฉพาะ 6 ร้านเป้าหมาย
            DB::table('vendors')
                ->whereIn('id', $activeVendorIds)
                ->update(['is_active' => 1]);

            // ซ่อนร้านอื่นๆ ทั้งหมด (is_active = 0)
            DB::table('vendors')
                ->whereNotIn('id', $activeVendorIds)
                ->update(['is_active' => 0]);

            $this->command->info('Vendors refactored successfully.');

            // ==========================================
            // 2. จัดการตาราง Categories (หมวดหมู่อาหาร)
            // ==========================================
            $this->command->info('Refactoring Categories...');

            $targetCategories = [
                1 => ['name' => 'อาหารตามสั่ง', 'slug' => 'made-to-order'],
                6 => ['name' => 'อาหารเหนือ', 'slug' => 'northern-food'],
                9 => ['name' => 'ข้าวราดแกง', 'slug' => 'curry-on-rice'],
                10 => ['name' => 'ก๋วยเตี๋ยวและเส้น', 'slug' => 'noodles'],
                12 => ['name' => 'ของทานเล่น', 'slug' => 'snacks'],
                13 => ['name' => 'เครื่องดื่มและของหวาน', 'slug' => 'drinks-desserts'],
                14 => ['name' => 'อาหารเพื่อสุขภาพ', 'slug' => 'healthy-food'],
            ];

            $activeCategoryIds = array_keys($targetCategories);

            // อัปเดตข้อมูลหมวดหมู่เป้าหมายให้มี Slug ตรงตาม Requirement และตั้งเป็น Active
            foreach ($targetCategories as $id => $data) {
                DB::table('categories')
                    ->where('id', $id)
                    ->update([
                        'name' => $data['name'], // เผื่อชื่อสะกดผิด จะได้แก้ให้เป๊ะ
                        'slug' => $data['slug'],
                        'is_active' => 1,
                        'updated_at' => now(),
                    ]);
            }

            // ซ่อนหมวดหมู่อื่นๆ ทั้งหมด
            DB::table('categories')
                ->whereNotIn('id', $activeCategoryIds)
                ->update(['is_active' => 0]);

            $this->command->info('Categories refactored successfully.');

            // ==========================================
            // (TODO) 3. การจัดการ Foods และ Vendor Menus
            // ==========================================
            // ตรงนี้เว้นไว้สำหรับเขียนสคริปต์ Merge เมนูอาหารที่ซ้ำซ้อน
            // เนื่องจากตาราง nutritions ไม่มี food_id ต้องตรวจสอบความสัมพันธ์ให้ชัวร์ก่อนเขียนเพิ่ม

            DB::commit();
            $this->command->info('Master Data Refactoring completed successfully!');

        } catch (\Exception $e) {
            DB::rollBack();
            Log::error('MasterDataRefactorSeeder Error: '.$e->getMessage());
            $this->command->error('Error occurred: '.$e->getMessage());
            $this->command->error('Transaction rolled back.');
        }
    }
}
