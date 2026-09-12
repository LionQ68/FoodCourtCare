<?php

namespace App\Services;

use App\Models\Menu;
use App\Support\MenuNameNormalizer;

class ManualMealMenuSearchService
{
    public function search(string $query, int $page, int $perPage = 20): array
    {
        return $this->searchMenus($query, $page, $perPage, false, true);
    }

    /**
     * Fuzzy-search the public menu catalogue while keeping the public visibility
     * rules in one place. The returned total is the number of ranked matches.
     */
    public function searchPublic(string $query, int $page, int $perPage = 15): array
    {
        return $this->searchMenus($query, $page, $perPage, true, false);
    }

    private function searchMenus(
        string $query,
        int $page,
        int $perPage,
        bool $availableOnly,
        bool $nutritionOnly
    ): array {
        $normalizedQuery = MenuNameNormalizer::normalize($query);
        $base = Menu::query()->with([
            'vendor', 'food.category', 'food.nutrition',
            'food.activeRecipe.ingredients.ingredient.category', 'tasteTags', 'allergens',
        ])->where('approval_status', 'approved');

        if ($availableOnly) {
            $base->where('is_available', true);
        }
        if ($nutritionOnly) {
            $base->whereHas('food.nutrition');
        }

        if ($normalizedQuery === '') {
            $paginator = $base->orderByDesc('id')->paginate($perPage, ['*'], 'page', $page);

            return [$paginator->getCollection(), $paginator->hasMorePages(), $paginator->total()];
        }

        $grams = array_slice($this->ngrams($normalizedQuery, 2), 0, 12);
        $candidates = (clone $base)->whereHas('food', function ($food) use ($query, $grams) {
            $food->where('name', 'like', '%'.$query.'%')
                ->orWhere(function ($fuzzy) use ($grams) {
                    foreach ($grams as $gram) {
                        $fuzzy->orWhere('name', 'like', '%'.$gram.'%');
                    }
                });
        })->limit(500)->get();

        $ranked = $candidates->map(fn (Menu $menu) => [
            'menu' => $menu,
            'score' => $this->similarity($normalizedQuery, MenuNameNormalizer::normalize($menu->food->name)),
        ])->filter(fn (array $candidate) => $candidate['score'] >= 0.28)
            ->sortByDesc('score')->values();
        $offset = ($page - 1) * $perPage;
        $items = $ranked->slice($offset, $perPage)->map(function (array $candidate) {
            $candidate['menu']->setAttribute('search_score', round($candidate['score'], 4));

            return $candidate['menu'];
        })->values();

        return [$items, $ranked->count() > $offset + $perPage, $ranked->count()];
    }

    private function similarity(string $left, string $right): float
    {
        if ($left === $right) {
            return 1.0;
        }
        if (str_contains($left, $right) || str_contains($right, $left)) {
            return 0.85 + (0.15 * min(mb_strlen($left), mb_strlen($right)) / max(mb_strlen($left), mb_strlen($right)));
        }
        $maxLength = max(mb_strlen($left), mb_strlen($right));
        $edit = $maxLength > 0 ? 1 - ($this->unicodeDistance($left, $right) / $maxLength) : 0;

        return max(0, (0.7 * $this->dice($left, $right)) + (0.3 * $edit));
    }

    private function dice(string $left, string $right): float
    {
        $leftGrams = $this->ngrams($left, 2);
        $rightGrams = $this->ngrams($right, 2);
        if ($leftGrams === [] || $rightGrams === []) {
            return $left === $right ? 1.0 : 0.0;
        }
        $counts = array_count_values($leftGrams);
        $intersection = 0;
        foreach ($rightGrams as $gram) {
            if (($counts[$gram] ?? 0) > 0) {
                $intersection++;
                $counts[$gram]--;
            }
        }

        return (2 * $intersection) / (count($leftGrams) + count($rightGrams));
    }

    private function ngrams(string $value, int $size): array
    {
        $length = mb_strlen($value);
        if ($length <= $size) {
            return $value === '' ? [] : [$value];
        }
        $grams = [];
        for ($index = 0; $index <= $length - $size; $index++) {
            $grams[] = mb_substr($value, $index, $size);
        }

        return array_values(array_unique($grams));
    }

    private function unicodeDistance(string $left, string $right): int
    {
        $a = preg_split('//u', $left, -1, PREG_SPLIT_NO_EMPTY) ?: [];
        $b = preg_split('//u', $right, -1, PREG_SPLIT_NO_EMPTY) ?: [];
        $previous = range(0, count($b));
        foreach ($a as $i => $leftCharacter) {
            $current = [$i + 1];
            foreach ($b as $j => $rightCharacter) {
                $current[] = min($current[$j] + 1, $previous[$j + 1] + 1,
                    $previous[$j] + ($leftCharacter === $rightCharacter ? 0 : 1));
            }
            $previous = $current;
        }

        return $previous[count($b)];
    }
}
