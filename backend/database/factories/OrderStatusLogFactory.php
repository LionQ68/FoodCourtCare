<?php

namespace Database\Factories;

use App\Models\Order;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

class OrderStatusLogFactory extends Factory
{
    public function definition(): array
    {
        return [
            'order_id' => Order::factory(),
            'changed_by' => User::factory()->role('vendor'),
            'from_status' => fake()->optional()->randomElement(['pending', 'preparing', 'ready']),
            'to_status' => fake()->randomElement(['pending', 'preparing', 'ready', 'completed', 'cancelled']),
            'note' => fake()->optional(0.5)->sentence(),
        ];
    }
}
