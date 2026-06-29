<?php

namespace Database\Factories;

use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

class NotificationFactory extends Factory
{
    public function definition(): array
    {
        $type = fake()->randomElement(['order', 'queue', 'payment', 'recommendation', 'system']);

        return [
            'user_id' => User::factory(),
            'type' => $type,
            'title' => fake()->randomElement([
                'อัปเดตสถานะคำสั่งซื้อ',
                'ถึงคิวรับอาหารแล้ว',
                'ชำระเงินสำเร็จ',
                'เมนูแนะนำสำหรับคุณ',
                'ประกาศจาก FoodCourtCare',
            ]),
            'message' => fake()->randomElement([
                'ตรวจสอบรายละเอียดล่าสุดได้ในแอป',
                'กรุณารับอาหารที่หน้าร้านเมื่อพร้อม',
                'ระบบบันทึกข้อมูลเรียบร้อยแล้ว',
                'เราคัดเมนูที่เหมาะกับโปรไฟล์สุขภาพของคุณ',
            ]),
            'data' => ['source' => 'seeder', 'type' => $type],
            'read_at' => fake()->optional(0.55)->dateTimeBetween('-30 days', 'now'),
        ];
    }
}
