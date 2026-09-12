<?php

namespace Database\Factories;

use App\Models\User;
use App\Models\VendorMenu;
use Illuminate\Database\Eloquent\Factories\Factory;

class RecommendationFactory extends Factory
{
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'vendor_menu_id' => VendorMenu::factory(),
            'reason' => fake()->sentence(),
            'score' => fake()->randomFloat(2, 50, 100),
        ];
    }
}
