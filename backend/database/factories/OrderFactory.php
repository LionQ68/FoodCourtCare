<?php

namespace Database\Factories;

use App\Models\User;
use App\Models\Vendor;
use Illuminate\Database\Eloquent\Factories\Factory;

class OrderFactory extends Factory
{
    public function definition(): array
    {
        $subtotal = fake()->randomFloat(2, 45, 450);
        $tax = round($subtotal * 0.07, 2);
        $status = fake()->randomElement(['pending', 'preparing', 'ready', 'completed', 'cancelled']);
        $orderedAt = fake()->dateTimeBetween('-45 days', 'now');

        return [
            'user_id' => User::factory()->role('member'),
            'vendor_id' => Vendor::factory(),
            'order_number' => 'FCC-' . fake()->unique()->numerify('########'),
            'status' => $status,
            'subtotal' => $subtotal,
            'tax' => $tax,
            'total' => $subtotal + $tax,
            'notes' => fake()->optional(0.25)->randomElement(['ไม่ใส่ผงชูรส', 'ขอช้อนส้อมเพิ่ม', 'แยกน้ำราด', 'เผ็ดน้อย']),
            'ordered_at' => $orderedAt,
            'completed_at' => $status === 'completed' ? fake()->dateTimeBetween($orderedAt, 'now') : null,
        ];
    }
}
