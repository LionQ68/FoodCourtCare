<?php

namespace Database\Seeders;

use App\Models\KitchenStation;
use App\Models\VendorMenu;
use Illuminate\Database\Seeder;

class KitchenStationSeeder extends Seeder
{
    public function run(): void
    {
        $stations = [
            ['name' => 'Grill', 'description' => 'Grill station for grilled or roasted food items'],
            ['name' => 'Rice', 'description' => 'Rice station for rice bowls, fried rice, and stir-fries'],
            ['name' => 'Drink', 'description' => 'Drink station for beverages, tea, and coffee'],
            ['name' => 'Dessert', 'description' => 'Dessert station for sweet treats and ice creams'],
            ['name' => 'Noodle', 'description' => 'Noodle station for noodle soup and stir-fried noodles'],
        ];

        $seededStations = [];
        foreach ($stations as $station) {
            $seededStations[$station['name']] = KitchenStation::query()->firstOrCreate(
                ['name' => $station['name']],
                $station
            );
        }

        $menus = VendorMenu::query()->with('food.category')->get();

        foreach ($menus as $menu) {
            $foodName = mb_strtolower($menu->food?->name ?? '');
            $categoryName = mb_strtolower($menu->food?->category?->name ?? '');

            $assignedStations = [];

            // 1. Drinks
            if (str_contains($foodName, 'ชา') || str_contains($foodName, 'กาแฟ') || str_contains($foodName, 'น้ำ') || str_contains($foodName, 'โซดา') || str_contains($categoryName, 'drink') || str_contains($categoryName, 'beverage') || str_contains($categoryName, 'เครื่องดื่ม')) {
                $assignedStations[] = $seededStations['Drink']->id;
            }

            // 2. Dessert
            if (str_contains($foodName, 'หวาน') || str_contains($foodName, 'เค้ก') || str_contains($foodName, 'ขนม') || str_contains($categoryName, 'dessert') || str_contains($categoryName, 'หวาน')) {
                $assignedStations[] = $seededStations['Dessert']->id;
            }

            // 3. Noodle
            if (str_contains($foodName, 'เส้น') || str_contains($foodName, 'บะหมี่') || str_contains($foodName, 'ก๋วยเตี๋ยว') || str_contains($foodName, 'ผัดไทย')) {
                $assignedStations[] = $seededStations['Noodle']->id;
            }

            // 4. Grill
            if (str_contains($foodName, 'ย่าง') || str_contains($foodName, 'ปิ้ง') || str_contains($foodName, 'ทอด') || str_contains($foodName, 'ไก่ทอด') || str_contains($foodName, 'หมูทอด') || str_contains($foodName, 'ส้มตำ')) {
                $assignedStations[] = $seededStations['Grill']->id;
            }

            // 5. Rice
            if (str_contains($foodName, 'ข้าว') || str_contains($foodName, 'แกง') || str_contains($foodName, 'กะเพรา') || empty($assignedStations)) {
                $assignedStations[] = $seededStations['Rice']->id;
            }

            $menu->kitchenStations()->sync(array_unique($assignedStations));
        }
    }
}
