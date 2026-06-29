<?php

namespace App\Http\Controllers\Api\Operation;

use App\Http\Controllers\Controller;
use App\Http\Resources\OrderResource;
use App\Models\Order;
use App\Repositories\Contracts\OrderRepositoryInterface;
use App\Services\OrderService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class OrderController extends Controller
{
    private OrderService $orderService;
    private OrderRepositoryInterface $orderRepository;

    public function __construct(OrderService $orderService, OrderRepositoryInterface $orderRepository)
    {
        $this->orderService = $orderService;
        $this->orderRepository = $orderRepository;
    }

    public function index(Request $request): JsonResponse
    {
        return response()->json(OrderResource::collection($this->orderRepository->getHistory($request->user()->id)));
    }

    public function store(Request $request): JsonResponse
    {
        $order = $this->orderService->createOrder($request->user(), $request->all());
        return response()->json(new OrderResource($order->load(['items.menu', 'vendor'])), 201);
    }

    public function show(int $id): JsonResponse
    {
        $order = $this->orderRepository->find($id);
        return $order 
            ? response()->json(new OrderResource($order->load(['items.menu', 'vendor'])))
            : response()->json(['message' => 'Order not found'], 404);
    }

    public function cancel(int $id): JsonResponse
    {
        $order = $this->orderRepository->find($id);
        if (!$order) return response()->json(['message' => 'Order not found'], 404);
        
        if ($this->orderService->cancelOrder($order)) {
            return response()->json(['message' => 'Order cancelled successfully']);
        }
        return response()->json(['message' => 'Cannot cancel order in current status'], 400);
    }

    public function history(Request $request): JsonResponse
    {
        return $this->index($request);
    }
}
