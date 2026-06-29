<?php

namespace Database\Factories;

use Illuminate\Database\Eloquent\Factories\Factory;

class ReviewFactory extends Factory
{
    public function definition(): array
    {
        return ['user_id' => \App\Models\User::factory(), 'vendor_id' => \App\Models\Vendor::factory(), 'menu_id' => null, 'rating' => fake()->numberBetween(1, 5), 'comment' => fake()->sentence()];
    }
}
