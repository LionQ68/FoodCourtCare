<?php

namespace App\Services;

use App\Models\Ingredient;
use Illuminate\Support\Str;

class UsdaIngredientMatcher
{
    public function __construct(
        private UsdaFoodDataCentralClient $client,
        private ThaiFcdIngredientMatcher $nameMatcher,
    ) {}

    public function match(Ingredient $ingredient, bool $refresh = false): array
    {
        $catalog = $this->client->catalog($refresh);
        $override = config('usda.overrides.'.mb_strtolower(trim($ingredient->name)));
        if (is_array($override)) {
            $food = collect($catalog)->firstWhere('fdc_id', (string) $override['fdc_id']);
            if (! $food || strcasecmp($food['name'], (string) $override['expected_name']) !== 0) {
                return $this->unmatched(
                    $ingredient,
                    'ambiguous',
                    'The curated USDA FDC ID is missing or no longer has the reviewed description.'
                );
            }

            return $this->matched(
                $ingredient,
                $food,
                1.0,
                'curated_usda_override',
                (string) $override['name_th'],
                (string) $override['reason']
            );
        }

        $queryTokens = $this->contentTokens($ingredient->name);
        $ranked = collect($catalog)
            ->filter(fn (array $food) => $this->isEligible($ingredient->name, $queryTokens, $food['name']))
            ->map(function (array $food) use ($ingredient) {
                $food['score'] = $this->score($ingredient->name, $food['name'], $food['data_type']);

                return $food;
            })
            ->sortByDesc('score')
            ->values();

        if ($ranked->isEmpty()) {
            return $this->unmatched(
                $ingredient,
                'not_found',
                'USDA datasets returned no strict candidate containing all significant English-name tokens.',
                $this->broadCandidates($ingredient->name, $catalog)
            );
        }

        $best = $ranked->first();
        $runnerUp = $ranked->get(1);
        $minimumScore = (float) config('usda.minimum_match_score', 0.82);
        $minimumMargin = (float) config('usda.minimum_margin', 0.05);
        $margin = $runnerUp ? $best['score'] - $runnerUp['score'] : 1.0;

        if ($best['score'] < $minimumScore) {
            return $this->unmatched(
                $ingredient,
                'not_found',
                sprintf('Best USDA candidate "%s" scored %.3f, below the %.2f threshold.', $best['name'], $best['score'], $minimumScore),
                $ranked->take(5)->all()
            );
        }

        if ($margin < $minimumMargin) {
            return $this->unmatched(
                $ingredient,
                'ambiguous',
                sprintf('Top USDA candidates are too close (margin %.3f; required %.3f).', $margin, $minimumMargin),
                $ranked->take(5)->all()
            );
        }

        return $this->matched(
            $ingredient,
            $best,
            round((float) $best['score'], 4),
            'automatic_usda_fallback',
            (string) config("usda.translations.{$best['fdc_id']}", $ingredient->name_th),
            'All significant name tokens matched an official USDA record and passed the strict score and margin.',
            $ranked->take(5)->all()
        );
    }

    private function matched(
        Ingredient $ingredient,
        array $food,
        float $score,
        string $method,
        string $nameTh,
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
            'source' => 'USDA',
            'source_record_id' => $food['fdc_id'],
            'source_data_type' => $food['data_type'],
            'source_release' => $food['release'],
            'proposed_name' => $food['name'],
            'proposed_name_th' => $nameTh,
            'source_url' => $food['source_url'],
            'nutrients' => $this->client->expandNutrients($food['nutrients']),
            'candidates' => $this->candidateSummaries($candidates),
        ];
    }

    public function score(string $ingredientName, string $candidateName, string $dataType = ''): float
    {
        $queryTokens = $this->contentTokens($ingredientName);
        $candidateTokens = $this->contentTokens($candidateName);
        if ($queryTokens === [] || $candidateTokens === []) {
            return 0.0;
        }

        $recall = count(array_intersect($queryTokens, $candidateTokens)) / count($queryTokens);
        $extraCount = max(0, count(array_diff($candidateTokens, $queryTokens)));
        $score = ($recall * 0.70) + ($this->nameMatcher->score($ingredientName, $candidateName) * 0.22);
        $normalizedCandidate = $this->normalize($candidateName);
        if (preg_match('/\b(raw|fresh|uncooked)\b/', $normalizedCandidate)) {
            $score += 0.12;
        } elseif (preg_match('/\b(cooked|fried|boiled|roasted|baked|grilled|canned|pickled)\b/', $normalizedCandidate)) {
            $score -= 0.14;
        }
        if (strcasecmp($dataType, 'Foundation') === 0) {
            $score += 0.025;
        }
        $queryPhrase = implode(' ', $queryTokens);
        $candidatePhrase = implode(' ', $candidateTokens);
        if ($queryPhrase !== '' && str_contains($candidatePhrase, $queryPhrase)) {
            $score += 0.06;
        }
        $score -= min(0.12, max(0, $extraCount - 4) * 0.012);

        return max(0.0, min(1.0, $score));
    }

    private function isEligible(string $ingredientName, array $queryTokens, string $candidateName): bool
    {
        if ($queryTokens === []) {
            return false;
        }

        $candidateTokens = $this->contentTokens($candidateName);
        if (array_diff($queryTokens, $candidateTokens) !== []) {
            return false;
        }

        $queryPreparation = $this->preparationStates($ingredientName);
        $candidatePreparation = $this->preparationStates($candidateName);
        if ($queryPreparation !== []) {
            $freshOnly = array_diff($queryPreparation, ['fresh', 'raw']) === [];
            $compatibleFresh = $freshOnly && ($candidatePreparation === [] || array_intersect(['fresh', 'raw', 'uncooked'], $candidatePreparation) !== []);
            if (! $compatibleFresh && array_intersect($queryPreparation, $candidatePreparation) === []) {
                return false;
            }
        }

        $allowedExtraTokens = config('usda.allowed_extra_tokens', []);
        if (array_intersect($queryTokens, ['beef', 'chicken', 'pork', 'turkey', 'duck', 'fish', 'crab', 'shrimp', 'meat']) !== []) {
            $allowedExtraTokens[] = 'meat';
        }

        $extraIdentity = array_diff(
            $candidateTokens,
            $queryTokens,
            $allowedExtraTokens,
            config('thaifcd.preparation_terms', [])
        );

        return $extraIdentity === [];
    }

    private function preparationStates(string $value): array
    {
        return array_values(array_intersect(
            explode(' ', $this->normalize($value)),
            config('thaifcd.preparation_terms', [])
        ));
    }

    private function contentTokens(string $value): array
    {
        $stopWords = [...config('thaifcd.search_stop_words', []), 'brand', 'type'];

        return collect(explode(' ', $this->normalize($value)))
            ->filter(fn ($token) => mb_strlen($token) >= 2 && ! in_array($token, $stopWords, true))
            ->map(fn ($token) => Str::singular($token))
            ->unique()
            ->values()
            ->all();
    }

    private function normalize(string $value): string
    {
        return trim((string) preg_replace('/[^a-z0-9]+/u', ' ', mb_strtolower($value)));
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
            'source' => 'USDA',
            'source_record_id' => null,
            'source_data_type' => null,
            'source_release' => null,
            'proposed_name' => null,
            'proposed_name_th' => null,
            'source_url' => null,
            'nutrients' => [],
            'candidates' => $this->candidateSummaries($candidates),
        ];
    }

    private function candidateSummaries(array $candidates): array
    {
        return collect($candidates)
            ->map(fn (array $candidate) => collect($candidate)->except('nutrients')->all())
            ->all();
    }

    private function broadCandidates(string $ingredientName, array $catalog): array
    {
        $queryTokens = $this->contentTokens($ingredientName);

        return collect($catalog)
            ->filter(fn (array $food) => array_intersect($queryTokens, $this->contentTokens($food['name'])) !== [])
            ->map(function (array $food) use ($ingredientName) {
                $food['score'] = $this->score($ingredientName, $food['name'], $food['data_type']);

                return $food;
            })
            ->sortByDesc('score')
            ->take(5)
            ->map(fn (array $candidate) => collect($candidate)->except('nutrients')->all())
            ->values()
            ->all();
    }
}
