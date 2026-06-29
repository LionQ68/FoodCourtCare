<?php

namespace Database\Factories;

use Illuminate\Database\Eloquent\Factories\Factory;

class AllergenFactory extends Factory
{
    public function definition(): array
    {
        $name = fake()->unique()->randomElement(['Peanut', 'Shellfish', 'Egg', 'Milk', 'Soy', 'Wheat']) . ' ' . fake()->unique()->numberBetween(1, 999); return ['name' => $name, 'slug' => \Illuminate\Support\Str::slug($name), 'description' => fake()->sentence()];
    }
}
