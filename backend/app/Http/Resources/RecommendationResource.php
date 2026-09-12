<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class RecommendationResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $data = is_array($this->resource) ? $this->resource : [];
        $model = is_object($this->resource) ? $this->resource : null;

        $id = $data['id'] ?? $model?->id;
        $userId = $data['user_id'] ?? $model?->user_id;
        $menuId = $data['vendor_menu_id'] ?? $data['menu_id'] ?? $model?->vendor_menu_id;
        $reason = $data['reason'] ?? $model?->reason;
        $menu = $data['menu'] ?? ($model && method_exists($model, 'relationLoaded') && $model->relationLoaded('menu') ? $model->menu : null);

        return [
            'id' => $id,
            'user_id' => $userId,
            'menu_id' => $menuId,
            'reason' => $reason,
            'reasons' => $data['reasons'] ?? [$reason ?? 'ผ่านการกรองโรคประจำตัวและการแพ้อาหาร'],
            'warnings' => $data['warnings'] ?? [],
            'filter_basis' => $data['filter_basis'] ?? ['diseases', 'allergies'],
            'matched_conditions' => $data['matched_conditions'] ?? [],
            'score' => $data['score'] ?? null,
            'recommendation_score' => $data['recommendation_score'] ?? $data['score'] ?? null,
            'score_breakdown' => $data['score_breakdown'] ?? null,
            'ranking_basis' => $data['ranking_basis'] ?? [],
            'algorithm_version' => $data['algorithm_version'] ?? '13A-NutritionSuitabilityRank',
            'menu' => $menu ? new MenuResource($menu) : null,
            'created_at' => $data['created_at'] ?? $model?->created_at,
            'updated_at' => $data['updated_at'] ?? $model?->updated_at,
        ];
    }
}
