<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class MeasurementUnitResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'symbol' => $this->symbol,
            'base_unit' => $this->base_unit,
            'conversion_factor' => $this->conversion_factor,
            'is_active' => $this->is_active,
        ];
    }
}
