<?php

namespace App\Services;

use App\Models\Ingredient;
use Illuminate\Support\Str;

class ThaiFcdIngredientMatcher
{
    public function __construct(private ThaiFcdClient $client) {}

    public function match(Ingredient $ingredient, bool $refresh = false): array
    {
        $normalizedName = $this->normalize($ingredient->name);
        $override = config("thaifcd.overrides.{$normalizedName}");
        if (is_array($override)) {
            $food = $this->client->food((string) $override['food_id'], $refresh);
            $expected = $this->normalize((string) $override['expected_name']);
            if ($this->normalize((string) $food['name']) !== $expected) {
                return $this->unmatched($ingredient, 'ambiguous', 'The curated ThaiFCD food ID no longer has the expected name.');
            }

            return $this->matched($ingredient, $food, 1.0, 'curated_override', (string) $override['reason']);
        }

        $candidates = [];
        foreach ($this->searchTerms($ingredient->name) as $term) {
            foreach ($this->client->search($term, $refresh) as $candidate) {
                $candidates[$candidate['food_id']] = $candidate;
            }
        }

        if ($candidates === []) {
            return $this->unmatched($ingredient, 'not_found', 'ThaiFCD returned no candidates for the English name or its significant terms.');
        }

        $ranked = collect($candidates)
            ->map(function (array $candidate) use ($ingredient) {
                $candidate['score'] = $this->score($ingredient->name, $candidate['name']);

                return $candidate;
            })
            ->sortByDesc('score')
            ->values();

        $best = $ranked->first();
        $runnerUp = $ranked->get(1);
        $minimumScore = (float) config('thaifcd.minimum_match_score', 0.84);
        $minimumMargin = (float) config('thaifcd.minimum_margin', 0.08);
        $margin = $runnerUp ? $best['score'] - $runnerUp['score'] : 1.0;

        if ($best['score'] < $minimumScore) {
            return $this->unmatched(
                $ingredient,
                'not_found',
                sprintf('Best candidate "%s" scored %.3f, below the %.2f threshold.', $best['name'], $best['score'], $minimumScore),
                $ranked->take(5)->all()
            );
        }

        if ($margin < $minimumMargin) {
            return $this->unmatched(
                $ingredient,
                'ambiguous',
                sprintf('Top candidates are too close (margin %.3f; required %.2f).', $margin, $minimumMargin),
                $ranked->take(5)->all()
            );
        }

        $food = $this->client->food((string) $best['food_id'], $refresh);

        return $this->matched(
            $ingredient,
            $food,
            round((float) $best['score'], 4),
            'automatic',
            'English-name tokens and preparation state passed the strict threshold.',
            $ranked->take(5)->all()
        );
    }

    public function score(string $ingredientName, string $candidateName): float
    {
        $query = $this->normalize($ingredientName);
        $candidate = $this->normalize($candidateName);
        $queryTokens = $this->contentTokens($query);
        $candidateTokens = $this->contentTokens($candidate);

        if ($queryTokens === [] || $candidateTokens === []) {
            return 0.0;
        }

        $intersection = array_values(array_intersect($queryTokens, $candidateTokens));
        $union = array_values(array_unique([...$queryTokens, ...$candidateTokens]));
        $recall = count($intersection) / count($queryTokens);
        $jaccard = count($intersection) / max(1, count($union));
        $levenshtein = levenshtein($query, $candidate);
        $stringSimilarity = 1 - ($levenshtein / max(1, max(strlen($query), strlen($candidate))));

        $score = ($recall * 0.58) + ($jaccard * 0.24) + (max(0, $stringSimilarity) * 0.10);
        if ($query === $candidate) {
            $score += 0.18;
        } elseif ($this->sameTokenSet($queryTokens, $candidateTokens)) {
            // ThaiFCD often reverses names ("Oyster sauce" -> "Sauce, oyster").
            $score += 0.14;
        } elseif (str_contains($candidate, $query)) {
            $score += 0.08;
        }

        $queryPreparation = $this->preparationStates($query);
        $candidatePreparation = $this->preparationStates($candidate);
        if ($queryPreparation !== []) {
            $score += array_intersect($queryPreparation, $candidatePreparation) !== [] ? 0.10 : -0.32;
        } elseif (array_intersect(['raw', 'fresh'], $candidatePreparation) !== []) {
            $score += 0.10;
        } elseif ($candidatePreparation !== []) {
            $score -= 0.18;
        }

        // A menu or mixed dish containing the ingredient must not replace a raw ingredient.
        $mixedDishTerms = ['rice', 'soup', 'curry', 'salad', 'dish', 'with', 'sauce'];
        if (array_intersect($mixedDishTerms, $candidateTokens) !== []
            && array_intersect($mixedDishTerms, $queryTokens) === []) {
            $score -= 0.22;
        }

        // Do not silently choose a species or anatomical part that the source
        // ingredient did not specify. Those rows belong in the review report.
        $specificityTerms = [
            'flower', 'root', 'leaf', 'leaves', 'seed', 'skin', 'yolk', 'white',
            'whole', 'ground', 'splendid', 'jungle', 'crocodile', 'duck', 'hen',
        ];
        $extraSpecificity = array_diff(
            array_intersect($specificityTerms, $candidateTokens),
            $queryTokens
        );
        if ($extraSpecificity !== []) {
            $score -= 0.24;
        }

        if (count($queryTokens) === 1 && count(array_diff($candidateTokens, $queryTokens)) > 0) {
            $score -= 0.12;
        }

        return max(0.0, min(1.0, $score));
    }

    private function searchTerms(string $name): array
    {
        $normalized = $this->normalize($name);
        $stopWords = config('thaifcd.search_stop_words', []);
        $tokens = collect(explode(' ', $normalized))
            ->filter(fn ($token) => mb_strlen($token) >= 3 && ! in_array($token, $stopWords, true))
            ->map(fn ($token) => Str::singular($token))
            ->unique()
            ->sortByDesc(fn ($token) => mb_strlen($token))
            ->values();

        return collect([$name])
            ->merge($tokens->take(3))
            ->map(fn ($term) => trim((string) $term))
            ->filter()
            ->unique(fn ($term) => mb_strtolower($term))
            ->values()
            ->all();
    }

    private function contentTokens(string $name): array
    {
        $preparationTerms = config('thaifcd.preparation_terms', []);

        return collect(explode(' ', $name))
            ->filter(fn ($token) => $token !== '' && ! in_array($token, $preparationTerms, true))
            ->map(fn ($token) => Str::singular($token))
            ->unique()
            ->values()
            ->all();
    }

    private function preparationStates(string $name): array
    {
        $tokens = explode(' ', $name);

        return array_values(array_intersect(config('thaifcd.preparation_terms', []), $tokens));
    }

    private function sameTokenSet(array $left, array $right): bool
    {
        sort($left);
        sort($right);

        return $left === $right;
    }

    private function normalize(string $value): string
    {
        $value = mb_strtolower(trim($value));
        $value = str_replace(['&', '/'], [' and ', ' '], $value);

        return trim((string) preg_replace('/[^a-z0-9]+/u', ' ', $value));
    }

    private function matched(
        Ingredient $ingredient,
        array $food,
        float $score,
        string $method,
        string $reason,
        array $candidates = []
    ): array {
        return [
            'ingredient_id' => $ingredient->id,
            'original_name' => $ingredient->name,
            'original_name_th' => $ingredient->name_th,
            'status' => 'matched',
            'match_method' => $method,
            'match_score' => $score,
            'reason' => $reason,
            'food_id' => $food['food_id'],
            'food_code' => $food['food_code'],
            'proposed_name' => $food['name'],
            'proposed_name_th' => $food['name_th'],
            'scientific_name' => $food['scientific_name'],
            'source_url' => $food['source_url'],
            'nutrients' => $this->client->selectedNutrients($food),
            'candidates' => $candidates,
        ];
    }

    private function unmatched(Ingredient $ingredient, string $status, string $reason, array $candidates = []): array
    {
        return [
            'ingredient_id' => $ingredient->id,
            'original_name' => $ingredient->name,
            'original_name_th' => $ingredient->name_th,
            'status' => $status,
            'match_method' => null,
            'match_score' => null,
            'reason' => $reason,
            'food_id' => null,
            'food_code' => null,
            'proposed_name' => null,
            'proposed_name_th' => null,
            'scientific_name' => null,
            'source_url' => null,
            'nutrients' => [],
            'candidates' => $candidates,
        ];
    }
}
