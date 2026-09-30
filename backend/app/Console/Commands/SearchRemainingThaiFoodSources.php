<?php

namespace App\Console\Commands;

use App\Models\Ingredient;
use App\Services\AnamaiThaiFcdClient;
use App\Services\ThaiFcdClient;
use App\Services\ThaiFcdIngredientMatcher;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;
use Throwable;

class SearchRemainingThaiFoodSources extends Command
{
    protected $signature = 'ingredients:thai-sources-search
        {report? : Prior nutrition-reference JSON report; defaults to the newest report}
        {--refresh : Ignore both Thai source caches}';

    protected $description = 'Search unresolved ingredients against INMU ThaiFCD and the Department of Health ThaiFCD without changing the database.';

    public function handle(
        ThaiFcdClient $inmu,
        AnamaiThaiFcdClient $anamai,
        ThaiFcdIngredientMatcher $scorer,
    ): int {
        $sourceReport = $this->resolveSourceReport();
        $payload = json_decode(Storage::disk('local')->get($sourceReport), true, 512, JSON_THROW_ON_ERROR);
        $unresolved = collect($payload['rows'] ?? [])->filter(
            fn (array $row) => in_array($row['status'] ?? null, ['ambiguous', 'not_found'], true)
        );
        if ($unresolved->isEmpty()) {
            $this->warn('The selected report has no ambiguous or not-found rows.');

            return self::SUCCESS;
        }

        $ingredients = Ingredient::query()
            ->whereIn('id', $unresolved->pluck('ingredient_id')->map(fn ($id) => (int) $id))
            ->get()
            ->keyBy('id');
        $refresh = (bool) $this->option('refresh');
        $this->info('Loading the complete INMU and Department of Health ThaiFCD catalogs...');
        $inmuCatalog = $inmu->catalog($refresh);
        $anamaiCatalog = $anamai->catalog($refresh);
        $this->info(sprintf('Catalogs loaded: INMU %d names, Department of Health %d foods.', count($inmuCatalog), count($anamaiCatalog)));
        $rows = [];
        $progress = $this->output->createProgressBar($unresolved->count());
        $progress->start();

        foreach ($unresolved as $previous) {
            $ingredient = $ingredients->get((int) $previous['ingredient_id']);
            if (! $ingredient) {
                $rows[] = [...$previous, 'search_status' => 'error', 'search_error' => 'Ingredient no longer exists.'];
                $progress->advance();
                continue;
            }

            try {
                $queries = $this->queries((string) $ingredient->name, (string) $ingredient->name_th);
                $candidates = [];
                foreach ($this->matchingCatalog($inmuCatalog, $queries) as [$candidate, $query]) {
                        $key = 'INMU:'.$candidate['food_id'];
                        $ranked = $this->candidate(
                            source: 'ThaiFCD-INMU',
                            candidate: $candidate,
                            query: $query,
                            ingredientName: (string) $ingredient->name,
                            ingredientNameTh: (string) $ingredient->name_th,
                            scorer: $scorer,
                            sourceUrl: $inmu->foodUrl((string) $candidate['food_id']),
                        );
                        if (! isset($candidates[$key]) || $ranked['score'] > $candidates[$key]['score']) {
                            $candidates[$key] = $ranked;
                        }
                }

                foreach ($this->matchingCatalog($anamaiCatalog, $queries) as [$candidate, $query]) {
                        $key = 'ANAMAI:'.$candidate['food_id'];
                        $ranked = $this->candidate(
                            source: 'ThaiFCD-ANAMAI',
                            candidate: $candidate,
                            query: $query,
                            ingredientName: (string) $ingredient->name,
                            ingredientNameTh: (string) $ingredient->name_th,
                            scorer: $scorer,
                            sourceUrl: (string) $candidate['source_url'],
                        );
                        $ranked['food_group'] = $candidate['food_group'];
                        $ranked['data_type'] = $candidate['data_type'];
                        if (! isset($candidates[$key]) || $ranked['score'] > $candidates[$key]['score']) {
                            $candidates[$key] = $ranked;
                        }
                    }

                $ranked = collect($candidates)->sort(function (array $left, array $right) {
                    $exactOrder = ((int) $right['exact_name']) <=> ((int) $left['exact_name']);

                    return $exactOrder !== 0 ? $exactOrder : $right['score'] <=> $left['score'];
                })->values();
                $top = $ranked->first();
                $runnerUp = $ranked->get(1);
                $classification = $this->classification($top, $runnerUp);
                $rows[] = [
                    'ingredient_id' => $ingredient->id,
                    'name' => $ingredient->name,
                    'name_th' => $ingredient->name_th,
                    'previous_status' => $previous['status'],
                    'search_status' => $classification,
                    'queries' => $queries,
                    'top_candidate' => $top,
                    'candidates' => $ranked->take(12)->all(),
                ];
            } catch (Throwable $error) {
                report($error);
                $rows[] = [
                    'ingredient_id' => $ingredient->id,
                    'name' => $ingredient->name,
                    'name_th' => $ingredient->name_th,
                    'previous_status' => $previous['status'],
                    'search_status' => 'error',
                    'search_error' => $error->getMessage(),
                    'queries' => [],
                    'top_candidate' => null,
                    'candidates' => [],
                ];
            }
            $progress->advance();
        }

        $progress->finish();
        $this->newLine(2);
        $counts = collect($rows)->countBy('search_status')->all();
        $stamp = now()->format('Ymd_His');
        $jsonPath = "nutrition_reference/reports/thai_sources_search_{$stamp}.json";
        $csvPath = "nutrition_reference/reports/thai_sources_search_{$stamp}.csv";
        $report = [
            'generated_at' => now()->toIso8601String(),
            'mode' => 'search_only_no_database_changes',
            'source_report' => $sourceReport,
            'sources' => [
                ['code' => 'ThaiFCD-INMU', 'url' => 'https://inmu.mahidol.ac.th/thaifcd/'],
                ['code' => 'ThaiFCD-ANAMAI', 'url' => 'https://thaifcd.anamai.moph.go.th/nss/index.php'],
            ],
            'counts' => $counts,
            'rows' => $rows,
        ];
        Storage::disk('local')->put($jsonPath, json_encode($report, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
        Storage::disk('local')->put($csvPath, $this->csv($rows));

        $this->table(
            ['Search result', 'Count'],
            collect(['exact', 'probable', 'needs_review', 'not_found', 'error'])
                ->map(fn ($status) => [$status, $counts[$status] ?? 0])->all()
        );
        $this->info("JSON report: storage/app/private/{$jsonPath}");
        $this->info("CSV report:  storage/app/private/{$csvPath}");
        $this->warn('Search only: no ingredient names or nutrition values were changed. Exact/probable candidates still require type and preparation review before import.');

        return ($counts['error'] ?? 0) > 0 ? self::FAILURE : self::SUCCESS;
    }

    private function resolveSourceReport(): string
    {
        $requested = trim((string) ($this->argument('report') ?? ''));
        if ($requested !== '') {
            $requested = str_replace('storage/app/private/', '', str_replace('\\', '/', $requested));
            if (! Storage::disk('local')->exists($requested)) {
                throw new RuntimeException("Report not found: {$requested}");
            }

            return $requested;
        }

        $latest = collect(Storage::disk('local')->files('nutrition_reference/reports'))
            ->filter(fn ($path) => preg_match('/nutrition_reference_report_\d{8}_\d{6}\.json$/', $path) === 1)
            ->sortDesc()
            ->first();
        if (! $latest) {
            throw new RuntimeException('No nutrition-reference report was found.');
        }

        return $latest;
    }

    private function queries(string $name, string $nameTh): array
    {
        $englishTokens = collect(preg_split('/[^a-z0-9]+/i', mb_strtolower($name)) ?: [])
            ->filter(fn ($token) => mb_strlen($token) >= 4 && ! in_array($token, config('thaifcd.search_stop_words', []), true))
            ->map(fn ($token) => Str::singular($token))
            ->take(3);
        $thaiVariants = collect([$nameTh])
            ->filter()
            ->flatMap(function ($value) {
                $withoutClassifier = preg_replace('/^(ใบ|เนื้อ|แผ่น|ผง|เม็ด|ดอก|เส้น|น้ำจิ้ม|น้ำ)/u', '', trim($value));

                return [$value, $withoutClassifier];
            });

        return collect([$name, $nameTh])
            ->merge($englishTokens)
            ->merge($thaiVariants)
            ->map(fn ($term) => trim((string) $term))
            ->filter(fn ($term) => mb_strlen($term) >= 2)
            ->unique(fn ($term) => mb_strtolower($term))
            ->values()
            ->all();
    }

    private function candidate(
        string $source,
        array $candidate,
        string $query,
        string $ingredientName,
        string $ingredientNameTh,
        ThaiFcdIngredientMatcher $scorer,
        string $sourceUrl,
    ): array {
        $candidateName = (string) $candidate['name'];
        [$candidateThai, $candidateEnglish] = $this->splitBilingualName($candidateName);
        $englishScore = $candidateEnglish !== null
            ? $scorer->score($ingredientName, $candidateEnglish)
            : $scorer->score($ingredientName, $candidateName);
        $thaiScore = $ingredientNameTh !== '' ? $this->thaiScore($ingredientNameTh, $candidateThai) : 0.0;
        $normalizedIngredientThai = $this->normalized($ingredientNameTh);
        $normalizedCandidateThai = $this->normalized($candidateThai);
        $thaiContainment = $normalizedIngredientThai !== '' && $normalizedCandidateThai !== ''
            && (str_contains($normalizedIngredientThai, $normalizedCandidateThai)
                || str_contains($normalizedCandidateThai, $normalizedIngredientThai));
        // Exact means the complete source name is identical. A fallback token
        // such as "eggplant" must never make a different species exact.
        $queryExact = $this->normalized($ingredientNameTh) !== ''
                && $this->normalized($ingredientNameTh) === $this->normalized($candidateThai)
            || ($candidateEnglish !== null
                && $this->normalized($ingredientName) === $this->normalized($candidateEnglish));

        return [
            'source' => $source,
            'food_id' => (string) $candidate['food_id'],
            'name' => $candidateName,
            'name_th' => $candidateThai,
            'name_en' => $candidateEnglish,
            'matched_query' => $query,
            'score' => round(max($englishScore, $thaiScore), 4),
            'english_score' => round($englishScore, 4),
            'thai_score' => round($thaiScore, 4),
            'thai_containment' => $thaiContainment,
            'preparation_conflict' => $this->preparationConflict($ingredientName.' '.$ingredientNameTh, $candidateName),
            'exact_name' => $queryExact,
            'source_url' => $sourceUrl,
        ];
    }

    private function matchingCatalog(array $catalog, array $queries): array
    {
        $matches = [];
        foreach ($catalog as $candidate) {
            $candidateName = $this->normalized((string) ($candidate['name'] ?? ''));
            if ($candidateName === '') {
                continue;
            }

            $bestQuery = null;
            $bestLength = 0;
            foreach ($queries as $query) {
                $normalizedQuery = $this->normalized($query);
                if ($normalizedQuery === '') {
                    continue;
                }
                if (str_contains($candidateName, $normalizedQuery) || str_contains($normalizedQuery, $candidateName)) {
                    $length = mb_strlen($normalizedQuery);
                    if ($length > $bestLength) {
                        $bestQuery = $query;
                        $bestLength = $length;
                    }
                }
            }

            if ($bestQuery !== null) {
                $matches[] = [$candidate, $bestQuery];
            }
        }

        return $matches;
    }

    private function classification(?array $top, ?array $runnerUp): string
    {
        if ($top === null) {
            return 'not_found';
        }
        if ($top['exact_name']) {
            return 'exact';
        }

        $margin = $runnerUp ? $top['score'] - $runnerUp['score'] : 1.0;
        if ($top['score'] >= 0.84
            && $margin >= 0.08
            && ! $top['preparation_conflict']
            && ($top['english_score'] >= 0.84 || $top['thai_containment'])) {
            return 'probable';
        }

        return 'needs_review';
    }

    private function thaiScore(string $query, string $candidate): float
    {
        $left = $this->normalized($query);
        $right = $this->normalized($candidate);
        if ($left === '' || $right === '') {
            return 0.0;
        }
        if ($left === $right) {
            return 1.0;
        }
        if (str_contains($left, $right) || str_contains($right, $left)) {
            return round(min(mb_strlen($left), mb_strlen($right)) / max(mb_strlen($left), mb_strlen($right)), 4);
        }

        similar_text($left, $right, $percent);

        return round($percent / 100, 4);
    }

    private function preparationConflict(string $ingredientName, string $candidateName): bool
    {
        $states = [
            'boiled', 'fried', 'deep fried', 'roasted', 'grilled', 'steamed', 'dried',
            'pickled', 'canned', 'cooked', 'fermented', 'smoked', 'salted', 'braised', 'baked',
            'ต้ม', 'ทอด', 'ย่าง', 'นึ่ง', 'แห้ง', 'ดอง', 'หมัก', 'รมควัน', 'เค็ม', 'ตุ๋น', 'อบ', 'สุก',
        ];
        $ingredient = mb_strtolower($ingredientName);
        $candidate = mb_strtolower($candidateName);

        foreach ($states as $state) {
            if (str_contains($candidate, $state) && ! str_contains($ingredient, $state)) {
                return true;
            }
            if (str_contains($ingredient, $state) && ! str_contains($candidate, $state)) {
                return true;
            }
        }

        return false;
    }

    private function splitBilingualName(string $name): array
    {
        if (preg_match('/^(.*?)\s*\(([^()]*)\)\s*$/u', trim($name), $matches) === 1) {
            return [trim($matches[1]), trim($matches[2]) ?: null];
        }

        $containsThai = preg_match('/\p{Thai}/u', $name) === 1;

        return $containsThai ? [trim($name), null] : ['', trim($name)];
    }

    private function normalized(string $value): string
    {
        // Thai vowels and tone marks are Unicode marks, not letters. Keeping
        // them prevents different words such as หมูกรอบ and หมี่กรอบ from
        // collapsing to the same normalized value.
        return trim((string) preg_replace('/[^\p{L}\p{M}\p{N}]+/u', '', mb_strtolower($value)));
    }

    private function csv(array $rows): string
    {
        $stream = fopen('php://temp', 'r+');
        fputcsv($stream, ['ingredient_id', 'name', 'name_th', 'previous_status', 'search_status', 'top_source', 'top_food_id', 'top_name', 'top_score', 'top_url', 'other_candidates']);
        foreach ($rows as $row) {
            $top = $row['top_candidate'] ?? [];
            $others = collect($row['candidates'] ?? [])->skip(1)
                ->map(fn ($candidate) => sprintf('%s:%s %s (%.3f)', $candidate['source'], $candidate['food_id'], $candidate['name'], $candidate['score']))
                ->implode(' | ');
            fputcsv($stream, [
                $row['ingredient_id'], $row['name'], $row['name_th'], $row['previous_status'], $row['search_status'],
                $top['source'] ?? null, $top['food_id'] ?? null, $top['name'] ?? null, $top['score'] ?? null,
                $top['source_url'] ?? null, $others,
            ]);
        }
        rewind($stream);
        $csv = stream_get_contents($stream);
        fclose($stream);

        return "\xEF\xBB\xBF".$csv;
    }
}
