<?php

namespace Database\Factories;

use App\Models\Food;
use App\Models\Vendor;
use App\Models\VendorMenu;
use Illuminate\Database\Eloquent\Factories\Factory;

class VendorMenuFactory extends Factory
{
    protected $model = VendorMenu::class;

    public function definition(): array
    {
        return [
            'vendor_id' => Vendor::factory(),
            'food_id' => Food::factory(),
            'price' => fake()->randomFloat(2, 35, 160),
            'cook_time_minutes' => fake()->numberBetween(5, 25),
            'is_available' => fake()->boolean(92),
            'is_recommended' => fake()->boolean(20),
            'image' => null,
            'special_note' => fake()->optional(0.3)->randomElement([
                'ไม่ใส่ผงชูรส', 'รสจัดจ้าน', 'มื้อสุขภาพ', 'เสิร์ฟพร้อมน้ำซุป',
            ]),
            'stock' => fake()->numberBetween(10, 100),
            'daily_limit' => fake()->numberBetween(50, 150),
        ];
    }
}
