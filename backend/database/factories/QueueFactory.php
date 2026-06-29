<?php

namespace Database\Factories;

use App\Models\Order;
use App\Models\Vendor;
use Illuminate\Database\Eloquent\Factories\Factory;

class QueueFactory extends Factory
{
    public function definition(): array
    {
        $status = fake()->randomElement(['waiting', 'called', 'served', 'cancelled']);

        return [
            'order_id' => Order::factory(),
            'vendor_id' => Vendor::factory(),
            'queue_number' => fake()->unique()->numberBetween(1, 9999),
            'status' => $status,
            'estimated_wait_minutes' => fake()->numberBetween(5, 35),
            'called_at' => in_array($status, ['called', 'served'], true) ? fake()->dateTimeBetween('-1 day', 'now') : null,
            'served_at' => $status === 'served' ? fake()->dateTimeBetween('-1 day', 'now') : null,
        ];
    }
}
