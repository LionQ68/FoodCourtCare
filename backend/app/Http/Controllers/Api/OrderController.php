<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\OrderRequest;
use App\Http\Requests\OrderStatusRequest;
use App\Http\Resources\OrderResource;
use App\Models\Order;
use App\Services\OrderService;
use Illuminate\Http\Request;

class OrderController extends Controller
{
    public function __construct(private OrderService $orderService) {}

    public function index(Request $request)
    {
        return OrderResource::collection($request->user()->orders()->with(['items.menu', 'vendor', 'queue', 'payment'])->latest()->paginate());
    }

    public function history(Request $request)
    {
        return OrderResource::collection($request->user()->orders()->whereIn('status', ['completed', 'cancelled'])->latest()->paginate());
    }

    public function show(Order $order)
    {
        return new OrderResource($order->load(['items.menu', 'vendor', 'queue.logs', 'payment', 'statusLogs']));
    }

    public function store(OrderRequest $request)
    {
        return new OrderResource($this->orderService->create($request->user()->id, $request->validated()));
    }

    public function cancel(Request $request, Order $order)
    {
        return new OrderResource($this->orderService->changeStatus($order, 'cancelled', 'Cancelled by customer', $request->user()->id));
    }

    public function status(OrderStatusRequest $request, Order $order)
    {
        return new OrderResource($this->orderService->changeStatus($order, $request->validated('status'), $request->validated('note'), $request->user()->id));
    }
}
