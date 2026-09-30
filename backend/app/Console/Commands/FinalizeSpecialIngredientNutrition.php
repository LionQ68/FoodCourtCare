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

class FinalizeSpecialIngredientNutrition extends Command
{
    protected $signature = 'ingredients:nutrition-finalize-special
        {--apply : Apply the reviewed records transactionally}
        {--yes : Confirm the database update}';

    protected $description = 'Dry-run or apply the reviewed MSG, century egg, and crushed-ice nutrition references.';

    public function handle(): int
    {
        $rows = collect($this->records())->map(function (array $record) {
            $candidateNames = collect([$record['lookup_name'], $record['name']])
                ->map(fn (string $name) => mb_strtolower($name))
                ->unique()
                ->values()
                ->all();
            $matches = Ingredient::query()
                ->whereIn(DB::raw('LOWER(name)'), $candidateNames)
                ->get();
            if ($matches->count() !== 1) {
                throw new RuntimeException("Expected one ingredient named {$record['lookup_name']}; found {$matches->count()}.");
            }

            $ingredient = $matches->first();

            return [
                ...$record,
                'ingredient_id' => $ingredient->id,
                'original_name' => $ingredient->name,
                'original_name_th' => $ingredient->name_th,
                'preserved_fields' => [
                    'cost_per_unit' => $ingredient->cost_per_unit,
                    'supplier' => $ingredient->supplier,
                    'notes' => $ingredient->notes,
                ],
            ];
        })->values();

        $stamp = now()->format('Ymd_His');
        $dryRunPath = "nutrition_reference/reports/special_sources_dry_run_{$stamp}.json";
        Storage::disk('local')->put($dryRunPath, json_encode([
            'mode' => 'dry_run',
            'created_at' => now()->toIso8601String(),
            'count' => $rows->count(),
            'rows' => $rows,
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
        $this->info("Dry run: storage/app/private/{$dryRunPath}");

        if (! $this->option('apply')) {
            $this->table(
                ['ID', 'Ingredient', 'Primary source', 'Available', 'Not analysed / trace'],
                $rows->map(fn (array $row) => [
                    $row['ingredient_id'],
                    $row['name'],
                    $row['source']['code'],
                    collect($row['nutrients'])->where('status', 'available')->count(),
                    collect($row['nutrients'])->where('status', '!=', 'available')->count(),
                ])->all()
            );

            return self::SUCCESS;
        }

        if (! $this->option('yes')) {
            $this->error('Apply cancelled. Re-run with --apply --yes after reviewing the dry-run report.');

            return self::FAILURE;
        }

        $backupPath = "nutrition_reference/backups/ingredients_before_special_sources_{$stamp}.json";
        $applyPath = "nutrition_reference/reports/special_sources_apply_{$stamp}.json";
        $this->writeBackup($backupPath);
        $definitions = NutrientDefinition::query()->get()->keyBy('code');
        if ($definitions->count() !== 26) {
            throw new RuntimeException("Expected 26 nutrient definitions; found {$definitions->count()}.");
        }

        $applied = DB::transaction(function () use ($rows, $definitions) {
            return $rows->map(function (array $row) use ($definitions) {
                $ingredient = Ingredient::query()->lockForUpdate()->findOrFail($row['ingredient_id']);
                if ($ingredient->name !== $row['original_name']) {
                    throw new RuntimeException("Ingredient {$ingredient->id} changed after the dry run; import aborted.");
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

                foreach (array_filter([$row['original_name'], $row['original_name_th']]) as $alias) {
                    if (! in_array($alias, [$row['name'], $row['name_th']], true)) {
                        $ingredient->aliases()->firstOrCreate(['alias' => trim((string) $alias)]);
                    }
                }

                $legacy = $row['legacy'];
                $ingredient->update([
                    'name' => $row['name'],
                    'name_th' => $row['name_th'],
                    'nutrition_source' => $row['legacy_source'],
                    'calories_100g' => $legacy['energy'],
                    'protein_100g' => $legacy['protein'],
                    'carbs_100g' => $legacy['carbohydrate'],
                    'fat_100g' => $legacy['fat'],
                    'sugar_100g' => $legacy['sugar'],
                    'sodium_100g' => $legacy['sodium'],
                ]);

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
                        'dataset_version' => $row['source']['version'],
                        'source_url' => $row['source_url'],
                        'reference_basis_amount' => 100,
                        'reference_basis_unit' => 'g',
                        'verification_status' => $row['verification_status'],
                        'verified_at' => now(),
                        'metadata' => $row['metadata'],
                    ]
                );
                $reference->markAsPrimary();

                foreach ($definitions as $code => $definition) {
                    $nutrient = $row['nutrients'][$code] ?? ['value' => null, 'status' => 'not_analysed'];
                    IngredientNutrientValue::query()->updateOrCreate(
                        [
                            'ingredient_id' => $ingredient->id,
                            'nutrient_definition_id' => $definition->id,
                        ],
                        [
                            'source_reference_id' => $reference->id,
                            'value' => $nutrient['value'],
                            'status' => $nutrient['status'],
                            'source_nutrient_code' => $nutrient['source_nutrient_code'] ?? null,
                        ]
                    );
                }

                return [
                    'ingredient_id' => $ingredient->id,
                    'name' => $ingredient->name,
                    'name_th' => $ingredient->name_th,
                    'source_code' => $source->code,
                    'source_record_id' => $reference->source_record_id,
                    'preserved_fields' => $row['preserved_fields'],
                ];
            })->all();
        });

        Storage::disk('local')->put($applyPath, json_encode([
            'applied_at' => now()->toIso8601String(),
            'dry_run_path' => $dryRunPath,
            'backup_path' => $backupPath,
            'count' => count($applied),
            'rows' => $applied,
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));

        $this->info(count($applied).' reviewed ingredient records were applied transactionally.');
        $this->info("Backup: storage/app/private/{$backupPath}");
        $this->info("Result: storage/app/private/{$applyPath}");

        return self::SUCCESS;
    }

    private function records(): array
    {
        $missing = fn () => ['value' => null, 'status' => 'not_analysed'];
        $available = fn (float|int $value, string $code) => [
            'value' => $value,
            'status' => 'available',
            'source_nutrient_code' => $code,
        ];
        $nutrients = fn (array $values) => collect(config('thaifcd.nutrients'))
            ->mapWithKeys(fn (array $definition) => [
                $definition['code'] => $values[$definition['code']] ?? $missing(),
            ])->all();

        return [
            [
                'lookup_name' => 'MSG',
                'name' => 'MSG',
                'name_th' => 'ผงชูรส',
                'legacy_source' => 'Manufacturer',
                'legacy' => ['energy' => 0, 'protein' => 0, 'carbohydrate' => 0, 'fat' => 0, 'sugar' => 0, 'sodium' => 12280],
                'source' => [
                    'code' => 'AJINOMOTO_LABEL',
                    'name' => 'Ajinomoto Product Label',
                    'publisher' => 'Ajinomoto Co. (Thailand) Ltd.',
                    'website' => 'https://www.ajinomoto.co.th/',
                    'version' => 'accessed 2026-09-27',
                ],
                'source_record_id' => 'AJINOMOTO-TH-AJI-NO-MOTO',
                'reference_name' => 'Monosodium L-glutamate (INS 621), 100%',
                'reference_name_th' => 'ผงชูรส (มอโนโซเดียมแอล-กลูตาเมต) 100%',
                'dataset_name' => 'Manufacturer product page plus formula calculation',
                'source_url' => 'https://www.ajinomoto.co.th/th/our-product/retail-product/aji-no-moto/aji-no-moto/',
                'verification_status' => 'verified_calculation',
                'metadata' => [
                    'composition_basis' => 'Manufacturer declares monosodium L-glutamate (INS 621) 100%.',
                    'sodium_method' => 'Calculated for monosodium L-glutamate monohydrate: Na 22.9898 / molecular mass 187.13 = 12.285%, rounded to 12,280 mg/100 g.',
                    'important' => 'The manufacturer page does not publish a sodium nutrition-panel value. This is a declared-composition calculation, not a laboratory result.',
                    'non_sodium_nutrients' => 'Not analysed in the flexible nutrient table; legacy macro fields remain zero for recipe compatibility.',
                ],
                'nutrients' => $nutrients([
                    'sodium' => $available(12280, 'CALC:Na/C5H8NO4Na.H2O'),
                ]),
            ],
            [
                'lookup_name' => 'Century Egg',
                'name' => 'Egg, domesticated duck, century egg (Pidan)',
                'name_th' => 'ไข่เป็ดเยี่ยวม้า',
                'legacy_source' => 'MEXT',
                'legacy' => ['energy' => 188, 'protein' => 13.7, 'carbohydrate' => 0, 'fat' => 16.5, 'sugar' => 0, 'sodium' => 780],
                'source' => [
                    'code' => 'MEXT_2023',
                    'name' => 'MEXT Japan Food Composition Database',
                    'publisher' => 'Ministry of Education, Culture, Sports, Science and Technology, Japan',
                    'website' => 'https://fooddb.mext.go.jp/',
                    'version' => 'Standard Tables of Food Composition in Japan 2023',
                ],
                'source_record_id' => '12020',
                'reference_name' => 'EGGS/domesticated duck, century egg (Pidan)',
                'reference_name_th' => 'ไข่เป็ดเยี่ยวม้า',
                'dataset_name' => 'Japanese Standard Tables of Food Composition (8th revised edition), supplement 2023',
                'source_url' => 'https://fooddb.mext.go.jp/details/details.pl?ITEM_NO=12_12020_7',
                'verification_status' => 'verified',
                'metadata' => [
                    'basis' => 'Per 100 g edible portion',
                    'scientific_name' => 'Anas platyrhynchos domestica',
                    'refuse_percentage' => 45,
                    'sugar' => 'MEXT does not publish total sugars for this record; flexible value is not_analysed. Legacy sugar is zero only for backward compatibility.',
                    'vitamin_b1' => 'MEXT reports trace (Tr); stored as status trace with no fabricated numeric value.',
                ],
                'nutrients' => $nutrients([
                    'energy' => $available(188, 'MEXT:ENERGY_KCAL'),
                    'protein' => $available(13.7, 'MEXT:PROTEIN'),
                    'carbohydrate' => $available(0, 'MEXT:CARBOHYDRATE'),
                    'fat' => $available(16.5, 'MEXT:FAT'),
                    'sodium' => $available(780, 'MEXT:SODIUM'),
                    'calcium' => $available(90, 'MEXT:CALCIUM'),
                    'phosphorus' => $available(230, 'MEXT:PHOSPHORUS'),
                    'magnesium' => $available(6, 'MEXT:MAGNESIUM'),
                    'potassium' => $available(65, 'MEXT:POTASSIUM'),
                    'iron' => $available(3.0, 'MEXT:IRON'),
                    'zinc' => $available(1.3, 'MEXT:ZINC'),
                    'copper' => $available(0.11, 'MEXT:COPPER'),
                    'selenium' => $available(29, 'MEXT:SELENIUM'),
                    'vitamin_a' => $available(220, 'MEXT:VITAMIN_A_RAE'),
                    'vitamin_d' => $available(6.2, 'MEXT:VITAMIN_D'),
                    'vitamin_b1' => ['value' => null, 'status' => 'trace', 'source_nutrient_code' => 'MEXT:VITAMIN_B1:Tr'],
                    'vitamin_b2' => $available(0.27, 'MEXT:VITAMIN_B2'),
                    'niacin' => $available(0.1, 'MEXT:NIACIN'),
                    'vitamin_c' => $available(0, 'MEXT:VITAMIN_C'),
                    'dietary_fiber' => $available(0, 'MEXT:DIETARY_FIBER'),
                    'saturated_fat' => $available(3.06, 'MEXT:SATURATED_FAT'),
                    'cholesterol' => $available(680, 'MEXT:CHOLESTEROL'),
                    'folate' => $available(63, 'MEXT:FOLATE'),
                    'vitamin_b12' => $available(1.1, 'MEXT:VITAMIN_B12'),
                ]),
            ],
            [
                'lookup_name' => 'Crushed Ice',
                'name' => 'Crushed edible ice (potable water)',
                'name_th' => 'น้ำแข็งบริโภคบด',
                'legacy_source' => 'ReferenceRule',
                'legacy' => ['energy' => 0, 'protein' => 0, 'carbohydrate' => 0, 'fat' => 0, 'sugar' => 0, 'sodium' => 0],
                'source' => [
                    'code' => 'WATER_RULE',
                    'name' => 'Edible Ice Water Rule',
                    'publisher' => 'FoodCourtCare',
                    'website' => 'https://food.fda.moph.go.th/food-law/f2-ice',
                    'version' => 'Rule reviewed 2026-09-27',
                ],
                'source_record_id' => 'EDIBLE-ICE-AS-WATER-V1',
                'reference_name' => 'Crushed edible ice treated as potable water',
                'reference_name_th' => 'น้ำแข็งบริโภคบด คำนวณเสมือนน้ำบริโภค',
                'dataset_name' => 'FoodCourtCare documented reference rule',
                'source_url' => 'https://food.fda.moph.go.th/food-law/f2-ice',
                'verification_status' => 'reference_rule',
                'metadata' => [
                    'rule' => 'Energy, protein, carbohydrate, fat, and sugar are zero. Mineral and vitamin values depend on the source water and are not inferred.',
                    'sodium' => 'Legacy sodium is zero for recipe compatibility; flexible sodium is not_analysed until the ice supplier provides a water analysis.',
                    'regulatory_context' => 'Thai FDA edible-ice regulation is used to establish that this is edible ice, not to claim a specific mineral composition.',
                ],
                'nutrients' => $nutrients([
                    'energy' => $available(0, 'RULE:WATER:ENERGY'),
                    'protein' => $available(0, 'RULE:WATER:PROTEIN'),
                    'carbohydrate' => $available(0, 'RULE:WATER:CARBOHYDRATE'),
                    'fat' => $available(0, 'RULE:WATER:FAT'),
                    'sugar' => $available(0, 'RULE:WATER:SUGAR'),
                ]),
            ],
        ];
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
            'nutrition_sources',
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
