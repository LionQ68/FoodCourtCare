<?php

namespace Database\Factories;

use App\Models\Disease;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

class UserDiseaseFactory extends Factory
{
    public function definition(): array
    {
        return [
            'user_id' => User::factory()->role('member'),
            'disease_id' => Disease::factory(),
            'severity' => fake()->randomElement(['mild', 'moderate', 'severe']),
        ];
    }
}
