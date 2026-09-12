<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\PurchaseOrderResource;
use App\Models\PurchaseOrder;
use App\Services\PurchaseOrderService;
use Illuminate\Http\Request;

class PurchaseOrderController extends Controller
{
    public function __construct(private PurchaseOrderService $poService) {}

    public function index()
    {
        $orders = $this->poService->getAll();

        return PurchaseOrderResource::collection($orders);
    }

    public function show(int $id)
    {
        $order = $this->poService->find($id);

        return new PurchaseOrderResource($order);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'supplier_id' => 'required|exists:suppliers,id',
            'warehouse_id' => 'required|exists:warehouses,id',
            'discount' => 'nullable|numeric|min:0',
            'tax' => 'nullable|numeric|min:0',
            'notes' => 'nullable|string',
            'items' => 'required|array|min:1',
            'items.*.ingredient_id' => 'required|exists:ingredients,id',
            'items.*.quantity' => 'required|numeric|min:0.01',
            'items.*.unit_cost' => 'required|numeric|min:0.00',
        ]);

        $po = $this->poService->createPO($validated);

        return new PurchaseOrderResource($po);
    }

    public function update(Request $request, int $id)
    {
        $validated = $request->validate([
            'status' => 'required|in:APPROVED,CANCELLED',
        ]);

        if ($validated['status'] === 'APPROVED') {
            $po = $this->poService->approvePO($id);
        } else {
            $po = PurchaseOrder::query()->findOrFail($id);
            $po->update(['status' => 'CANCELLED']);
        }

        return new PurchaseOrderResource($po->load(['items.ingredient', 'supplier', 'warehouse']));
    }

    public function receive(Request $request, int $id)
    {
        $validated = $request->validate([
            'items' => 'required|array',
            'items.*.ingredient_id' => 'required|exists:ingredients,id',
            'items.*.quantity' => 'required|numeric|min:0.00',
            'notes' => 'nullable|string',
        ]);

        $receivedMap = [];
        foreach ($validated['items'] as $item) {
            $receivedMap[(int) $item['ingredient_id']] = (float) $item['quantity'];
        }

        try {
            $po = $this->poService->receiveGoods($id, $receivedMap, $validated['notes'] ?? null);

            return new PurchaseOrderResource($po);
        } catch (\Exception $e) {
            return response()->json(['message' => $e->getMessage()], 422);
        }
    }

    public function destroy(int $id)
    {
        $po = PurchaseOrder::query()->findOrFail($id);
        if ($po->status !== 'PENDING') {
            return response()->json(['message' => 'ไม่สามารถลบใบสั่งซื้อที่ไม่ได้อยู่ในสถานะรอดำเนินการได้'], 422);
        }
        $po->delete();

        return response()->noContent();
    }
}
