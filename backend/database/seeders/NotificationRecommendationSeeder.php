<?php

namespace Database\Seeders;

use App\Models\Menu;
use App\Models\Notification;
use App\Models\Recommendation;
use App\Models\User;
use Illuminate\Database\Seeder;

class NotificationRecommendationSeeder extends Seeder
{
    public function run(): void
    {
        $users = User::query()->get();
        $members = User::query()->whereHas('role', fn ($query) => $query->where('slug', 'member'))->get();
        $menus = Menu::query()->with('nutrition')->get();

        foreach ($members as $member) {
            $selectedMenus = $menus->isNotEmpty()
                ? $menus->random(min($menus->count(), 3))
                : collect();
            foreach ($selectedMenus as $menu) {
                Recommendation::query()->updateOrCreate(
                    [
                        'user_id' => $member->id,
                        'vendor_menu_id' => $menu->id,
                    ],
                    [
                        'reason' => fake()->randomElement([
                            'เหมาะกับโปรไฟล์สุขภาพและมีโซเดียมไม่สูงเกินไป',
                            'โปรตีนดี เหมาะสำหรับมื้อกลางวัน',
                            'แคลอรีอยู่ในช่วงที่ควบคุมได้',
                            'เป็นเมนูยอดนิยมจากร้านที่ได้คะแนนดี',
                        ]),
                        'score' => fake()->randomFloat(2, 65, 99),
                    ]
                );
            }
        }

        foreach ($users as $user) {
            $count = $user->role?->slug === 'member' ? fake()->numberBetween(2, 5) : fake()->numberBetween(1, 3);

            for ($i = 0; $i < $count; $i++) {
                $type = fake()->randomElement(['order', 'queue', 'payment', 'recommendation', 'system']);

                Notification::query()->create([
                    'user_id' => $user->id,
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
                ]);
            }
        }
    }
}
