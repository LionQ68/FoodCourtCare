<?php

namespace App\Http\Resources;

use Illuminate\Http\Resources\Json\JsonResource;

class HealthProfileResource extends JsonResource
{
    public function toArray($request): array
    {
        if (is_null($this->resource)) {
            return [];
        }

        return [
            'age' => $this->age,
            'weight' => $this->weight,
            'height' => $this->height,
            'bmi' => $this->bmi,
            'gender' => $this->gender,
            'activity_level' => $this->activity_level,
            'notes' => $this->notes,
            'updated_at' => $this->updated_at,
        ];
    }
}
