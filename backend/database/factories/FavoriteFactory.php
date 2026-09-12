<?php

namespace Database\Factories;

use App\Models\User;
use App\Models\VendorMenu;
use Illuminate\Database\Eloquent\Factories\Factory;

class FavoriteFactory extends Factory
{
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'vendor_menu_id' => VendorMenu::factory(),
        ];
    }
}
