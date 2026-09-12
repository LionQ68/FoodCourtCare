<?php

namespace Database\Factories;

use App\Models\Order;
use App\Models\VendorMenu;
use Illuminate\Database\Eloquent\Factories\Factory;

class OrderItemFactory extends Factory
{
    public function definition(): array
    {
        $quantity = fake()->numberBetween(1, 3);
        $unitPrice = fake()->randomFloat(2, 35, 160);

        return [
            'order_id' => Order::factory(),
            'vendor_menu_id' => VendorMenu::factory(),
            'quantity' => $quantity,
            'unit_price' => $unitPrice,
            'total_price' => $unitPrice * $quantity,
            'notes' => fake()->optional(0.2)->randomElement(['เผ็ดน้อย', 'ไม่ใส่ถั่ว', 'แยกน้ำซุป', 'เพิ่มผัก']),
        ];
    }
}
