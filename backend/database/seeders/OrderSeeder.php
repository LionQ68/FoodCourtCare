<?php

namespace Database\Seeders;

use App\Models\Menu;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\OrderStatusLog;
use App\Models\Payment;
use App\Models\Queue;
use App\Models\QueueLog;
use App\Models\User;
use App\Models\Vendor;
use Illuminate\Database\Seeder;

class OrderSeeder extends Seeder
{
    public function run(): void
    {
        $members = User::query()->whereHas('role', fn ($query) => $query->where('slug', 'member'))->get();
        $vendorUsers = User::query()->whereHas('role', fn ($query) => $query->where('slug', 'vendor'))->get();
        $vendors = Vendor::query()->with('menus')->get();
        $queueNumbers = $vendors->mapWithKeys(fn ($vendor) => [$vendor->id => 0])->all();
        $statuses = ['pending', 'preparing', 'ready', 'completed', 'cancelled'];

        for ($i = 1; $i <= 200; $i++) {
            $vendor = $vendors->random();
            $member = $members->random();
            $status = fake()->randomElement($statuses);
            $orderedAt = fake()->dateTimeBetween('-45 days', 'now');

            $order = Order::query()->create([
                'user_id' => $member->id,
                'vendor_id' => $vendor->id,
                'order_number' => 'FCC-' . now()->format('ymd') . '-' . str_pad((string) $i, 5, '0', STR_PAD_LEFT),
                'status' => $status,
                'subtotal' => 0,
                'tax' => 0,
                'total' => 0,
                'notes' => fake()->optional(0.25)->randomElement(['ไม่ใส่ผงชูรส', 'ขอเผ็ดน้อย', 'แยกน้ำราด', 'ไม่ใส่ถั่ว']),
                'ordered_at' => $orderedAt,
                'completed_at' => $status === 'completed' ? fake()->dateTimeBetween($orderedAt, 'now') : null,
            ]);

            $subtotal = 0;
            $menus = $vendor->menus->isNotEmpty()
                ? $vendor->menus->random(min($vendor->menus->count(), fake()->numberBetween(1, 4)))
                : Menu::query()->inRandomOrder()->limit(fake()->numberBetween(1, 4))->get();

            foreach ($menus as $menu) {
                $quantity = fake()->numberBetween(1, 3);
                $unitPrice = (float) $menu->price;
                $totalPrice = $unitPrice * $quantity;
                $subtotal += $totalPrice;

                OrderItem::query()->create([
                    'order_id' => $order->id,
                    'menu_id' => $menu->id,
                    'quantity' => $quantity,
                    'unit_price' => $unitPrice,
                    'total_price' => $totalPrice,
                    'notes' => fake()->optional(0.2)->randomElement(['เผ็ดน้อย', 'ไม่ใส่ถั่ว', 'แยกน้ำซุป', 'เพิ่มผัก']),
                ]);
            }

            $tax = round($subtotal * 0.07, 2);
            $order->update([
                'subtotal' => $subtotal,
                'tax' => $tax,
                'total' => $subtotal + $tax,
            ]);

            $this->createStatusLogs($order, $status, $vendorUsers->random()->id);

            $queueNumbers[$vendor->id]++;
            $queue = Queue::query()->create([
                'order_id' => $order->id,
                'vendor_id' => $vendor->id,
                'queue_number' => $queueNumbers[$vendor->id],
                'status' => $this->queueStatusFor($status),
                'estimated_wait_minutes' => fake()->numberBetween(5, 35),
                'called_at' => in_array($status, ['ready', 'completed'], true) ? fake()->dateTimeBetween($orderedAt, 'now') : null,
                'served_at' => $status === 'completed' ? $order->completed_at : null,
            ]);

            $this->createQueueLogs($queue, $status, $vendorUsers->random()->id);
            $this->createPayment($order, $status);
        }
    }

    private function createStatusLogs(Order $order, string $finalStatus, int $changedBy): void
    {
        $flow = ['pending'];

        if (in_array($finalStatus, ['preparing', 'ready', 'completed'], true)) {
            $flow[] = 'preparing';
        }

        if (in_array($finalStatus, ['ready', 'completed'], true)) {
            $flow[] = 'ready';
        }

        if ($finalStatus === 'completed') {
            $flow[] = 'completed';
        }

        if ($finalStatus === 'cancelled') {
            $flow[] = 'cancelled';
        }

        $from = null;
        foreach ($flow as $status) {
            OrderStatusLog::query()->create([
                'order_id' => $order->id,
                'changed_by' => $changedBy,
                'from_status' => $from,
                'to_status' => $status,
                'note' => fake()->optional(0.35)->randomElement(['รับคำสั่งซื้อแล้ว', 'ร้านเริ่มปรุงอาหาร', 'อาหารพร้อมรับ', 'ปิดคำสั่งซื้อเรียบร้อย']),
            ]);
            $from = $status;
        }
    }

    private function queueStatusFor(string $orderStatus): string
    {
        return match ($orderStatus) {
            'ready' => 'called',
            'completed' => 'served',
            'cancelled' => 'cancelled',
            default => 'waiting',
        };
    }

    private function createQueueLogs(Queue $queue, string $orderStatus, int $changedBy): void
    {
        $flow = ['waiting'];

        if (in_array($orderStatus, ['ready', 'completed'], true)) {
            $flow[] = 'called';
        }

        if ($orderStatus === 'completed') {
            $flow[] = 'served';
        }

        if ($orderStatus === 'cancelled') {
            $flow[] = 'cancelled';
        }

        $from = null;
        foreach ($flow as $status) {
            QueueLog::query()->create([
                'queue_id' => $queue->id,
                'changed_by' => $changedBy,
                'from_status' => $from,
                'to_status' => $status,
                'note' => fake()->optional(0.35)->randomElement(['เพิ่มเข้าคิว', 'เรียกคิวแล้ว', 'รับอาหารแล้ว', 'ยกเลิกคิว']),
            ]);
            $from = $status;
        }
    }

    private function createPayment(Order $order, string $orderStatus): void
    {
        if ($orderStatus === 'cancelled' && fake()->boolean(60)) {
            return;
        }

        $paymentStatus = match ($orderStatus) {
            'completed' => 'paid',
            'cancelled' => 'failed',
            default => fake()->randomElement(['pending', 'paid', 'failed']),
        };

        Payment::query()->create([
            'order_id' => $order->id,
            'user_id' => $order->user_id,
            'method' => fake()->randomElement(['promptpay', 'credit_card', 'cash', 'mobile_banking']),
            'status' => $paymentStatus,
            'amount' => $order->total,
            'transaction_reference' => $paymentStatus === 'pending' ? null : 'PAY-' . str_pad((string) $order->id, 8, '0', STR_PAD_LEFT),
            'paid_at' => $paymentStatus === 'paid' ? ($order->completed_at ?? fake()->dateTimeBetween($order->ordered_at, 'now')) : null,
        ]);
    }
}
