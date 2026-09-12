<?php

namespace App\Services;

use App\Models\PurchaseOrder;
use App\Repositories\Contracts\PurchaseOrderRepositoryInterface;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;

class PurchaseOrderService extends BaseService
{
    private PurchaseOrderRepositoryInterface $poRepository;

    private InventoryService $inventoryService;

    public function __construct(
        PurchaseOrderRepositoryInterface $poRepository,
        InventoryService $inventoryService
    ) {
        $this->poRepository = $poRepository;
        $this->inventoryService = $inventoryService;
    }

    public function getAll()
    {
        return PurchaseOrder::query()->with(['supplier', 'warehouse', 'items.ingredient'])->get();
    }

    public function find(int $id)
    {
        return $this->poRepository->getWithItems($id);
    }

    /**
     * Create a new Purchase Order.
     */
    public function createPO(array $data): PurchaseOrder
    {
        return DB::transaction(function () use ($data) {
            $items = $data['items'] ?? [];
            unset($data['items']);

            $date = Carbon::now()->format('Ymd');
            $count = PurchaseOrder::query()->whereDate('created_at', Carbon::today())->count() + 1;
            $data['po_number'] = sprintf('PO-%s-%04d', $date, $count);
            $data['status'] = 'PENDING';
            $data['ordered_at'] = Carbon::now();

            $subtotal = 0.00;
            foreach ($items as $item) {
                $subtotal += ($item['quantity'] * $item['unit_cost']);
            }
            $data['subtotal'] = $subtotal;

            $discount = (float) ($data['discount'] ?? 0.00);
            $tax = (float) ($data['tax'] ?? 0.00);
            $data['grand_total'] = $subtotal - $discount + $tax;

            $po = $this->poRepository->create($data);

            foreach ($items as $item) {
                $po->items()->create([
                    'ingredient_id' => $item['ingredient_id'],
                    'quantity' => $item['quantity'],
                    'received_quantity' => 0.00,
                    'unit_cost' => $item['unit_cost'],
                    'total_cost' => $item['quantity'] * $item['unit_cost'],
                ]);
            }

            return $this->find($po->id);
        });
    }

    /**
     * Approve Purchase Order.
     */
    public function approvePO(int $id): PurchaseOrder
    {
        $po = $this->poRepository->find($id);
        if ($po->status !== 'PENDING') {
            throw new \InvalidArgumentException("ใบสั่งซื้อนี้ไม่สามารถอนุมัติได้ (สถานะปัจจุบัน: {$po->status})");
        }
        $po->update(['status' => 'APPROVED']);

        return $po;
    }

    /**
     * Receive goods from a Purchase Order.
     */
    public function receiveGoods(int $poId, array $receivedItems, ?string $notes = null): PurchaseOrder
    {
        return DB::transaction(function () use ($poId, $receivedItems, $notes) {
            $po = $this->poRepository->getWithItems($poId);

            if ($po->status !== 'APPROVED') {
                throw new \InvalidArgumentException("ใบสั่งซื้อนี้ไม่อยู่ในสถานะที่รับสินค้าได้ (สถานะปัจจุบัน: {$po->status})");
            }

            $allCompleted = true;

            foreach ($po->items as $item) {
                $ingId = $item->ingredient_id;
                $newReceiveQty = (float) ($receivedItems[$ingId] ?? 0.00);

                if ($newReceiveQty > 0) {
                    $updatedReceiveQty = (float) $item->received_quantity + $newReceiveQty;

                    if ($updatedReceiveQty > (float) $item->quantity) {
                        throw new \InvalidArgumentException("จำนวนที่รับเข้ามา ({$updatedReceiveQty}) เกินจำนวนสั่งซื้อ ({$item->quantity})");
                    }

                    $item->update(['received_quantity' => $updatedReceiveQty]);

                    // Receive stock via InventoryService
                    $this->inventoryService->receiveStock(
                        $po->warehouse_id,
                        $ingId,
                        $newReceiveQty,
                        (float) $item->unit_cost,
                        'PurchaseOrder',
                        $po->id,
                        "รับสินค้าจากใบสั่งซื้อ {$po->po_number}"
                    );
                }

                if ((float) $item->received_quantity < (float) $item->quantity) {
                    $allCompleted = false;
                }
            }

            $status = $allCompleted ? 'RECEIVED' : 'APPROVED';

            $updateData = ['status' => $status];
            if ($allCompleted) {
                $updateData['received_at'] = Carbon::now();
            }
            if ($notes) {
                $updateData['notes'] = $po->notes ? $po->notes.' | '.$notes : $notes;
            }

            $po->update($updateData);

            return $this->find($po->id);
        });
    }
}
