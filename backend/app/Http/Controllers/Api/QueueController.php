<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\QueueStatusRequest;
use App\Http\Resources\QueueLogResource;
use App\Http\Resources\QueueResource;
use App\Models\Order;
use App\Models\Queue;
use App\Services\QueueService;

class QueueController extends Controller
{
    public function __construct(private QueueService $queueService) {}

    public function byOrder(Order $order)
    {
        return new QueueResource($order->queue);
    }

    public function status(Queue $queue)
    {
        return response()->json(['status' => $queue->status]);
    }

    public function logs(Queue $queue)
    {
        return QueueLogResource::collection($queue->logs()->latest()->get());
    }

    public function estimate(Queue $queue)
    {
        return response()->json(['estimated_wait_minutes' => $queue->estimated_wait_minutes]);
    }

    public function updateStatus(QueueStatusRequest $request, Queue $queue)
    {
        return new QueueResource($this->queueService->changeStatus($queue, $request->validated('status'), $request->validated('note'), $request->user()->id));
    }
}
