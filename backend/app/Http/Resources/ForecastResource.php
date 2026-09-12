<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ForecastResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'vendor_id' => (int) $this->resource['vendor_id'],
            'next_hour_tickets' => (float) $this->resource['next_hour_tickets'],
            'estimated_waiting' => (float) $this->resource['estimated_waiting'],
            'kitchen_load' => (float) $this->resource['kitchen_load'],
        ];
    }
}
