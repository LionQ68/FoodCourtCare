<?php

namespace Database\Factories;

use App\Models\Menu;
use App\Models\TasteTag;
use Illuminate\Database\Eloquent\Factories\Factory;

class MenuTasteFactory extends Factory
{
    public function definition(): array
    {
        return [
            'menu_id' => Menu::factory(),
            'taste_tag_id' => TasteTag::factory(),
        ];
    }
}
