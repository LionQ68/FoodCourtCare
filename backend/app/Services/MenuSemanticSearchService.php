<?php

namespace App\Services;

use App\Support\MenuNameNormalizer;

class MenuSemanticSearchService
{
    public function signals(string $menuName): array
    {
        $normalized = MenuNameNormalizer::normalize($menuName);
        $signals = [];
        foreach (config('menu_ingredient_suggestions.semantic_concepts', []) as $key => $concept) {
            $matched = [];
            foreach ($concept['terms'] as $term) {
                if (str_contains($normalized, MenuNameNormalizer::normalize($term))) {
                    $matched[] = $term;
                }
            }
            if ($matched !== []) {
                $signals[] = [
                    'key' => $key,
                    'label' => $concept['label'],
                    'matched_terms' => array_values(array_unique($matched)),
                ];
            }
        }

        return $signals;
    }

    public function rankProfiles(array $profiles, array $signals, ?string $preferredGroup = null): array
    {
        $signalKeys = array_column($signals, 'key');
        $ranked = [];
        $position = 0;
        foreach ($profiles as $key => $profile) {
            $overlap = array_values(array_intersect($signalKeys, $profile['semantic_tags'] ?? []));
            $groupScore = $preferredGroup !== null && ($profile['menu_group'] ?? null) === $preferredGroup
                ? 0.20
                : 0.0;
            $ranked[] = [
                'key' => $key,
                'profile' => $profile,
                'semantic_score' => count($overlap) * 0.15 + $groupScore,
                'matched_semantic_tags' => $overlap,
                'position' => $position,
            ];
            $position++;
        }

        usort($ranked, function (array $left, array $right): int {
            $score = $right['semantic_score'] <=> $left['semantic_score'];

            return $score !== 0 ? $score : $left['position'] <=> $right['position'];
        });

        return $ranked;
    }
}
