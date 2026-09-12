<?php

namespace Database\Factories;

use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

class VendorFactory extends Factory
{
    public function definition(): array
    {
        $name = fake()->randomElement([
            'ร้านอิ่มอร่อย',
            'Healthy Kitchen',
            'Clean Food Corner',
            'ครัวบ้านแม่',
            'ก๋วยเตี๋ยวเรือโบราณ',
            'ข้าวแกงป้าศรี',
            'ส้มตำแซ่บหลาย',
            'ครัวคุณยาย',
            'Bangkok Bowl',
            'Daily Thai Plate',
        ]).' '.fake()->unique()->numberBetween(1, 999);

        return [
            'user_id' => User::factory()->role('vendor'),
            'name' => $name,
            'slug' => 'vendor-'.Str::lower(Str::random(8)),
            'description' => fake()->randomElement([
                'อาหารไทยจานด่วน รสชาติคุ้นเคยในฟู้ดคอร์ต',
                'เมนูสุขภาพ ปรุงสดทุกจาน',
                'ร้านยอดนิยมสำหรับมื้อกลางวันของพนักงานออฟฟิศ',
            ]),
            'logo' => fake()->optional(0.3)->imageUrl(300, 300, 'food', true),
            'phone' => '08'.fake()->numerify('########'),
            'building' => 'Food Court Zone '.fake()->randomElement(['A', 'B', 'C']),
            'booth_number' => 'B'.fake()->numberBetween(1, 20),
            'opens_at' => fake()->randomElement(['07:00', '07:30', '08:00', '09:00']),
            'closes_at' => fake()->randomElement(['18:00', '19:00', '20:00', '21:00']),
            'is_open' => fake()->boolean(85),
            'is_active' => true,
            'rating' => fake()->randomFloat(2, 3.6, 5),
        ];
    }
}
