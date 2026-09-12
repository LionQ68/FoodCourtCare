<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class KitchenDashboardResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'tickets_today' => (int) $this->resource['tickets_today'],
            'cooking' => (int) $this->resource['cooking'],
            'ready' => (int) $this->resource['ready'],
            'served' => (int) $this->resource['served'],
            'cancelled' => (int) $this->resource['cancelled'],
            'average_cook_time' => (float) $this->resource['average_cook_time'],
            'average_waiting_time' => (float) $this->resource['average_waiting_time'],
            'top_busy_vendors' => $this->resource['top_busy_vendors'],
            'top_busy_stations' => $this->resource['top_busy_stations'],
        ];
    }
}
