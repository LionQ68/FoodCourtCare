<?php

namespace App\Console\Commands;

use App\Models\Ingredient;
use App\Models\IngredientNutrientValue;
use App\Models\IngredientSourceReference;
use App\Models\NutrientDefinition;
use App\Models\NutritionSource;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class ApplyNutritionReferenceImport extends Command
{
    protected $signature = 'ingredients:nutrition-reference-apply
        {report : JSON report path relative to storage/app/private, or an absolute path}
        {--source=USDA : Apply only rows from this selected source}
        {--yes : Confirm the transactional import}';

    protected $description = 'Apply reviewed nutrition-reference matches transactionally while preserving a complete backup.';

    public function handle(): int
    {
        if (! $this->option('yes')) {
            $this->error('Import cancelled. Re-run with --yes after reviewing the dry-run report.');

            return self::FAILURE;
        }

        $reportPath = $this->resolveReportPath((string) $this->argument('report'));
        $report = json_decode((string) file_get_contents($reportPath), true, 512, JSON_THROW_ON_ERROR);
        if (($report['mode'] ?? null) !== 'dry_run' || ! is_array($report['rows'] ?? null)) {
            throw new RuntimeException('The selected file is not a supported dry-run report.');
        }

        $source = strtoupper(trim((string) $this->option('source')));
        $rows = collect($report['rows'])
            ->where('status', 'matched')
            ->filter(fn (array $row) => strtoupper((string) ($row['selected_source'] ?? '')) === $source)
            ->values();
        if ($rows->isEmpty()) {
            $this->warn("No reviewed {$source} matches were found in the report.");

            return self::SUCCESS;
        }

        $stamp = now()->format('Ymd_His');
        $backupPath = "nutrition_reference/backups/ingredients_before_apply_{$stamp}.json";
        $resultPath = "nutrition_reference/reports/nutrition_reference_apply_{$stamp}.json";
        $this->writeBackup($backupPath);

        $sourceCode = match ($source) {
            'USDA' => 'USDA_FDC',
            'THAIFCD' => 'THAIFCD',
            'THAIFDA', 'THAI_FDA' => 'THAI_FDA',
            default => $source,
        };
        $legacySource = match ($source) {
            'USDA' => 'USDA',
            'THAIFCD' => 'ThaiFCD',
            'THAIFDA', 'THAI_FDA' => 'ThaiFDA',
            default => 'Manual',
        };
        $sourceModel = NutritionSource::query()
            ->where('code', $sourceCode)
            ->firstOrFail();
        $definitions = NutrientDefinition::query()->get()->keyBy('code');
        $legacyColumns = [
            'energy' => 'calories_100g',
            'protein' => 'protein_100g',
            'carbohydrate' => 'carbs_100g',
            'fat' => 'fat_100g',
            'sugar' => 'sugar_100g',
            'sodium' => 'sodium_100g',
        ];
        $applied = [];

        DB::transaction(function () use ($rows, $sourceModel, $definitions, $legacyColumns, $legacySource, &$applied) {
            foreach ($rows as $row) {
                $ingredient = Ingredient::query()->lockForUpdate()->findOrFail((int) $row['ingredient_id']);
                $allowedNames = array_filter([$row['original_name'] ?? null, $row['proposed_name'] ?? null]);
                if (! in_array($ingredient->name, $allowedNames, true)) {
                    throw new RuntimeException("Ingredient {$ingredient->id} changed after the dry run; import aborted.");
                }

                $translatedName = (string) config(
                    "usda.translations.{$row['source_record_id']}",
                    $row['proposed_name_th']
                );
                $updates = [
                    'name' => $row['proposed_name'],
                    'name_th' => $translatedName,
                    'nutrition_source' => $legacySource,
                ];
                foreach ($legacyColumns as $nutrientCode => $column) {
                    $value = data_get($row, "nutrients.{$nutrientCode}.value");
                    // A reviewed source replaces the complete legacy snapshot.
                    // These legacy columns are NOT NULL, so an unavailable
                    // value must be reset to zero instead of retaining a stale
                    // value from another source. The flexible nutrient table
                    // below preserves the real `not_analysed` status and null.
                    $updates[$column] = is_numeric($value) ? $value : 0;
                }

                foreach (array_filter([$row['original_name'] ?? null, $row['original_name_th'] ?? null]) as $alias) {
                    if (! in_array($alias, [$updates['name'], $updates['name_th']], true)) {
                        $ingredient->aliases()->firstOrCreate(['alias' => trim((string) $alias)]);
                    }
                }
                $ingredient->update($updates);

                $reference = IngredientSourceReference::query()->updateOrCreate(
                    [
                        'ingredient_id' => $ingredient->id,
                        'nutrition_source_id' => $sourceModel->id,
                        'source_record_id' => (string) $row['source_record_id'],
                    ],
                    [
                        'reference_name' => $row['proposed_name'],
                        'reference_name_th' => $translatedName,
                        'dataset_name' => $row['source_data_type'],
                        'dataset_version' => $row['source_release'],
                        'source_url' => $row['source_url'],
                        'reference_basis_amount' => 100,
                        'reference_basis_unit' => 'g',
                        'verification_status' => 'verified',
                        'verified_at' => now(),
                        'metadata' => [
                            'match_method' => $row['match_method'],
                            'match_score' => $row['match_score'],
                            'reason' => $row['reason'],
                        ],
                    ]
                );
                $reference->markAsPrimary();

                foreach ($definitions as $code => $definition) {
                    $nutrient = $row['nutrients'][$code] ?? [];
                    $value = $nutrient['value'] ?? null;
                    $status = $nutrient['status'] ?? (is_numeric($value) ? 'available' : 'not_analysed');
                    IngredientNutrientValue::query()->updateOrCreate(
                        [
                            'ingredient_id' => $ingredient->id,
                            'nutrient_definition_id' => $definition->id,
                        ],
                        [
                            'source_reference_id' => $reference->id,
                            'value' => is_numeric($value) ? $value : null,
                            'status' => $status,
                            'source_nutrient_code' => $nutrient['source_tag'] ?? null,
                        ]
                    );
                }

                $applied[] = [
                    'ingredient_id' => $ingredient->id,
                    'name' => $ingredient->name,
                    'name_th' => $ingredient->name_th,
                    'source_code' => $sourceModel->code,
                    'source_record_id' => $reference->source_record_id,
                ];
            }
        });

        Storage::disk('local')->put($resultPath, json_encode([
            'applied_at' => now()->toIso8601String(),
            'source_report' => $reportPath,
            'backup_path' => $backupPath,
            'count' => count($applied),
            'rows' => $applied,
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));

        $this->info(count($applied).' ingredient records were applied transactionally.');
        $this->info("Backup: storage/app/private/{$backupPath}");
        $this->info("Result: storage/app/private/{$resultPath}");

        return self::SUCCESS;
    }

    private function resolveReportPath(string $path): string
    {
        $isAbsolute = preg_match('/^(?:[A-Za-z]:[\\\\\/]|\/)/', $path) === 1;
        $resolved = $isAbsolute ? $path : storage_path('app/private/'.ltrim(str_replace('\\', '/', $path), '/'));
        $realPath = realpath($resolved);
        if ($realPath === false || ! is_file($realPath)) {
            throw new RuntimeException("Report not found: {$resolved}");
        }

        return $realPath;
    }

    private function writeBackup(string $path): void
    {
        $tables = [
            'ingredients',
            'ingredient_nutritions',
            'ingredient_source_references',
            'nutrient_definitions',
            'ingredient_nutrient_values',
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

        Storage::disk('local')->put($path, json_encode($payload, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
    }
}
