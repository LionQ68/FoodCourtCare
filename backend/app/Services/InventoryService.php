<?php

namespace App\Services;

use App\Models\InventoryItem;
use App\Models\InventoryTransaction;
use App\Repositories\Contracts\InventoryRepositoryInterface;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;

class InventoryService extends BaseService
{
    private InventoryRepositoryInterface $inventoryRepository;

    public function __construct(InventoryRepositoryInterface $inventoryRepository)
    {
        $this->inventoryRepository = $inventoryRepository;
    }

    public function getInventoryItems()
    {
        return InventoryItem::query()->with(['warehouse', 'ingredient.measurementUnit', 'ingredient.category'])->get();
    }

    public function getTransactions()
    {
        return InventoryTransaction::query()->with(['warehouse', 'ingredient', 'creator'])->orderBy('created_at', 'desc')->get();
    }

    /**
     * Receive Stock (e.g. from Purchase Order or manual receive).
     */
    public function receiveStock(
        int $warehouseId,
        int $ingredientId,
        float $qty,
        float $cost,
        string $refType = 'MANUAL',
        ?int $refId = null,
        ?string $remark = null
    ): InventoryItem {
        return DB::transaction(function () use ($warehouseId, $ingredientId, $qty, $cost, $refType, $refId, $remark) {
            $stock = $this->inventoryRepository->getStock($warehouseId, $ingredientId);

            $beforeQty = $stock ? (float) $stock->quantity : 0.00;
            $oldAvgCost = $stock ? (float) $stock->average_cost : 0.00;

            $afterQty = $beforeQty + $qty;

            // Calculate weighted average cost
            $newAvgCost = $afterQty > 0
                ? (($beforeQty * $oldAvgCost) + ($qty * $cost)) / $afterQty
                : $cost;

            $updatedStock = $this->inventoryRepository->updateOrCreateStock($warehouseId, $ingredientId, [
                'quantity' => $afterQty,
                'available_quantity' => $afterQty - ($stock ? (float) $stock->reserved_quantity : 0.00),
                'average_cost' => $newAvgCost,
                'last_cost' => $cost,
            ]);

            // Create ledger transaction
            InventoryTransaction::query()->create([
                'warehouse_id' => $warehouseId,
                'ingredient_id' => $ingredientId,
                'transaction_type' => $refType === 'PurchaseOrder' ? 'PURCHASE' : $refType,
                'quantity' => $qty,
                'before_quantity' => $beforeQty,
                'after_quantity' => $afterQty,
                'unit_cost' => $cost,
                'reference_type' => $refType,
                'reference_id' => $refId,
                'remark' => $remark,
                'created_by' => Auth::id(),
            ]);

            return $updatedStock;
        });
    }

    /**
     * Adjust Stock (e.g. manual adjustment, waste, or expired).
     */
    public function adjustStock(
        int $warehouseId,
        int $ingredientId,
        float $adjustmentQty,
        string $type = 'ADJUSTMENT',
        ?string $remark = null
    ): InventoryItem {
        return DB::transaction(function () use ($warehouseId, $ingredientId, $adjustmentQty, $type, $remark) {
            $stock = $this->inventoryRepository->getStock($warehouseId, $ingredientId);

            $beforeQty = $stock ? (float) $stock->quantity : 0.00;
            $afterQty = $beforeQty + $adjustmentQty;

            if ($afterQty < 0) {
                throw new \InvalidArgumentException('สต็อกวัตถุดิบไม่เพียงพอ (ไม่สามารถปรับลดต่ำกว่า 0 ได้)');
            }

            $updatedStock = $this->inventoryRepository->updateOrCreateStock($warehouseId, $ingredientId, [
                'quantity' => $afterQty,
                'available_quantity' => $afterQty - ($stock ? (float) $stock->reserved_quantity : 0.00),
            ]);

            InventoryTransaction::query()->create([
                'warehouse_id' => $warehouseId,
                'ingredient_id' => $ingredientId,
                'transaction_type' => $type,
                'quantity' => abs($adjustmentQty),
                'before_quantity' => $beforeQty,
                'after_quantity' => $afterQty,
                'unit_cost' => $stock ? (float) $stock->average_cost : 0.00,
                'remark' => $remark,
                'created_by' => Auth::id(),
            ]);

            return $updatedStock;
        });
    }

    /**
     * Transfer Stock between Warehouses.
     */
    public function transferStock(
        int $fromWarehouseId,
        int $toWarehouseId,
        int $ingredientId,
        float $qty,
        ?string $remark = null
    ): array {
        return DB::transaction(function () use ($fromWarehouseId, $toWarehouseId, $ingredientId, $qty, $remark) {
            // Deduct from source
            $sourceStock = $this->inventoryRepository->getStock($fromWarehouseId, $ingredientId);
            $sourceBefore = $sourceStock ? (float) $sourceStock->quantity : 0.00;

            if ($sourceBefore < $qty) {
                throw new \InvalidArgumentException('สต็อกต้นทางไม่เพียงพอสำหรับการโอนย้าย');
            }

            $sourceAfter = $sourceBefore - $qty;
            $updatedSource = $this->inventoryRepository->updateOrCreateStock($fromWarehouseId, $ingredientId, [
                'quantity' => $sourceAfter,
                'available_quantity' => $sourceAfter - ($sourceStock ? (float) $sourceStock->reserved_quantity : 0.00),
            ]);

            InventoryTransaction::query()->create([
                'warehouse_id' => $fromWarehouseId,
                'ingredient_id' => $ingredientId,
                'transaction_type' => 'TRANSFER_OUT',
                'quantity' => $qty,
                'before_quantity' => $sourceBefore,
                'after_quantity' => $sourceAfter,
                'unit_cost' => $sourceStock ? (float) $sourceStock->average_cost : 0.00,
                'remark' => $remark ?: "โอนย้ายไปยังคลัง ID {$toWarehouseId}",
                'created_by' => Auth::id(),
            ]);

            // Add to destination
            $destStock = $this->inventoryRepository->getStock($toWarehouseId, $ingredientId);
            $destBefore = $destStock ? (float) $destStock->quantity : 0.00;
            $destAfter = $destBefore + $qty;

            $cost = $sourceStock ? (float) $sourceStock->average_cost : 0.00;
            $oldAvg = $destStock ? (float) $destStock->average_cost : 0.00;
            $newAvg = $destAfter > 0 ? (($destBefore * $oldAvg) + ($qty * $cost)) / $destAfter : $cost;

            $updatedDest = $this->inventoryRepository->updateOrCreateStock($toWarehouseId, $ingredientId, [
                'quantity' => $destAfter,
                'available_quantity' => $destAfter - ($destStock ? (float) $destStock->reserved_quantity : 0.00),
                'average_cost' => $newAvg,
                'last_cost' => $cost,
            ]);

            InventoryTransaction::query()->create([
                'warehouse_id' => $toWarehouseId,
                'ingredient_id' => $ingredientId,
                'transaction_type' => 'TRANSFER_IN',
                'quantity' => $qty,
                'before_quantity' => $destBefore,
                'after_quantity' => $destAfter,
                'unit_cost' => $cost,
                'remark' => $remark ?: "โอนย้ายมาจากคลัง ID {$fromWarehouseId}",
                'created_by' => Auth::id(),
            ]);

            return [
                'from_item' => $updatedSource,
                'to_item' => $updatedDest,
            ];
        });
    }
}
