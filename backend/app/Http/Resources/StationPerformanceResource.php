<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class StationPerformanceResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'station_id' => (int) $this->resource['station_id'],
            'name' => $this->resource['name'],
            'orders_processed' => (int) $this->resource['orders_processed'],
            'average_cooking_time' => (float) $this->resource['average_cooking_time'],
            'current_load' => (int) $this->resource['current_load'],
            'completed_today' => (int) $this->resource['completed_today'],
            'pending_today' => (int) $this->resource['pending_today'],
            'ready_today' => (int) $this->resource['ready_today'],
            'busy_percentage' => (float) $this->resource['busy_percentage'],
            'estimated_idle_time' => (int) $this->resource['estimated_idle_time'],
        ];
    }
}
