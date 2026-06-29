<?php

namespace App\Services;

use App\Models\Menu;
use App\Models\Recommendation;
use App\Models\User;
use App\Repositories\Contracts\MenuRepositoryInterface;
use Illuminate\Support\Collection;

class RecommendationService extends BaseService
{
    private MenuRepositoryInterface $menuRepository;

    public function __construct(MenuRepositoryInterface $menuRepository)
    {
        $this->menuRepository = $menuRepository;
    }

    public function getByHealth(User $user)
    {
        $query = Menu::query()->with('nutrition');

        // Logic for BMI
        if ($user->healthProfile && $user->healthProfile->bmi > 25) {
            $query->whereHas('nutrition', function($q) {
                $q->where('calories', '<', 500);
            });
        }

        // Logic for Allergies
        $allergyIds = $user->allergens->pluck('id')->toArray();
        if (!empty($allergyIds)) {
            $query->whereDoesntHave('allergens', function($q) use ($allergyIds) {
                $q->whereIn('allergens.id', $allergyIds);
            });
        }

        return $query->limit(10)->get();
    }

    public function refreshFor(User $user): Collection
    {
        $menus = $this->getByHealth($user);
        $menuIds = $menus->pluck('id')->all();

        $user->recommendations()
            ->when($menuIds !== [], fn ($query) => $query->whereNotIn('menu_id', $menuIds))
            ->when($menuIds === [], fn ($query) => $query)
            ->delete();

        return $menus->map(function (Menu $menu) use ($user) {
            return Recommendation::query()->updateOrCreate(
                [
                    'user_id' => $user->id,
                    'menu_id' => $menu->id,
                ],
                [
                    'reason' => $this->reasonFor($user, $menu),
                    'score' => $this->scoreFor($user, $menu),
                ]
            );
        });
    }

    private function scoreFor(User $user, Menu $menu): float
    {
        $score = 70.0;
        $nutrition = $menu->nutrition;

        if ($nutrition === null) {
            return $score;
        }

        if ($user->healthProfile?->bmi > 25 && $nutrition->calories <= 500) {
            $score += 12;
        }

        if ($nutrition->sodium <= 700) {
            $score += 8;
        }

        if ($nutrition->protein >= 20) {
            $score += 6;
        }

        if ($nutrition->sugar <= 10) {
            $score += 4;
        }

        return min(99.99, round($score, 2));
    }

    private function reasonFor(User $user, Menu $menu): string
    {
        $nutrition = $menu->nutrition;

        if ($user->healthProfile?->bmi > 25 && $nutrition?->calories <= 500) {
            return 'เหมาะกับเป้าหมายควบคุมน้ำหนักและมีแคลอรีไม่สูง';
        }

        if ($nutrition?->sodium <= 700) {
            return 'เป็นตัวเลือกที่โซเดียมไม่สูง เหมาะกับการดูแลสุขภาพ';
        }

        if ($nutrition?->protein >= 20) {
            return 'มีโปรตีนดี เหมาะสำหรับมื้อหลักในฟู้ดคอร์ต';
        }

        return 'เมนูนี้ไม่พบสารก่อภูมิแพ้ที่ตรงกับโปรไฟล์ของคุณ';
    }
}
