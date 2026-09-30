<?php

namespace App\Console\Commands;

use App\Models\Ingredient;
use App\Services\ThaiFcdIngredientMatcher;
use App\Services\UsdaIngredientMatcher;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;
use Throwable;

class DryRunNutritionReferenceImport extends Command
{
    protected $signature = 'ingredients:nutrition-reference-dry-run
        {--only=* : Ingredient IDs to inspect}
        {--limit= : Maximum number of ingredients}
        {--refresh-thaifcd : Ignore the local ThaiFCD response cache}
        {--refresh-usda : Rebuild the local USDA catalog cache}';

    protected $description = 'Create a non-mutating ThaiFCD-first, USDA-fallback reference and legacy-source audit report.';

    public function handle(
        ThaiFcdIngredientMatcher $thaiFcdMatcher,
        UsdaIngredientMatcher $usdaMatcher,
    ): int {
        $query = Ingredient::query()->with('category')->orderBy('id');
        $ids = collect($this->option('only'))->filter()->map(fn ($id) => (int) $id)->values();
        if ($ids->isNotEmpty()) {
            $query->whereIn('id', $ids);
        }
        if ($this->option('limit') !== null) {
            $query->limit(max(1, (int) $this->option('limit')));
        }

        $ingredients = $query->get();
        if ($ingredients->isEmpty()) {
            $this->warn('No ingredients matched the requested scope.');

            return self::SUCCESS;
        }

        $stamp = now()->format('Ymd_His');
        $backupPath = "nutrition_reference/backups/ingredients_before_{$stamp}.json";
        $reportJsonPath = "nutrition_reference/reports/nutrition_reference_report_{$stamp}.json";
        $reportCsvPath = "nutrition_reference/reports/nutrition_reference_report_{$stamp}.csv";
        $this->writeBackup($backupPath);

        $this->info("Read-only backup written to storage/app/private/{$backupPath}");
        $this->info('Matching with ThaiFCD first and official USDA Foundation/SR Legacy/FNDDS as fallback...');
        $progress = $this->output->createProgressBar($ingredients->count());
        $progress->start();
        $rows = [];

        foreach ($ingredients as $ingredient) {
            try {
                $thaiFcd = $thaiFcdMatcher->match($ingredient, (bool) $this->option('refresh-thaifcd'));
                if ($thaiFcd['status'] === 'matched') {
                    $selected = $this->normalizeThaiFcdMatch($thaiFcd);
                    $usda = null;
                } else {
                    $usda = $usdaMatcher->match($ingredient, (bool) $this->option('refresh-usda'));
                    $selected = $usda['status'] === 'matched' ? $usda : null;
                }

                $rows[] = $this->auditRow($ingredient, $selected, $thaiFcd, $usda);
            } catch (Throwable $error) {
                report($error);
                $rows[] = $this->errorRow($ingredient, $error->getMessage());
            }
            $progress->advance();
        }

        $progress->finish();
        $this->newLine(2);

        $counts = collect($rows)->countBy('status')->all();
        $sourceCounts = collect($rows)->where('status', 'matched')->countBy('selected_source')->all();
        $legacyCounts = collect($rows)->countBy('legacy_verification_status')->all();
        $report = [
            'generated_at' => now()->toIso8601String(),
            'mode' => 'dry_run',
            'source_priority' => ['ThaiFCD', 'USDA Foundation', 'USDA SR Legacy', 'USDA Survey (FNDDS)'],
            'thai_fda_policy' => 'Thai FDA is accepted only for a specific packaged product with traceable registration/label or accredited laboratory evidence; generic rows without that evidence are flagged, never guessed.',
            'nutrient_count' => count(config('thaifcd.nutrients', [])),
            'backup_path' => $backupPath,
            'counts' => $counts,
            'selected_source_counts' => $sourceCounts,
            'legacy_verification_counts' => $legacyCounts,
            'rows' => $rows,
        ];

        Storage::disk('local')->put(
            $reportJsonPath,
            json_encode($report, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES)
        );
        Storage::disk('local')->put($reportCsvPath, $this->csv($rows));

        $this->table(
            ['Result', 'Count'],
            collect(['matched', 'ambiguous', 'not_found', 'error'])
                ->map(fn ($status) => [$status, $counts[$status] ?? 0])
                ->all()
        );
        $this->table(
            ['Selected source', 'Count'],
            collect(['ThaiFCD', 'USDA'])->map(fn ($source) => [$source, $sourceCounts[$source] ?? 0])->all()
        );
        $this->info("JSON report: storage/app/private/{$reportJsonPath}");
        $this->info("CSV report:  storage/app/private/{$reportCsvPath}");
        $this->warn('No database values were changed. ThaiFDA/USDA legacy labels without record IDs remain unverified until this report is reviewed and applied transactionally.');

        return ($counts['error'] ?? 0) > 0 ? self::FAILURE : self::SUCCESS;
    }

    private function normalizeThaiFcdMatch(array $match): array
    {
        return [
            ...$match,
            'source' => 'ThaiFCD',
            'source_record_id' => $match['food_id'],
            'source_data_type' => 'Standard Database',
            'source_release' => null,
        ];
    }

    private function auditRow(Ingredient $ingredient, ?array $selected, array $thaiFcd, ?array $usda): array
    {
        $legacySource = (string) ($ingredient->nutrition_source ?? 'Manual');
        $legacyStatus = match ($legacySource) {
            'ThaiFDA' => 'unverified_thaifda_missing_product_or_lab_evidence',
            'USDA' => 'unverified_usda_missing_fdc_id',
            'ThaiFCD' => 'unverified_thaifcd_missing_food_id',
            'AI' => 'estimated_ai',
            default => 'manual',
        };
        $fallback = $usda ?? $thaiFcd;
        $finalStatus = $selected['status'] ?? (
            $thaiFcd['status'] === 'ambiguous' || ($usda['status'] ?? null) === 'ambiguous'
                ? 'ambiguous'
                : $fallback['status']
        );
        $reason = $selected['reason'] ?? collect([
            "ThaiFCD: {$thaiFcd['reason']}",
            $usda ? "USDA: {$usda['reason']}" : null,
        ])->filter()->implode(' | ');

        return [
            'ingredient_id' => $ingredient->id,
            'original_name' => $ingredient->name,
            'original_name_th' => $ingredient->name_th,
            'legacy_source' => $legacySource,
            'legacy_verification_status' => $legacyStatus,
            'legacy_values' => $this->legacyValues($ingredient),
            'status' => $finalStatus,
            'selected_source' => $selected['source'] ?? null,
            'source_record_id' => $selected['source_record_id'] ?? null,
            'source_data_type' => $selected['source_data_type'] ?? null,
            'source_release' => $selected['source_release'] ?? null,
            'match_method' => $selected['match_method'] ?? null,
            'match_score' => $selected['match_score'] ?? null,
            'proposed_name' => $selected['proposed_name'] ?? null,
            'proposed_name_th' => $selected['proposed_name_th'] ?? null,
            'source_url' => $selected['source_url'] ?? null,
            'nutrients' => $selected['nutrients'] ?? [],
            'legacy_comparison' => $selected ? $this->compareLegacy($ingredient, $selected['nutrients']) : [],
            'reason' => $reason,
            'thaifcd_status' => $thaiFcd['status'],
            'thaifcd_candidates' => $thaiFcd['candidates'] ?? [],
            'usda_status' => $usda['status'] ?? 'not_checked_thaifcd_matched',
            'usda_candidates' => $usda['candidates'] ?? [],
        ];
    }

    private function errorRow(Ingredient $ingredient, string $reason): array
    {
        return [
            'ingredient_id' => $ingredient->id,
            'original_name' => $ingredient->name,
            'original_name_th' => $ingredient->name_th,
            'legacy_source' => $ingredient->nutrition_source,
            'legacy_verification_status' => 'error',
            'legacy_values' => $this->legacyValues($ingredient),
            'status' => 'error',
            'selected_source' => null,
            'source_record_id' => null,
            'source_data_type' => null,
            'source_release' => null,
            'match_method' => null,
            'match_score' => null,
            'proposed_name' => null,
            'proposed_name_th' => null,
            'source_url' => null,
            'nutrients' => [],
            'legacy_comparison' => [],
            'reason' => $reason,
            'thaifcd_status' => 'error',
            'thaifcd_candidates' => [],
            'usda_status' => 'error',
            'usda_candidates' => [],
        ];
    }

    private function legacyValues(Ingredient $ingredient): array
    {
        return [
            'energy' => (float) $ingredient->calories_100g,
            'protein' => (float) $ingredient->protein_100g,
            'carbohydrate' => (float) $ingredient->carbs_100g,
            'fat' => (float) $ingredient->fat_100g,
            'sugar' => (float) $ingredient->sugar_100g,
            'sodium' => (float) $ingredient->sodium_100g,
        ];
    }

    private function compareLegacy(Ingredient $ingredient, array $nutrients): array
    {
        $legacy = $this->legacyValues($ingredient);

        return collect($legacy)->mapWithKeys(function (float $old, string $code) use ($nutrients) {
            $new = $nutrients[$code]['value'] ?? null;

            return [$code => [
                'legacy' => $old,
                'reference' => $new,
                'absolute_difference' => $new === null ? null : round((float) $new - $old, 4),
                'percent_difference' => $new === null || $old == 0.0
                    ? null
                    : round((((float) $new - $old) / abs($old)) * 100, 2),
            ]];
        })->all();
    }

    private function writeBackup(string $path): void
    {
        $tables = ['ingredients', 'ingredient_nutritions', 'ingredient_source_references', 'ingredient_aliases', 'recipe_ingredients', 'recipe_template_ingredients'];
        $payload = [
            'created_at' => now()->toIso8601String(),
            'database' => DB::connection()->getDatabaseName(),
            'tables' => [],
        ];

        foreach ($tables as $table) {
            if (Schema::hasTable($table)) {
                $payload['tables'][$table] = DB::table($table)->orderBy('id')->get()->map(fn ($row) => (array) $row)->all();
            }
        }

        Storage::disk('local')->put($path, json_encode($payload, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
    }

    private function csv(array $rows): string
    {
        $stream = fopen('php://temp', 'r+');
        fputcsv($stream, [
            'ingredient_id', 'original_name', 'original_name_th', 'legacy_source', 'legacy_verification_status',
            'status', 'selected_source', 'source_record_id', 'source_data_type', 'source_release', 'match_score',
            'proposed_name', 'proposed_name_th', 'available_nutrients', 'missing_nutrients', 'reason',
            'top_thaifcd_candidates', 'top_usda_candidates', 'source_url',
        ]);

        foreach ($rows as $row) {
            $nutrients = collect($row['nutrients'] ?? []);
            $candidateText = fn (array $candidates) => collect($candidates)
                ->map(fn ($candidate) => sprintf('%s (%.3f)', $candidate['name'], $candidate['score']))
                ->implode(' | ');
            fputcsv($stream, [
                $row['ingredient_id'], $row['original_name'], $row['original_name_th'], $row['legacy_source'],
                $row['legacy_verification_status'], $row['status'], $row['selected_source'], $row['source_record_id'],
                $row['source_data_type'], $row['source_release'], $row['match_score'], $row['proposed_name'],
                $row['proposed_name_th'], $nutrients->where('status', 'available')->pluck('code')->implode('|'),
                $nutrients->where('status', 'not_analysed')->pluck('code')->implode('|'), $row['reason'],
                $candidateText($row['thaifcd_candidates']), $candidateText($row['usda_candidates']), $row['source_url'],
            ]);
        }

        rewind($stream);
        $csv = stream_get_contents($stream);
        fclose($stream);

        return "\xEF\xBB\xBF".$csv;
    }
}
