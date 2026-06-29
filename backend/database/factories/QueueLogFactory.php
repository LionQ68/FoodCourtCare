<?php

namespace Database\Factories;

use App\Models\Queue;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

class QueueLogFactory extends Factory
{
    public function definition(): array
    {
        return [
            'queue_id' => Queue::factory(),
            'changed_by' => User::factory()->role('vendor'),
            'from_status' => fake()->optional()->randomElement(['waiting', 'called']),
            'to_status' => fake()->randomElement(['waiting', 'called', 'served', 'cancelled']),
            'note' => fake()->optional(0.5)->sentence(),
        ];
    }
}
