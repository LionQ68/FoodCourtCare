<?php

namespace App\Services;

use App\Models\Menu;
use App\Models\Order;
use App\Models\Queue;
use App\Models\User;
use App\Repositories\Contracts\OrderRepositoryInterface;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class OrderService extends BaseService
{
    private OrderRepositoryInterface $orderRepository;

    public function __construct(OrderRepositoryInterface $orderRepository)
    {
        $this->orderRepository = $orderRepository;
    }

    public function createOrder(User $user, array $data): Order
    {
        return $this->create($user->id, $data);
    }

    public function create(int $userId, array $data): Order
    {
        return DB::transaction(function () use ($userId, $data) {
            $menus = $this->menusForOrder($data);
            $subtotal = 0;

            $order = $this->orderRepository->create([
                'user_id' => $userId,
                'vendor_id' => $data['vendor_id'],
                'order_number' => $this->generateOrderNumber(),
                'status' => 'pending',
                'subtotal' => 0,
                'tax' => 0,
                'total' => 0,
                'notes' => $data['notes'] ?? null,
                'ordered_at' => now(),
            ]);

            foreach ($data['items'] as $item) {
                $menu = $menus->firstWhere('id', (int) $item['menu_id']);
                $quantity = (int) $item['quantity'];
                $unitPrice = (float) $menu->price;
                $totalPrice = $unitPrice * $quantity;
                $subtotal += $totalPrice;

                $order->items()->create([
                    'vendor_menu_id' => $menu->id,
                    'quantity' => $quantity,
                    'unit_price' => $unitPrice,
                    'total_price' => $totalPrice,
                    'notes' => $item['notes'] ?? null,
                    'nutrition_snapshot' => $this->nutritionSnapshotForMenu($menu),
                ]);
            }

            $pricing = app(PricingService::class)->calculateOrder($subtotal, User::find($userId));
            $order->update([
                'subtotal' => $pricing['subtotal'],
                'tax' => $pricing['vat'],
                'total' => $pricing['grand_total'],
            ]);

            $order->statusLogs()->create([
                'changed_by' => $userId,
                'from_status' => null,
                'to_status' => 'pending',
                'note' => 'Order created',
            ]);

            $order->queue()->create([
                'vendor_id' => $order->vendor_id,
                'queue_number' => $this->nextQueueNumber($order->vendor_id),
                'status' => 'waiting',
                'estimated_wait_minutes' => $this->estimatedWaitMinutes($order->items()->sum('quantity')),
            ]);

            return $order->refresh()->load(['items.menu', 'vendor', 'queue', 'payment', 'statusLogs']);
        });
    }

    public function cancelOrder(Order $order): bool
    {
        if (in_array($order->status, ['pending', 'accepted', 'preparing'], true)) {
            $this->changeStatus($order, 'cancelled', 'Cancelled by customer', $order->user_id);

            return true;
        }

        return false;
    }

    public function changeStatus(Order $order, string $status, ?string $note = null, ?int $userId = null): Order
    {
        return DB::transaction(function () use ($order, $status, $note, $userId) {
            $from = $order->status;

            $order->update([
                'status' => $status,
                'completed_at' => $status === 'completed' ? now() : $order->completed_at,
            ]);

            $order->statusLogs()->create([
                'changed_by' => $userId,
                'from_status' => $from,
                'to_status' => $status,
                'note' => $note,
            ]);

            if ($status === 'paid') {
                app(KitchenService::class)->createTicketsFromOrder($order);
            }

            if ($order->queue) {
                $queueStatus = $this->queueStatusFor($status);
                $order->queue->update([
                    'status' => $queueStatus,
                    'called_at' => $queueStatus === 'called' ? now() : $order->queue->called_at,
                    'served_at' => $queueStatus === 'served' ? now() : $order->queue->served_at,
                ]);

                $order->queue->logs()->create([
                    'changed_by' => $userId,
                    'from_status' => $this->queueStatusFor($from),
                    'to_status' => $queueStatus,
                    'note' => $note,
                ]);
            }

            if ($from !== $status) {
                app(OrderFulfillmentService::class)->dispatchNotifications($order, $status);
            }

            return $order->refresh()->load(['items.menu', 'vendor', 'queue.logs', 'payment', 'statusLogs']);
        });
    }

    private function menusForOrder(array $data): Collection
    {
        $menuIds = collect($data['items'])->pluck('menu_id')->map(fn ($id) => (int) $id)->unique()->values();
        $menus = Menu::query()
            ->with('nutrition')
            ->whereIn('id', $menuIds)
            ->where('vendor_id', $data['vendor_id'])
            ->where('is_available', true)
            ->get();

        if ($menus->count() !== $menuIds->count()) {
            throw ValidationException::withMessages([
                'items' => 'Some menu items are unavailable or do not belong to the selected vendor.',
            ]);
        }

        return $menus;
    }

    private function nextQueueNumber(int $vendorId): int
    {
        DB::table('vendors')
            ->where('id', $vendorId)
            ->lockForUpdate()
            ->value('id');

        return ((int) Queue::query()
            ->where('vendor_id', $vendorId)
            ->orderByDesc('queue_number')
            ->lockForUpdate()
            ->value('queue_number')) + 1;
    }

    private function estimatedWaitMinutes(int $itemCount): int
    {
        return max(5, min(45, $itemCount * 7));
    }

    private function generateOrderNumber(): string
    {
        do {
            $orderNumber = 'FCC-'.now()->format('ymdHis').'-'.random_int(1000, 9999);
        } while (Order::query()->where('order_number', $orderNumber)->exists());

        return $orderNumber;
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

    private function nutritionSnapshotForMenu(Menu $menu): array
    {
        $snapshot = [
            'calories' => (float) ($menu->nutrition?->calories ?? 0),
            'protein' => (float) ($menu->nutrition?->protein ?? 0),
            'carbs' => (float) ($menu->nutrition?->carbs ?? 0),
            'fat' => (float) ($menu->nutrition?->fat ?? 0),
            'sugar' => (float) ($menu->nutrition?->sugar ?? 0),
            'sodium' => (float) ($menu->nutrition?->sodium ?? 0),
        ];

        $calculation = app(NutritionService::class)->calculateMenuNutrition(
            (int) $menu->food_id,
            (int) $menu->vendor_id
        );

        return $calculation === null ? $snapshot : [
            ...$snapshot,
            'nutrient_values' => $calculation['nutrient_values'] ?? [],
            'calculation_status' => $calculation['status'] ?? null,
        ];
    }
}
