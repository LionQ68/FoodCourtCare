<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TrendAnalyticsResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'line_chart_ready_data' => $this->resource['line_chart_ready_data'],
            'bar_chart_ready_data' => $this->resource['bar_chart_ready_data'],
            'pie_chart_ready_data' => $this->resource['pie_chart_ready_data'],
        ];
    }
}
