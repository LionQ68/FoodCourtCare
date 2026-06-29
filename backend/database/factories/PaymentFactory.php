<?php

namespace Database\Factories;

use App\Models\Order;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

class PaymentFactory extends Factory
{
    public function definition(): array
    {
        $status = fake()->randomElement(['pending', 'paid', 'failed']);

        return [
            'order_id' => Order::factory(),
            'user_id' => User::factory()->role('member'),
            'method' => fake()->randomElement(['promptpay', 'credit_card', 'cash', 'mobile_banking']),
            'status' => $status,
            'amount' => fake()->randomFloat(2, 45, 500),
            'transaction_reference' => $status === 'pending' ? null : 'PAY-' . fake()->unique()->bothify('########????'),
            'paid_at' => $status === 'paid' ? fake()->dateTimeBetween('-45 days', 'now') : null,
        ];
    }
}
