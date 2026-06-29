<?php

namespace Database\Factories;

use App\Models\Allergen;
use App\Models\Menu;
use Illuminate\Database\Eloquent\Factories\Factory;

class MenuAllergenFactory extends Factory
{
    public function definition(): array
    {
        return [
            'menu_id' => Menu::factory(),
            'allergen_id' => Allergen::factory(),
        ];
    }
}
