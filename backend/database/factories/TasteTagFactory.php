<?php

namespace Database\Factories;

use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

class TasteTagFactory extends Factory
{
    public function definition(): array
    {
        $name = fake()->unique()->randomElement(['Sweet', 'Spicy', 'Sour', 'Savory', 'Mild']).' '.fake()->unique()->numberBetween(1, 999);

        return ['name' => $name, 'slug' => Str::slug($name)];
    }
}
