<?php

namespace Database\Factories;

use App\Models\Allergen;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

class UserAllergyFactory extends Factory
{
    public function definition(): array
    {
        return [
            'user_id' => User::factory()->role('member'),
            'allergen_id' => Allergen::factory(),
            'severity' => fake()->randomElement(['mild', 'moderate', 'severe']),
        ];
    }
}
