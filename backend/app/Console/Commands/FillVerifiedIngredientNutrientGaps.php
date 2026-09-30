<?php

namespace App\Console\Commands;

use App\Models\Ingredient;
use App\Models\IngredientNutrientValue;
use App\Models\IngredientSourceReference;
use App\Models\NutrientDefinition;
use App\Models\NutritionSource;
use App\Services\UsdaFoodDataCentralClient;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class FillVerifiedIngredientNutrientGaps extends Command
{
    protected $signature = 'ingredients:nutrition-fill-verified-gaps
        {--apply : Apply the reviewed supplementary values}
        {--yes : Confirm the transactional update}';

    protected $description = 'Fill reviewed ThaiFCD nutrient gaps from exact USDA raw-food records without replacing the primary source.';

    /**
     * USDA is supplementary here. Only the explicitly reviewed missing codes
     * are copied; existing ThaiFCD values remain untouched.
     */
    private const REVIEWED_SUPPLEMENTS = [
        [
            'ingredient_id' => 9,
            'expected_ingredient_name' => 'Garlic, fresh',
            'fdc_id' => '169230',
            'expected_usda_name' => 'Garlic, raw',
            'codes' => ['energy', 'carbohydrate', 'sugar'],
            'reason' => 'Exact raw garlic record used only for nutrients absent from ThaiFCD.',
        ],
        [
            'ingredient_id' => 13,
            'expected_ingredient_name' => 'Onion',
            'fdc_id' => '170000',
            'expected_usda_name' => 'Onions, raw',
            'codes' => ['sugar'],
            'reason' => 'Exact raw onion record used only for total sugars absent from ThaiFCD.',
        ],
        [
            'ingredient_id' => 32,
            'expected_ingredient_name' => 'Pork, meat, raw',
            'fdc_id' => '168220',
            'expected_usda_name' => 'Pork, fresh, composite of trimmed retail cuts (leg, loin, shoulder), separable lean only, raw',
            'codes' => ['sugar', 'sodium'],
            'reason' => 'Reviewed generic lean raw-pork composite used only for nutrients absent from ThaiFCD.',
        ],
    ];

    private const LEGACY_COLUMN_BY_CODE = [
        'energy' => 'calories_100g',
        'protein' => 'protein_100g',
        'carbohydrate' => 'carbs_100g',
        'fat' => 'fat_100g',
        'sugar' => 'sugar_100g',
        'sodium' => 'sodium_100g',
    ];

    public function handle(UsdaFoodDataCentralClient $usda): int
    {
        $definitions = NutrientDefinition::query()
            ->where('is_active', true)
            ->get()
            ->keyBy('code');
        $catalog = collect($usda->catalog())->keyBy('fdc_id');
        $rows = collect(self::REVIEWED_SUPPLEMENTS)->map(function (array $review) use ($catalog, $definitions, $usda) {
            $ingredient = Ingredient::query()->findOrFail($review['ingredient_id']);
            if ($ingredient->name !== $review['expected_ingredient_name']) {
                throw new RuntimeException("Ingredient {$ingredient->id} changed identity; reviewed supplement aborted.");
            }

            $food = $catalog->get($review['fdc_id']);
            if (! $food || $food['name'] !== $review['expected_usda_name']) {
                throw new RuntimeException("USDA record {$review['fdc_id']} is missing or changed.");
            }

            $sourceNutrients = $usda->expandNutrients($food['nutrients']);
            $fills = collect($review['codes'])->map(function (string $code) use ($definitions, $ingredient, $sourceNutrients) {
                $definition = $definitions->get($code);
                $sourceNutrient = $sourceNutrients[$code] ?? null;
                if (! $definition || ! is_numeric($sourceNutrient['value'] ?? null)) {
                    throw new RuntimeException("Reviewed source has no numeric {$code} value for ingredient {$ingredient->id}.");
                }

                $current = IngredientNutrientValue::query()
                    ->where('ingredient_id', $ingredient->id)
                    ->where('nutrient_definition_id', $definition->id)
                    ->first();
                $isMissing = $current === null
                    || $current->value === null
                    || $current->status === 'not_analysed';

                return [
                    'code' => $code,
                    'definition_id' => $definition->id,
                    'current_value' => $current?->value === null ? null : (float) $current->value,
                    'current_status' => $current?->status ?? 'missing',
                    'new_value' => (float) $sourceNutrient['value'],
                    'source_nutrient_code' => $sourceNutrient['source_tag'],
                    'action' => $isMissing ? 'fill' : 'keep_existing',
                ];
            })->all();

            return [
                ...$review,
                'ingredient_name_th' => $ingredient->name_th,
                'dataset_name' => $food['data_type'],
                'dataset_version' => $food['release'],
                'source_url' => $food['source_url'],
                'fills' => $fills,
            ];
        })->all();

        $stamp = now()->format('Ymd_His');
        $dryRunPath = "nutrition_reference/reports/verified_gap_fill_dry_run_{$stamp}.json";
        Storage::disk('local')->put($dryRunPath, json_encode([
            'mode' => 'dry_run',
            'created_at' => now()->toIso8601String(),
            'policy' => 'Keep ThaiFCD as primary and fill only reviewed missing nutrients from exact/explicitly reviewed USDA raw-food records.',
            'rows' => $rows,
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));

        $this->info("Dry run: storage/app/private/{$dryRunPath}");
        $this->table(
            ['Ingredient', 'USDA record', 'Nutrient', 'Current', 'Proposed', 'Action'],
            collect($rows)->flatMap(fn (array $row) => collect($row['fills'])->map(fn (array $fill) => [
                $row['ingredient_name_th'] ?: $row['expected_ingredient_name'],
                $row['fdc_id'],
                $fill['code'],
                $fill['current_value'] ?? $fill['current_status'],
                $fill['new_value'],
                $fill['action'],
            ]))->all()
        );

        if (! $this->option('apply')) {
            $this->warn('No database values were changed. Re-run with --apply --yes after reviewing the report.');

            return self::SUCCESS;
        }
        if (! $this->option('yes')) {
            $this->error('Apply cancelled. The --yes flag is required.');

            return self::FAILURE;
        }

        $backupPath = "nutrition_reference/backups/verified_gap_fill_before_{$stamp}.json";
        $this->writeBackup($backupPath);

        $applied = DB::transaction(function () use ($rows) {
            $source = NutritionSource::query()->updateOrCreate(
                ['code' => 'USDA_FDC'],
                [
                    'name' => 'USDA FoodData Central',
                    'publisher' => 'USDA Agricultural Research Service',
                    'website' => 'https://fdc.nal.usda.gov/',
                    'version' => '1.0',
                    'is_active' => true,
                ]
            );
            $result = [];

            foreach ($rows as $row) {
                $ingredient = Ingredient::query()->lockForUpdate()->findOrFail($row['ingredient_id']);
                if ($ingredient->name !== $row['expected_ingredient_name']) {
                    throw new RuntimeException("Ingredient {$ingredient->id} changed after dry run; apply aborted.");
                }

                $reference = IngredientSourceReference::query()->firstOrCreate(
                    [
                        'ingredient_id' => $ingredient->id,
                        'nutrition_source_id' => $source->id,
                        'source_record_id' => $row['fdc_id'],
                    ],
                    [
                        'reference_name' => $row['expected_usda_name'],
                        'reference_name_th' => $ingredient->name_th,
                        'dataset_name' => $row['dataset_name'],
                        'dataset_version' => $row['dataset_version'],
                        'source_url' => $row['source_url'],
                        'reference_basis_amount' => 100,
                        'reference_basis_unit' => 'g',
                        'verification_status' => 'verified',
                        'is_primary' => false,
                        'verified_at' => now(),
                        'metadata' => [
                            'role' => 'supplementary_nutrient_gap_fill',
                            'reason' => $row['reason'],
                        ],
                    ]
                );

                $legacyUpdates = [];
                foreach ($row['fills'] as $fill) {
                    if ($fill['action'] !== 'fill') {
                        continue;
                    }
                    IngredientNutrientValue::query()->updateOrCreate(
                        [
                            'ingredient_id' => $ingredient->id,
                            'nutrient_definition_id' => $fill['definition_id'],
                        ],
                        [
                            'source_reference_id' => $reference->id,
                            'value' => $fill['new_value'],
                            'status' => 'available',
                            'source_nutrient_code' => $fill['source_nutrient_code'],
                        ]
                    );
                    if (isset(self::LEGACY_COLUMN_BY_CODE[$fill['code']])) {
                        $legacyUpdates[self::LEGACY_COLUMN_BY_CODE[$fill['code']]] = $fill['new_value'];
                    }
                    $result[] = [
                        'ingredient_id' => $ingredient->id,
                        'code' => $fill['code'],
                        'value' => $fill['new_value'],
                        'source_reference_id' => $reference->id,
                    ];
                }

                if ($legacyUpdates !== []) {
                    $ingredient->update($legacyUpdates);
                }
            }

            return $result;
        });

        $resultPath = "nutrition_reference/reports/verified_gap_fill_apply_{$stamp}.json";
        Storage::disk('local')->put($resultPath, json_encode([
            'applied_at' => now()->toIso8601String(),
            'dry_run_path' => $dryRunPath,
            'backup_path' => $backupPath,
            'count' => count($applied),
            'rows' => $applied,
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));

        $this->info(count($applied).' verified nutrient gaps were filled transactionally.');
        $this->info("Backup: storage/app/private/{$backupPath}");
        $this->info("Result: storage/app/private/{$resultPath}");

        return self::SUCCESS;
    }

    private function writeBackup(string $path): void
    {
        $ids = collect(self::REVIEWED_SUPPLEMENTS)->pluck('ingredient_id')->all();
        Storage::disk('local')->put($path, json_encode([
            'created_at' => now()->toIso8601String(),
            'ingredient_ids' => $ids,
            'ingredients' => DB::table('ingredients')->whereIn('id', $ids)->orderBy('id')->get(),
            'source_references' => DB::table('ingredient_source_references')->whereIn('ingredient_id', $ids)->orderBy('id')->get(),
            'nutrient_values' => DB::table('ingredient_nutrient_values')->whereIn('ingredient_id', $ids)->orderBy('id')->get(),
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
    }
}
