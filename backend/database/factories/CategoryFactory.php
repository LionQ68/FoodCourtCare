<?php

namespace Database\Factories;

use Illuminate\Database\Eloquent\Factories\Factory;

class CategoryFactory extends Factory
{
    public function definition(): array
    {
        $name = fake()->unique()->randomElement(['Rice', 'Noodles', 'Salad', 'Soup', 'Dessert']) . ' ' . fake()->unique()->numberBetween(1, 999); return ['name' => $name, 'slug' => \Illuminate\Support\Str::slug($name), 'description' => fake()->sentence(), 'is_active' => true];
    }
}
