<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class KitchenTicketResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $canonicalQueue = $this->order?->queue?->queue_number;
        $queueNumber = $canonicalQueue ?? $this->queue_number;
        $numericQueue = filter_var($queueNumber, FILTER_VALIDATE_INT);

        return [
            'id' => $this->id,
            'order_id' => $this->order_id,
            'vendor_id' => $this->vendor_id,
            'queue_number' => $queueNumber,
            'queue_display' => $numericQueue !== false
                ? 'Q-'.str_pad((string) $numericQueue, 3, '0', STR_PAD_LEFT)
                : (string) $queueNumber,
            'status' => $this->status,
            'priority' => $this->priority,
            'estimated_minutes' => $this->estimated_minutes,
            'started_at' => $this->started_at?->toIso8601String(),
            'finished_at' => $this->finished_at?->toIso8601String(),
            'served_at' => $this->served_at?->toIso8601String(),
            'notes' => $this->notes,
            'created_at' => $this->created_at?->toIso8601String(),
            'updated_at' => $this->updated_at?->toIso8601String(),
            'vendor' => new VendorResource($this->whenLoaded('vendor')),
            'order' => new OrderResource($this->whenLoaded('order')),
            'items' => KitchenTicketItemResource::collection($this->whenLoaded('items')),
        ];
    }
}
