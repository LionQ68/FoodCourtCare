<?php

namespace App\Http\Resources;

use Illuminate\Http\Resources\Json\JsonResource;

class HealthProfileResource extends JsonResource
{
    public function toArray($request): array
    {
        return [
            'age' => $this->age,
            'weight' => $this->weight,
            'height' => $this->height,
            'bmi' => $this->bmi,
            'updated_at' => $this->updated_at,
        ];
    }
}
