<?php

namespace Database\Factories;

use App\Models\Category;
use App\Models\Food;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

class FoodFactory extends Factory
{
    protected $model = Food::class;

    public function definition(): array
    {
        $name = fake()->randomElement([
            'ข้าวกะเพราไก่', 'ข้าวผัดหมู', 'ข้าวมันไก่', 'ผัดซีอิ๊วหมู', 'ก๋วยเตี๋ยวต้มยำ',
            'ส้มตำไทย', 'ยำวุ้นเส้น', 'สลัดอกไก่', 'ชาไทยเย็น', 'บัวลอยน้ำขิง',
            'ข้าวขาหมู', 'ข้าวหมูแดง', 'ต้มยำกุ้ง', 'แกงเขียวหวานไก่', 'ผัดไทยกุ้งสด',
            'ก๋วยเตี๋ยวเรือ', 'ราดหน้ายอดผัก', 'ข้าวไข่เจียว', 'ซุปหน่อไม้', 'ลาบหมู',
        ]).' '.fake()->unique()->numberBetween(1, 9999);

        return [
            'category_id' => Category::factory(),
            'name' => $name,
            'slug' => 'food-'.Str::lower(Str::random(8)),
            'description' => fake()->randomElement([
                'วัตถุดิบคุณภาพ คัดสรรพิเศษเพื่อคุณ',
                'สูตรเด็ดดั้งเดิม อร่อยกลมกล่อม',
                'สะอาด ถูกหลักอนามัย เหมาะสำหรับทุกวัย',
            ]),
            'default_image' => null,
        ];
    }
}
