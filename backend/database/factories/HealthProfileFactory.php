<?php

namespace Database\Factories;

use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

class HealthProfileFactory extends Factory
{
    public function definition(): array
    {
        return ['user_id' => User::factory(), 'age' => fake()->numberBetween(18, 75), 'weight' => fake()->randomFloat(2, 45, 120), 'height' => fake()->randomFloat(2, 145, 195), 'bmi' => fake()->randomFloat(2, 18, 35), 'notes' => fake()->sentence()];
    }
}
