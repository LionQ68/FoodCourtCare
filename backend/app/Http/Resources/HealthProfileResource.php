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
            'sex_for_nutrition' => $this->sex_for_nutrition,
            'activity_level' => $this->activity_level,
            'notes' => $this->notes,
            'disease_profiles' => $this->user?->diseases?->map(fn ($disease) => [
                'disease_id' => $disease->id,
                'name' => $disease->name,
                'slug' => $disease->slug,
                'severity' => $disease->pivot?->severity,
                'stage_system' => $disease->pivot?->stage_system,
                'stage_code' => $disease->pivot?->stage_code,
                'secondary_stage_code' => $disease->pivot?->secondary_stage_code,
                'dialysis_status' => $disease->pivot?->dialysis_status,
                'clinician_confirmed' => (bool) $disease->pivot?->clinician_confirmed,
                'clinical_metadata' => $disease->pivot?->clinical_metadata
                    ? json_decode($disease->pivot->clinical_metadata, true)
                    : null,
            ])->values()->all() ?? [],
            'updated_at' => $this->updated_at,
        ];
    }
}
