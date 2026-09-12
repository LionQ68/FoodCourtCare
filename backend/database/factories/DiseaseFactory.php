<?php

namespace Database\Factories;

use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Str;

class DiseaseFactory extends Factory
{
    public function definition(): array
    {
        $name = fake()->unique()->randomElement(['Diabetes', 'Hypertension', 'Kidney Disease', 'High Cholesterol', 'Gout']).' '.fake()->unique()->numberBetween(1, 999);

        return ['name' => $name, 'slug' => Str::slug($name), 'description' => fake()->sentence()];
    }
}
