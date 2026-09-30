<?php

namespace App\Console\Commands;

use App\Models\Ingredient;
use App\Models\IngredientNutrientValue;
use App\Models\IngredientSourceReference;
use App\Models\NutrientDefinition;
use App\Models\NutritionSource;
use App\Services\AnamaiThaiFcdClient;
use App\Services\ThaiFcdClient;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class RepairReviewedMenuNutritionGaps extends Command
{
    protected $signature = 'ingredients:nutrition-repair-menu-gaps
        {--apply : Apply the reviewed values transactionally}
        {--yes : Confirm the database update}';

    protected $description = 'Repair the reviewed red-curry-paste, yardlong-bean, and green-pepper menu nutrition gaps.';

    private const LEGACY_COLUMN_BY_CODE = [
        'energy' => 'calories_100g',
        'protein' => 'protein_100g',
        'carbohydrate' => 'carbs_100g',
        'fat' => 'fat_100g',
        'sugar' => 'sugar_100g',
        'sodium' => 'sodium_100g',
    ];

    public function handle(ThaiFcdClient $inmu, AnamaiThaiFcdClient $anamai): int
    {
        $definitions = NutrientDefinition::query()->where('is_active', true)->get()->keyBy('code');
        $rows = [
            $this->thaiFcdRow(
                client: $inmu,
                ingredientId: 34,
                expectedName: 'Chilli paste',
                provider: 'INMU',
                foodId: '296',
                expectedReferenceName: 'Paste, curry, red, (Nam phrik kaeng dang)',
                codes: ['energy', 'sugar', 'sodium'],
                definitions: $definitions,
                reason: 'Exact red curry paste record supplies the three values absent from the existing Anamai record.'
            ),
            $this->manualLegacyRow(
                ingredientId: 36,
                expectedName: 'Yardlong bean, raw',
                code: 'sugar',
                definitions: $definitions,
                reason: 'ThaiFCD and USDA exact raw-yardlong-bean records do not publish total sugar; retain the value entered by the vendor and label it as user-provided.'
            ),
            $this->thaiFcdRow(
                client: $anamai,
                ingredientId: 69,
                expectedName: 'Pepper, sweet, green, raw',
                provider: 'ANAMAI',
                foodId: '04271',
                expectedReferenceName: 'พริกหวานสีเขียว',
                codes: ['sugar'],
                definitions: $definitions,
                reason: 'Exact Anamai ThaiFCD green sweet pepper record supplies total sugar absent from the existing primary record.'
            ),
        ];

        $stamp = now()->format('Ymd_His');
        $dryRunPath = "nutrition_reference/reports/menu_gap_repair_dry_run_{$stamp}.json";
        Storage::disk('local')->put($dryRunPath, json_encode([
            'mode' => 'dry_run',
            'created_at' => now()->toIso8601String(),
            'policy' => 'Fill only reviewed missing values. Keep existing primary references and preserve per-nutrient provenance.',
            'rows' => $rows,
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));

        $this->info("Dry run: storage/app/private/{$dryRunPath}");
        $this->table(
            ['Ingredient', 'Reference', 'Nutrient', 'Current', 'Proposed', 'Action'],
            collect($rows)->flatMap(fn (array $row) => collect($row['fills'])->map(fn (array $fill) => [
                $row['ingredient_name_th'] ?: $row['expected_ingredient_name'],
                $row['source_record_id'],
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

        $backupPath = "nutrition_reference/backups/menu_gap_repair_before_{$stamp}.json";
        $this->writeBackup($backupPath);
        $applied = DB::transaction(function () use ($rows) {
            $result = [];
            foreach ($rows as $row) {
                $ingredient = Ingredient::query()->lockForUpdate()->findOrFail($row['ingredient_id']);
                if ($ingredient->name !== $row['expected_ingredient_name']) {
                    throw new RuntimeException("Ingredient {$ingredient->id} changed after dry run; apply aborted.");
                }

                $source = NutritionSource::query()->updateOrCreate(
                    ['code' => $row['source']['code']],
                    [
                        'name' => $row['source']['name'],
                        'publisher' => $row['source']['publisher'],
                        'website' => $row['source']['website'],
                        'version' => $row['source']['version'],
                        'is_active' => true,
                    ]
                );
                $reference = IngredientSourceReference::query()->updateOrCreate(
                    [
                        'ingredient_id' => $ingredient->id,
                        'nutrition_source_id' => $source->id,
                        'source_record_id' => $row['source_record_id'],
                    ],
                    [
                        'reference_name' => $row['reference_name'],
                        'reference_name_th' => $row['reference_name_th'],
                        'dataset_name' => $row['dataset_name'],
                        'dataset_version' => $row['dataset_version'],
                        'source_url' => $row['source_url'],
                        'reference_basis_amount' => 100,
                        'reference_basis_unit' => 'g',
                        'verification_status' => $row['verification_status'],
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

        $resultPath = "nutrition_reference/reports/menu_gap_repair_apply_{$stamp}.json";
        Storage::disk('local')->put($resultPath, json_encode([
            'applied_at' => now()->toIso8601String(),
            'dry_run_path' => $dryRunPath,
            'backup_path' => $backupPath,
            'count' => count($applied),
            'rows' => $applied,
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));

        $this->info(count($applied).' reviewed menu nutrient gaps were repaired transactionally.');
        $this->info("Backup: storage/app/private/{$backupPath}");
        $this->info("Result: storage/app/private/{$resultPath}");

        return self::SUCCESS;
    }

    private function thaiFcdRow(
        ThaiFcdClient|AnamaiThaiFcdClient $client,
        int $ingredientId,
        string $expectedName,
        string $provider,
        string $foodId,
        string $expectedReferenceName,
        array $codes,
        $definitions,
        string $reason
    ): array {
        $ingredient = Ingredient::query()->findOrFail($ingredientId);
        $this->assertIngredientIdentity($ingredient, $expectedName);
        $food = $client->food($foodId);
        $actualReferenceName = trim((string) ($food['name'] ?? $food['name_th'] ?? ''));
        if ($actualReferenceName !== $expectedReferenceName) {
            throw new RuntimeException("ThaiFCD record {$provider}:{$foodId} is missing or changed.");
        }
        $selected = $client->selectedNutrients($food);

        return [
            'ingredient_id' => $ingredient->id,
            'expected_ingredient_name' => $expectedName,
            'ingredient_name_th' => $ingredient->name_th,
            'source' => [
                'code' => 'THAIFCD',
                'name' => 'Thai Food Composition Database',
                'publisher' => 'Institute of Nutrition, Mahidol University / Department of Health, Thailand',
                'website' => $provider === 'INMU'
                    ? 'https://inmu.mahidol.ac.th/thaifcd/'
                    : 'https://thaifcd.anamai.moph.go.th/',
                'version' => 'accessed 2026-09-28',
            ],
            'source_record_id' => "{$provider}:{$foodId}",
            'reference_name' => $food['name'] ?? $expectedReferenceName,
            'reference_name_th' => $food['name_th'] ?? $ingredient->name_th,
            'dataset_name' => $provider === 'INMU' ? 'Thai Food Composition Database' : 'ThaiFCD Anamai',
            'dataset_version' => 'accessed 2026-09-28',
            'source_url' => $food['source_url'],
            'verification_status' => 'verified',
            'reason' => $reason,
            'fills' => $this->fills($ingredient, $codes, $definitions, function (string $code) use ($selected, $ingredient) {
                $nutrient = $selected[$code] ?? null;
                if (! is_numeric($nutrient['value'] ?? null)) {
                    throw new RuntimeException("Reviewed ThaiFCD source has no numeric {$code} value for ingredient {$ingredient->id}.");
                }

                return [(float) $nutrient['value'], (string) $nutrient['source_tag']];
            }),
        ];
    }

    private function manualLegacyRow(int $ingredientId, string $expectedName, string $code, $definitions, string $reason): array
    {
        $ingredient = Ingredient::query()->findOrFail($ingredientId);
        $this->assertIngredientIdentity($ingredient, $expectedName);
        $legacyColumn = self::LEGACY_COLUMN_BY_CODE[$code] ?? null;
        $legacyValue = $legacyColumn === null ? null : $ingredient->{$legacyColumn};
        if (! is_numeric($legacyValue)) {
            throw new RuntimeException("Ingredient {$ingredient->id} has no user-provided legacy {$code} value.");
        }

        return [
            'ingredient_id' => $ingredient->id,
            'expected_ingredient_name' => $expectedName,
            'ingredient_name_th' => $ingredient->name_th,
            'source' => [
                'code' => 'MANUAL',
                'name' => 'Manual',
                'publisher' => null,
                'website' => null,
                'version' => 'vendor entry retained 2026-09-28',
            ],
            'source_record_id' => "VENDOR-ENTRY:{$ingredient->id}:{$code}",
            'reference_name' => 'Vendor-entered ingredient nutrition',
            'reference_name_th' => 'ค่าโภชนาการวัตถุดิบที่ผู้ขายกรอก',
            'dataset_name' => 'FoodCourtCare vendor ingredient form',
            'dataset_version' => 'legacy value migrated 2026-09-28',
            'source_url' => null,
            'verification_status' => 'user_provided',
            'reason' => $reason,
            'fills' => $this->fills(
                $ingredient,
                [$code],
                $definitions,
                fn () => [(float) $legacyValue, "MANUAL:{$legacyColumn}"]
            ),
        ];
    }

    private function fills(Ingredient $ingredient, array $codes, $definitions, callable $proposed): array
    {
        return collect($codes)->map(function (string $code) use ($ingredient, $definitions, $proposed) {
            $definition = $definitions->get($code);
            if (! $definition) {
                throw new RuntimeException("Nutrient definition {$code} is missing.");
            }
            $current = IngredientNutrientValue::query()
                ->where('ingredient_id', $ingredient->id)
                ->where('nutrient_definition_id', $definition->id)
                ->first();
            [$newValue, $sourceNutrientCode] = $proposed($code);
            $isMissing = $current === null || $current->value === null || $current->status === 'not_analysed';

            return [
                'code' => $code,
                'definition_id' => $definition->id,
                'current_value' => $current?->value === null ? null : (float) $current->value,
                'current_status' => $current?->status ?? 'missing',
                'new_value' => $newValue,
                'source_nutrient_code' => $sourceNutrientCode,
                'action' => $isMissing ? 'fill' : 'keep_existing',
            ];
        })->all();
    }

    private function assertIngredientIdentity(Ingredient $ingredient, string $expectedName): void
    {
        if ($ingredient->name !== $expectedName) {
            throw new RuntimeException("Ingredient {$ingredient->id} changed identity; reviewed repair aborted.");
        }
    }

    private function writeBackup(string $path): void
    {
        $ids = [34, 36, 69];
        Storage::disk('local')->put($path, json_encode([
            'created_at' => now()->toIso8601String(),
            'ingredient_ids' => $ids,
            'ingredients' => DB::table('ingredients')->whereIn('id', $ids)->orderBy('id')->get(),
            'source_references' => DB::table('ingredient_source_references')->whereIn('ingredient_id', $ids)->orderBy('id')->get(),
            'nutrient_values' => DB::table('ingredient_nutrient_values')->whereIn('ingredient_id', $ids)->orderBy('id')->get(),
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
    }
}
