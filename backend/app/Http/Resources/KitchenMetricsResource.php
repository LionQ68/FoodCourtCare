<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class KitchenMetricsResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'orders_count' => (int) $this->resource['orders_count'],
            'served_count' => (int) $this->resource['served_count'],
            'cancelled_count' => (int) $this->resource['cancelled_count'],
            'average_wait_time' => (float) $this->resource['average_wait_time'],
            'average_cook_time' => (float) $this->resource['average_cook_time'],
            'average_queue_time' => (float) $this->resource['average_queue_time'],
            'peak_hour' => $this->resource['peak_hour'],
        ];
    }
}
