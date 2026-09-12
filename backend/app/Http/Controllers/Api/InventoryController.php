<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\InventoryItemResource;
use App\Http\Resources\InventoryTransactionResource;
use App\Services\InventoryService;
use Illuminate\Http\Request;

class InventoryController extends Controller
{
    public function __construct(private InventoryService $inventoryService) {}

    public function index()
    {
        $items = $this->inventoryService->getInventoryItems();

        return InventoryItemResource::collection($items);
    }

    public function adjust(Request $request)
    {
        $validated = $request->validate([
            'warehouse_id' => 'required|exists:warehouses,id',
            'ingredient_id' => 'required|exists:ingredients,id',
            'quantity' => 'required|numeric',
            'type' => 'required|in:ADJUSTMENT,WASTE,EXPIRED,MANUAL',
            'remark' => 'nullable|string',
        ]);

        try {
            $item = $this->inventoryService->adjustStock(
                $validated['warehouse_id'],
                $validated['ingredient_id'],
                $validated['quantity'],
                $validated['type'],
                $validated['remark'] ?? null
            );

            return new InventoryItemResource($item->load(['warehouse', 'ingredient']));
        } catch (\Exception $e) {
            return response()->json(['message' => $e->getMessage()], 422);
        }
    }

    public function transfer(Request $request)
    {
        $validated = $request->validate([
            'from_warehouse_id' => 'required|exists:warehouses,id',
            'to_warehouse_id' => 'required|exists:warehouses,id|different:from_warehouse_id',
            'ingredient_id' => 'required|exists:ingredients,id',
            'quantity' => 'required|numeric|min:0.01',
            'remark' => 'nullable|string',
        ]);

        try {
            $result = $this->inventoryService->transferStock(
                $validated['from_warehouse_id'],
                $validated['to_warehouse_id'],
                $validated['ingredient_id'],
                $validated['quantity'],
                $validated['remark'] ?? null
            );

            return response()->json([
                'from_item' => new InventoryItemResource($result['from_item']->load(['warehouse', 'ingredient'])),
                'to_item' => new InventoryItemResource($result['to_item']->load(['warehouse', 'ingredient'])),
            ]);
        } catch (\Exception $e) {
            return response()->json(['message' => $e->getMessage()], 422);
        }
    }

    public function transactions()
    {
        $transactions = $this->inventoryService->getTransactions();

        return InventoryTransactionResource::collection($transactions);
    }
}
