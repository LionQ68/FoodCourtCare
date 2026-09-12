<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class KitchenLiveResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'current_queue' => KitchenTicketResource::collection($this->resource['current_queue']),
            'estimated_wait' => (int) $this->resource['estimated_wait'],
            'current_ticket' => $this->resource['current_ticket'] ? new KitchenTicketResource($this->resource['current_ticket']) : null,
            'cooking_count' => (int) $this->resource['cooking_count'],
            'ready_count' => (int) $this->resource['ready_count'],
            'average_cook_time' => (float) $this->resource['average_cook_time'],
        ];
    }
}
