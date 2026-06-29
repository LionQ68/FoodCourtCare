<?php

namespace Database\Factories;

use App\Models\Category;
use App\Models\Vendor;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

class MenuFactory extends Factory
{
    public function definition(): array
    {
        $name = fake()->randomElement([
            'ข้าวกะเพราไก่',
            'ข้าวผัดหมู',
            'ข้าวมันไก่',
            'ผัดซีอิ๊วหมู',
            'ก๋วยเตี๋ยวต้มยำ',
            'ส้มตำไทย',
            'ยำวุ้นเส้น',
            'สลัดอกไก่',
            'ชาไทยเย็น',
            'บัวลอยน้ำขิง',
        ]) . ' ' . fake()->unique()->numberBetween(1, 999);

        return [
            'vendor_id' => Vendor::factory(),
            'category_id' => Category::factory(),
            'name' => $name,
            'slug' => 'menu-' . Str::lower(Str::random(8)),
            'description' => fake()->randomElement([
                'ปรุงสดใหม่ เสิร์ฟร้อน เหมาะสำหรับมื้อกลางวัน',
                'สูตรฟู้ดคอร์ตยอดนิยม รสชาติเข้มข้น',
                'เลือกวัตถุดิบคุณภาพและควบคุมปริมาณโซเดียม',
            ]),
            'image' => fake()->optional(0.45)->imageUrl(640, 480, 'food', true),
            'price' => fake()->randomFloat(2, 35, 160),
            'cook_time_minutes' => fake()->numberBetween(5, 25),
            'is_recommended' => fake()->boolean(35),
            'is_available' => fake()->boolean(92),
        ];
    }
}
