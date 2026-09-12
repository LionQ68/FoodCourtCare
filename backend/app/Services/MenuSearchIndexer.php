<?php

namespace App\Services;

use App\Models\Food;
use App\Models\FoodSearchTerm;
use App\Support\MenuNameNormalizer;

class MenuSearchIndexer
{
    public function index(Food $food): void
    {
        $terms = $this->termsForName($food->name);

        $food->searchTerms()->delete();
        foreach ($terms as $term => $metadata) {
            $food->searchTerms()->create([
                'term' => $term,
                'term_type' => $metadata['type'],
                'weight' => $metadata['weight'],
            ]);
        }
    }

    public function termsForName(string $name): array
    {
        $normalized = MenuNameNormalizer::normalize($name);
        $terms = [];
        if ($normalized !== '') {
            $terms[$normalized] = ['type' => 'full_name', 'weight' => 1.00];
        }

        foreach (config('menu_ingredient_suggestions.base_rules', []) as $rule) {
            $this->addMatchedRule($terms, $normalized, $rule, 'base', 0.70);
        }
        foreach (config('menu_ingredient_suggestions.protein_rules', []) as $rule) {
            $this->addMatchedRule($terms, $normalized, $rule, 'protein', 0.90);
            if ($this->ruleMatches($normalized, $rule) && isset($rule['family'])) {
                $family = MenuNameNormalizer::normalize($rule['family']);
                $terms[$family] = ['type' => 'protein_family', 'weight' => 0.80];
            }
        }
        foreach (config('menu_ingredient_suggestions.profiles', []) as $profile) {
            foreach ($profile['aliases'] as $alias) {
                if (str_contains($normalized, MenuNameNormalizer::normalize($alias))) {
                    $term = MenuNameNormalizer::normalize($profile['label']);
                    $terms[$term] = ['type' => 'profile', 'weight' => 1.00];
                    break;
                }
            }
        }

        return $terms;
    }

    public function indexedFoodIds(array $terms, int $vendorId, int $limit = 30): array
    {
        $terms = array_values(array_unique(array_filter(array_map(
            fn ($term) => MenuNameNormalizer::normalize((string) $term),
            $terms
        ))));
        if ($terms === []) {
            return [];
        }

        return FoodSearchTerm::query()
            ->selectRaw('food_search_terms.food_id, SUM(food_search_terms.weight) AS match_weight')
            ->whereIn('food_search_terms.term', $terms)
            ->whereHas('food.vendorMenus', fn ($query) => $query->where('vendor_id', $vendorId))
            ->groupBy('food_search_terms.food_id')
            ->havingRaw('COUNT(DISTINCT food_search_terms.term) = ?', [count($terms)])
            ->orderByDesc('match_weight')
            ->limit($limit)
            ->pluck('food_search_terms.food_id')
            ->map(fn ($id) => (int) $id)
            ->all();
    }

    private function addMatchedRule(
        array &$terms,
        string $normalizedName,
        array $rule,
        string $type,
        float $weight
    ): void {
        foreach ($rule['terms'] as $alias) {
            if (str_contains($normalizedName, MenuNameNormalizer::normalize($alias))) {
                $term = MenuNameNormalizer::normalize($rule['label']);
                $terms[$term] = ['type' => $type, 'weight' => $weight];

                return;
            }
        }
    }

    private function ruleMatches(string $normalizedName, array $rule): bool
    {
        foreach ($rule['terms'] as $alias) {
            if (str_contains($normalizedName, MenuNameNormalizer::normalize($alias))) {
                return true;
            }
        }

        return false;
    }
}
