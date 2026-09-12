<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class VendorPerformanceResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'vendor_id' => (int) $this->resource['vendor_id'],
            'average_preparation_time' => (float) $this->resource['average_preparation_time'],
            'average_waiting_time' => (float) $this->resource['average_waiting_time'],
            'completion_percentage' => (float) $this->resource['completion_percentage'],
            'cancellation_percentage' => (float) $this->resource['cancellation_percentage'],
            'revenue' => (float) $this->resource['revenue'],
            'tickets_count' => (int) $this->resource['tickets_count'],
            'average_items_per_ticket' => (float) $this->resource['average_items_per_ticket'],
            'average_queue_length' => (float) $this->resource['average_queue_length'],
            'maximum_queue_length' => (float) $this->resource['maximum_queue_length'],
            'peak_period' => $this->resource['peak_period'],
        ];
    }
}
