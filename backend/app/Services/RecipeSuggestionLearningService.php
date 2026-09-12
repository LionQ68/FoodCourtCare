<?php

namespace App\Services;

use App\Models\RecipeSuggestionChoice;
use App\Support\MenuNameNormalizer;

class RecipeSuggestionLearningService
{
    public function __construct(private RecipeSuggestionAnalyticsService $analytics) {}

    public function recordSelection(
        int $vendorId,
        string $menuName,
        array $context,
        int $recipeId
    ): void {
        $candidateKey = trim((string) ($context['candidate_key'] ?? ''));
        if ($candidateKey === '') {
            return;
        }

        $normalizedName = MenuNameNormalizer::learningKey(
            (string) ($context['original_menu_name'] ?? $menuName)
        );
        if ($normalizedName === '') {
            return;
        }

        $lookupHash = hash('sha256', $normalizedName.'|'.$candidateKey);
        $choice = RecipeSuggestionChoice::query()->firstOrNew([
            'vendor_id' => $vendorId,
            'lookup_hash' => $lookupHash,
        ]);
        $choice->fill([
            'normalized_menu_name' => $normalizedName,
            'candidate_key' => $candidateKey,
            'candidate_name' => $context['candidate_name'] ?? null,
            'recipe_id' => $recipeId,
            'selection_count' => ($choice->exists ? $choice->selection_count : 0) + 1,
            'last_selected_at' => now(),
        ])->save();

        $sessionId = $context['session_id'] ?? null;
        if (is_string($sessionId) && $sessionId !== '') {
            $this->analytics->recordSaved($vendorId, $sessionId, $candidateKey);
        }
    }
}
