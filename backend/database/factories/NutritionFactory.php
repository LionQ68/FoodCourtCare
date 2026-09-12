<?php

namespace Database\Factories;

use App\Models\Food;
use Illuminate\Database\Eloquent\Factories\Factory;

class NutritionFactory extends Factory
{
    public function definition(): array
    {
        return [
            'food_id' => Food::factory(),
            'calories' => fake()->numberBetween(120, 900),
            'protein' => fake()->randomFloat(2, 1, 60),
            'carbs' => fake()->randomFloat(2, 1, 120),
            'fat' => fake()->randomFloat(2, 1, 60),
            'sugar' => fake()->randomFloat(2, 0, 50),
            'sodium' => fake()->randomFloat(2, 10, 2000),
        ];
    }
}
