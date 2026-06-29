<?php

namespace Database\Seeders;

use App\Models\Favorite;
use App\Models\Menu;
use App\Models\Review;
use App\Models\User;
use Illuminate\Database\Seeder;

class EngagementSeeder extends Seeder
{
    public function run(): void
    {
        $members = User::query()->whereHas('role', fn ($query) => $query->where('slug', 'member'))->get();
        $menus = Menu::query()->with('vendor')->get();

        foreach ($members as $member) {
            $favoriteMenus = $menus->random(fake()->numberBetween(3, 8));

            foreach ($favoriteMenus as $menu) {
                Favorite::query()->firstOrCreate([
                    'user_id' => $member->id,
                    'menu_id' => $menu->id,
                ]);
            }
        }

        $pairs = collect();
        foreach ($members as $member) {
            foreach ($menus->random(6) as $menu) {
                $pairs->push([$member, $menu]);
            }
        }

        foreach ($pairs->take(300) as [$member, $menu]) {
            Review::query()->updateOrCreate(
                [
                    'user_id' => $member->id,
                    'vendor_id' => $menu->vendor_id,
                    'menu_id' => $menu->id,
                ],
                [
                    'rating' => fake()->numberBetween(1, 5),
                    'comment' => fake()->randomElement([
                        'อาหารอร่อย รอไม่นาน',
                        'รสชาติดี ราคาเหมาะสม',
                        'ปริมาณคุ้มค่า แต่วันนี้คิวนานเล็กน้อย',
                        'เหมาะกับมื้อกลางวันมาก',
                        'เมนูสุขภาพทำได้ดี ไม่มันเกินไป',
                        'อยากให้ลดเค็มลงอีกนิด',
                    ]),
                ]
            );
        }
    }
}
