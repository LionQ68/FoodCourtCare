<?php

namespace App\Console\Commands;

use App\Models\Ingredient;
use App\Services\ThaiFcdIngredientMatcher;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;
use Throwable;

class DryRunThaiFcdIngredientImport extends Command
{
    protected $signature = 'ingredients:thaifcd-dry-run
        {--only=* : Ingredient IDs to inspect}
        {--limit= : Maximum number of ingredients}
        {--refresh : Ignore the local ThaiFCD response cache}';

    protected $description = 'Back up ingredient data and create a non-mutating ThaiFCD match report.';

    public function handle(ThaiFcdIngredientMatcher $matcher): int
    {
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
        $backupPath = "thaifcd/backups/ingredients_before_{$stamp}.json";
        $reportJsonPath = "thaifcd/reports/thaifcd_match_report_{$stamp}.json";
        $reportCsvPath = "thaifcd/reports/thaifcd_match_report_{$stamp}.csv";
        $this->writeBackup($backupPath);

        $this->info("Read-only backup written to storage/app/private/{$backupPath}");
        $this->info("Matching {$ingredients->count()} ingredient(s) against ThaiFCD...");
        $progress = $this->output->createProgressBar($ingredients->count());
        $progress->start();
        $rows = [];

        foreach ($ingredients as $ingredient) {
            try {
                $rows[] = $matcher->match($ingredient, (bool) $this->option('refresh'));
            } catch (Throwable $error) {
                report($error);
                $rows[] = [
                    'ingredient_id' => $ingredient->id,
                    'original_name' => $ingredient->name,
                    'original_name_th' => $ingredient->name_th,
                    'status' => 'error',
                    'match_method' => null,
                    'match_score' => null,
                    'reason' => $error->getMessage(),
                    'food_id' => null,
                    'food_code' => null,
                    'proposed_name' => null,
                    'proposed_name_th' => null,
                    'scientific_name' => null,
                    'source_url' => null,
                    'nutrients' => [],
                    'candidates' => [],
                ];
            }
            $progress->advance();
        }

        $progress->finish();
        $this->newLine(2);

        $counts = collect($rows)->countBy('status')->all();
        $report = [
            'generated_at' => now()->toIso8601String(),
            'source' => 'ThaiFCD',
            'mode' => 'dry_run',
            'preferred_preparation' => config('thaifcd.preferred_preparation'),
            'nutrient_count' => count(config('thaifcd.nutrients', [])),
            'backup_path' => $backupPath,
            'counts' => $counts,
            'rows' => $rows,
        ];

        Storage::disk('local')->put(
            $reportJsonPath,
            json_encode($report, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES)
        );
        Storage::disk('local')->put($reportCsvPath, $this->csv($rows));

        $this->table(
            ['Status', 'Count'],
            collect(['matched', 'ambiguous', 'not_found', 'error'])
                ->map(fn ($status) => [$status, $counts[$status] ?? 0])
                ->all()
        );
        $this->info("JSON report: storage/app/private/{$reportJsonPath}");
        $this->info("CSV report:  storage/app/private/{$reportCsvPath}");
        $this->warn('No ingredient names or nutrition values were changed. Review the report before running an apply step.');

        return ($counts['error'] ?? 0) > 0 ? self::FAILURE : self::SUCCESS;
    }

    private function writeBackup(string $path): void
    {
        $tables = [
            'ingredients',
            'ingredient_nutritions',
            'ingredient_source_references',
            'ingredient_aliases',
            'recipe_ingredients',
            'recipe_template_ingredients',
        ];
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

        Storage::disk('local')->put(
            $path,
            json_encode($payload, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES)
        );
    }

    private function csv(array $rows): string
    {
        $stream = fopen('php://temp', 'r+');
        fputcsv($stream, [
            'ingredient_id', 'original_name', 'original_name_th', 'status', 'match_method',
            'match_score', 'food_id', 'food_code', 'proposed_name', 'proposed_name_th',
            'scientific_name', 'available_nutrients', 'missing_nutrients', 'reason',
            'top_candidates', 'source_url',
        ]);

        foreach ($rows as $row) {
            $nutrients = collect($row['nutrients'] ?? []);
            $available = $nutrients->where('status', 'available')->pluck('code')->implode('|');
            $missing = $nutrients->where('status', 'not_analysed')->pluck('code')->implode('|');
            $candidates = collect($row['candidates'] ?? [])
                ->map(fn ($candidate) => sprintf('%s (%.3f)', $candidate['name'], $candidate['score']))
                ->implode(' | ');

            fputcsv($stream, [
                $row['ingredient_id'], $row['original_name'], $row['original_name_th'], $row['status'],
                $row['match_method'], $row['match_score'], $row['food_id'], $row['food_code'],
                $row['proposed_name'], $row['proposed_name_th'], $row['scientific_name'],
                $available, $missing, $row['reason'], $candidates, $row['source_url'],
            ]);
        }

        rewind($stream);
        $csv = stream_get_contents($stream);
        fclose($stream);

        return "\xEF\xBB\xBF".$csv;
    }
}
