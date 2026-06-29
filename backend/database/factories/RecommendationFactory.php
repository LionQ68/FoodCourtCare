<?php

namespace Database\Factories;

use Illuminate\Database\Eloquent\Factories\Factory;

class RecommendationFactory extends Factory
{
    public function definition(): array
    {
        return ['user_id' => \App\Models\User::factory(), 'menu_id' => \App\Models\Menu::factory(), 'reason' => fake()->sentence(), 'score' => fake()->randomFloat(2, 50, 100)];
    }
}
