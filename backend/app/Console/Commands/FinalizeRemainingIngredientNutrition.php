<?php

namespace App\Console\Commands;

use App\Models\Ingredient;
use App\Models\IngredientNutrientValue;
use App\Models\IngredientSourceReference;
use App\Models\NutrientDefinition;
use App\Models\NutritionSource;
use App\Services\AnamaiThaiFcdClient;
use App\Services\ThaiFcdClient;
use App\Services\UsdaFoodDataCentralClient;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;
use RuntimeException;

class FinalizeRemainingIngredientNutrition extends Command
{
    protected $signature = 'ingredients:nutrition-finalize-remaining
        {--apply : Apply all reviewed direct and standard-recipe records}
        {--yes : Confirm the transactional update}';

    protected $description = 'Resolve the final 33 ingredients with reviewed ThaiFCD/USDA records or traceable standard-recipe calculations.';

    public function handle(
        ThaiFcdClient $inmu,
        AnamaiThaiFcdClient $anamai,
        UsdaFoodDataCentralClient $usda,
    ): int {
        $definitions = NutrientDefinition::query()->orderBy('sort_order')->get()->keyBy('code');
        if ($definitions->count() !== 26) {
            throw new RuntimeException("Expected 26 nutrient definitions; found {$definitions->count()}.");
        }

        $catalog = collect($usda->catalog())->keyBy('fdc_id');
        $directRows = collect($this->directRecords())->map(function (array $record) use ($inmu, $anamai, $usda, $catalog) {
            $ingredient = Ingredient::query()->findOrFail($record['ingredient_id']);
            $source = $record['source'];

            if ($source === 'USDA') {
                $food = $catalog->get((string) $record['record_id']);
                if (! $food || strcasecmp($food['name'], $record['expected_name']) !== 0) {
                    throw new RuntimeException("Reviewed USDA record {$record['record_id']} is missing or changed.");
                }
                $nutrients = $usda->expandNutrients($food['nutrients']);
                $sourceRecordId = (string) $food['fdc_id'];
                $referenceName = $food['name'];
                $datasetName = $food['data_type'];
                $datasetVersion = $food['release'];
                $sourceUrl = $food['source_url'];
            } else {
                $client = $source === 'INMU' ? $inmu : $anamai;
                $food = $client->food((string) $record['record_id']);
                $nutrients = $this->normaliseSourceGaps($client->selectedNutrients($food));
                $sourceRecordId = $source.':'.$record['record_id'];
                $referenceName = trim((string) ($food['name'] ?? $record['expected_name']));
                $datasetName = 'ThaiFCD '.$source;
                $datasetVersion = 'accessed 2026-09-27';
                $sourceUrl = $food['source_url'];
            }

            return [
                ...$record,
                'original_name' => $ingredient->name,
                'original_name_th' => $ingredient->name_th,
                'source_code' => $source === 'USDA' ? 'USDA_FDC' : 'THAIFCD',
                'legacy_source' => $source === 'USDA' ? 'USDA' : 'ThaiFCD',
                'source_record_id' => $sourceRecordId,
                'reference_name' => $referenceName,
                'dataset_name' => $datasetName,
                'dataset_version' => $datasetVersion,
                'source_url' => $sourceUrl,
                'nutrients' => $nutrients,
            ];
        })->keyBy('ingredient_id');

        $formulaRows = collect($this->formulaRecords())->map(function (array $record) use ($directRows, $catalog, $usda) {
            $ingredient = Ingredient::query()->findOrFail($record['ingredient_id']);

            return [
                ...$record,
                'original_name' => $ingredient->name,
                'original_name_th' => $ingredient->name_th,
                'source_code' => 'FCC_STD_RECIPE',
                'legacy_source' => 'ReferenceRule',
                'source_record_id' => 'FCC-STD-ING-'.$record['ingredient_id'].'-V1',
                'reference_name' => $record['name'],
                'dataset_name' => 'FoodCourtCare standard ingredient recipe',
                'dataset_version' => '1.0',
                'source_url' => null,
                'verification_status' => 'derived_recipe',
                'nutrients' => $this->calculateFormula($record['components'], $directRows, $catalog, $usda),
            ];
        })->keyBy('ingredient_id');

        $palmOil = $this->palmOilRecord($catalog, $usda);
        $rows = $directRows->merge($formulaRows)->values();
        $stamp = now()->format('Ymd_His');
        $dryRunPath = "nutrition_reference/reports/remaining_ingredients_dry_run_{$stamp}.json";
        Storage::disk('local')->put($dryRunPath, json_encode([
            'mode' => 'dry_run',
            'created_at' => now()->toIso8601String(),
            'existing_ingredient_count' => $rows->count(),
            'new_ingredient_count' => 1,
            'policy' => [
                'direct' => 'Exact or explicitly reviewed nearest preparation record from ThaiFCD/USDA.',
                'derived' => 'Weighted standard recipe. A nutrient remains not_analysed if any nutrient-bearing component lacks that nutrient.',
                'water' => 'Unlisted recipe balance is potable water and contributes zero nutrients.',
            ],
            'rows' => $rows,
            'new_ingredient' => $palmOil,
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
        $this->info("Dry run: storage/app/private/{$dryRunPath}");
        $this->table(['Method', 'Count'], [
            ['Direct ThaiFCD/USDA', $directRows->count()],
            ['Derived standard recipe', $formulaRows->count()],
            ['New split ingredient', 1],
        ]);

        if (! $this->option('apply')) {
            $this->warn('No database values were changed. Re-run with --apply --yes after reviewing the report.');

            return self::SUCCESS;
        }
        if (! $this->option('yes')) {
            $this->error('Apply cancelled. The --yes flag is required.');

            return self::FAILURE;
        }

        $backupPath = "nutrition_reference/backups/ingredients_before_remaining_{$stamp}.json";
        $resultPath = "nutrition_reference/reports/remaining_ingredients_apply_{$stamp}.json";
        $this->writeBackup($backupPath);

        $applied = DB::transaction(function () use ($rows, $palmOil, $definitions) {
            $result = [];
            foreach ($rows as $row) {
                $ingredient = Ingredient::query()->lockForUpdate()->findOrFail($row['ingredient_id']);
                if ($ingredient->name !== $row['original_name']) {
                    throw new RuntimeException("Ingredient {$ingredient->id} changed after dry run; import aborted.");
                }
                $result[] = $this->applyRow($ingredient, $row, $definitions);
            }

            $soybean = Ingredient::query()->findOrFail(8);
            $palm = Ingredient::query()->firstOrCreate(
                ['name' => $palmOil['name'], 'vendor_id' => null],
                [
                    'name_th' => $palmOil['name_th'],
                    'category_id' => $soybean->category_id,
                    'base_unit' => $soybean->base_unit,
                    'display_unit' => $soybean->display_unit,
                    'weight_per_unit' => $soybean->weight_per_unit,
                    'density_g_per_ml' => 0.891,
                    'cost_per_unit' => $soybean->cost_per_unit,
                    'supplier' => $soybean->supplier,
                    'notes' => 'Split from the former generic Cooking Oil record.',
                    'is_active' => true,
                    'nutrition_source' => 'USDA',
                ]
            );
            $palmRow = [...$palmOil, 'ingredient_id' => $palm->id, 'original_name' => $palm->name, 'original_name_th' => $palm->name_th];
            $result[] = $this->applyRow($palm, $palmRow, $definitions);

            DB::table('recipe_ingredients')->whereIn('id', [1484, 1492, 1294, 1297])->update(['ingredient_id' => $palm->id]);
            DB::table('recipe_template_ingredients')->whereIn('id', [32, 363, 371])->update(['ingredient_id' => $palm->id]);

            return $result;
        });

        Storage::disk('local')->put($resultPath, json_encode([
            'applied_at' => now()->toIso8601String(),
            'dry_run_path' => $dryRunPath,
            'backup_path' => $backupPath,
            'count' => count($applied),
            'rows' => $applied,
        ], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
        $this->info(count($applied).' records were applied transactionally (33 existing + 1 new palm-oil record).');
        $this->info("Backup: storage/app/private/{$backupPath}");
        $this->info("Result: storage/app/private/{$resultPath}");

        return self::SUCCESS;
    }

    private function applyRow(Ingredient $ingredient, array $row, $definitions): array
    {
        foreach (array_filter([$row['original_name'] ?? null, $row['original_name_th'] ?? null]) as $alias) {
            if (! in_array($alias, [$row['name'], $row['name_th']], true)) {
                $ingredient->aliases()->firstOrCreate(['alias' => trim((string) $alias)]);
            }
        }

        $legacyCodes = [
            'energy' => 'calories_100g', 'protein' => 'protein_100g',
            'carbohydrate' => 'carbs_100g', 'fat' => 'fat_100g',
            'sugar' => 'sugar_100g', 'sodium' => 'sodium_100g',
        ];
        $updates = [
            'name' => $row['name'],
            'name_th' => $row['name_th'],
            'nutrition_source' => $row['legacy_source'],
        ];
        foreach ($legacyCodes as $code => $column) {
            $value = data_get($row, "nutrients.{$code}.value");
            $updates[$column] = is_numeric($value) ? round((float) $value, 4) : 0;
        }
        $ingredient->update($updates);

        $source = $this->source($row['source_code']);
        $reference = IngredientSourceReference::query()->updateOrCreate(
            [
                'ingredient_id' => $ingredient->id,
                'nutrition_source_id' => $source->id,
                'source_record_id' => $row['source_record_id'],
            ],
            [
                'reference_name' => $row['reference_name'],
                'reference_name_th' => $row['name_th'],
                'dataset_name' => $row['dataset_name'],
                'dataset_version' => $row['dataset_version'],
                'source_url' => $row['source_url'],
                'reference_basis_amount' => 100,
                'reference_basis_unit' => 'g',
                'verification_status' => $row['verification_status'] ?? 'verified',
                'verified_at' => now(),
                'metadata' => [
                    'reason' => $row['reason'],
                    'components' => $row['components'] ?? null,
                    'reviewed_at' => now()->toIso8601String(),
                ],
            ]
        );
        $reference->markAsPrimary();

        foreach ($definitions as $code => $definition) {
            $nutrient = $row['nutrients'][$code] ?? ['value' => null, 'status' => 'not_analysed'];
            IngredientNutrientValue::query()->updateOrCreate(
                ['ingredient_id' => $ingredient->id, 'nutrient_definition_id' => $definition->id],
                [
                    'source_reference_id' => $reference->id,
                    'value' => is_numeric($nutrient['value'] ?? null) ? round((float) $nutrient['value'], 4) : null,
                    'status' => $nutrient['status'] ?? 'not_analysed',
                    'source_nutrient_code' => $nutrient['source_tag'] ?? null,
                ]
            );
        }

        return [
            'ingredient_id' => $ingredient->id,
            'name' => $ingredient->name,
            'name_th' => $ingredient->name_th,
            'source_code' => $row['source_code'],
            'source_record_id' => $row['source_record_id'],
        ];
    }

    private function calculateFormula(array $components, $directRows, $catalog, UsdaFoodDataCentralClient $usda): array
    {
        $profiles = [];
        foreach ($components as $component) {
            if (($component['type'] ?? 'ingredient') === 'water') {
                $profiles[] = ['weight' => $component['weight'], 'nutrients' => $this->zeroProfile()];
                continue;
            }
            if (($component['type'] ?? 'ingredient') === 'usda') {
                $food = $catalog->get((string) $component['id']);
                if (! $food) {
                    throw new RuntimeException("USDA component {$component['id']} was not found.");
                }
                $profiles[] = ['weight' => $component['weight'], 'nutrients' => $usda->expandNutrients($food['nutrients'])];
                continue;
            }

            $id = (int) $component['id'];
            if ($directRows->has($id)) {
                $profile = $directRows->get($id)['nutrients'];
            } else {
                $profile = IngredientNutrientValue::query()
                    ->where('ingredient_id', $id)
                    ->with('definition:id,code')
                    ->get()
                    ->mapWithKeys(fn ($value) => [$value->definition->code => [
                        'value' => $value->value === null ? null : (float) $value->value,
                        'status' => $value->status,
                    ]])->all();
            }
            $profiles[] = ['weight' => $component['weight'], 'nutrients' => $profile];
        }

        return collect(config('thaifcd.nutrients'))->mapWithKeys(function (array $definition) use ($profiles) {
            $code = $definition['code'];
            $missing = collect($profiles)->contains(function (array $profile) use ($code) {
                $nutrient = $profile['nutrients'][$code] ?? null;

                return ($nutrient['status'] ?? null) !== 'available' || ! is_numeric($nutrient['value'] ?? null);
            });
            $value = $missing ? null : collect($profiles)->sum(
                fn (array $profile) => ((float) $profile['nutrients'][$code]['value']) * ((float) $profile['weight'] / 100)
            );

            return [$code => [
                'value' => $value === null ? null : round($value, 4),
                'status' => $value === null ? 'not_analysed' : 'available',
                'source_tag' => 'FCC_WEIGHTED_RECIPE',
            ]];
        })->all();
    }

    private function zeroProfile(): array
    {
        return collect(config('thaifcd.nutrients'))->mapWithKeys(fn (array $definition) => [
            $definition['code'] => ['value' => 0, 'status' => 'available'],
        ])->all();
    }

    private function source(string $code): NutritionSource
    {
        $attributes = match ($code) {
            'THAIFCD' => ['name' => 'ThaiFCD', 'publisher' => 'Institute of Nutrition, Mahidol University', 'website' => 'https://inmu.mahidol.ac.th/thaifcd/'],
            'USDA_FDC' => ['name' => 'USDA', 'publisher' => 'USDA Agricultural Research Service', 'website' => 'https://fdc.nal.usda.gov/'],
            'FCC_STD_RECIPE' => ['name' => 'FoodCourtCare Standard Recipe', 'publisher' => 'FoodCourtCare', 'website' => null],
            default => throw new RuntimeException("Unsupported nutrition source {$code}."),
        };

        return NutritionSource::query()->updateOrCreate(['code' => $code], [...$attributes, 'version' => '1.0', 'is_active' => true]);
    }

    private function normaliseSourceGaps(array $nutrients): array
    {
        $energy = data_get($nutrients, 'energy.value');
        $estimated = ((float) (data_get($nutrients, 'protein.value') ?? 0) * 4)
            + ((float) (data_get($nutrients, 'carbohydrate.value') ?? 0) * 4)
            + ((float) (data_get($nutrients, 'fat.value') ?? 0) * 9);
        if (is_numeric($energy) && (float) $energy <= 0 && $estimated >= 5) {
            $nutrients['energy']['value'] = null;
            $nutrients['energy']['status'] = 'not_analysed';
        }

        return $nutrients;
    }

    private function palmOilRecord($catalog, UsdaFoodDataCentralClient $usda): array
    {
        $food = $catalog->get('171015');
        if (! $food || $food['name'] !== 'Oil, palm') {
            throw new RuntimeException('Reviewed USDA palm-oil record 171015 is missing or changed.');
        }

        return [
            'name' => 'Oil, palm',
            'name_th' => 'น้ำมันปาล์ม',
            'source_code' => 'USDA_FDC',
            'legacy_source' => 'USDA',
            'source_record_id' => '171015',
            'reference_name' => $food['name'],
            'dataset_name' => $food['data_type'],
            'dataset_version' => $food['release'],
            'source_url' => $food['source_url'],
            'verification_status' => 'verified',
            'reason' => 'Exact palm oil record; introduced by splitting the former generic Cooking Oil ingredient.',
            'nutrients' => $usda->expandNutrients($food['nutrients']),
        ];
    }

    private function directRecords(): array
    {
        return [
            ['ingredient_id' => 8, 'source' => 'USDA', 'record_id' => '171411', 'expected_name' => 'Oil, soybean, salad or cooking', 'name' => 'Oil, soybean, salad or cooking', 'name_th' => 'น้ำมันถั่วเหลืองสำหรับปรุงอาหาร', 'reason' => 'The generic cooking oil was split; stir-fry and general cooking retain this soybean-oil record.'],
            ['ingredient_id' => 41, 'source' => 'INMU', 'record_id' => '277', 'expected_name' => 'Sauce, soy, dark, formula 1, salty', 'name' => 'Sauce, soy, dark, formula 1, salty', 'name_th' => 'ซีอิ๊วดำเค็ม สูตร 1', 'reason' => 'Exact dark salty soy-sauce class; formula 1 selected as the explicit canonical variant.'],
            ['ingredient_id' => 48, 'source' => 'INMU', 'record_id' => '507', 'expected_name' => 'Chinese morning glory, raw', 'name' => 'Chinese morning glory, raw', 'name_th' => 'ผักบุ้งจีน ดิบ', 'reason' => 'The generic morning glory was resolved to the common Chinese water-convolvulus raw ingredient.'],
            ['ingredient_id' => 49, 'source' => 'INMU', 'record_id' => '371', 'expected_name' => 'Black fermented soybean paste', 'name' => 'Black fermented soybean paste', 'name_th' => 'เต้าเจี้ยวดำ', 'reason' => 'The generic fermented soybean paste was resolved to the black ThaiFCD variant.'],
            ['ingredient_id' => 53, 'source' => 'INMU', 'record_id' => '986', 'expected_name' => 'Sausage, Chinese, pork, fried', 'name' => 'Sausage, Chinese, pork, fried', 'name_th' => 'กุนเชียงหมูทอด', 'reason' => 'Exact pork Chinese-sausage record in its ready-to-use fried state.'],
            ['ingredient_id' => 54, 'source' => 'INMU', 'record_id' => '1157', 'expected_name' => 'Crab, serrated mud, meat', 'name' => 'Crab, serrated mud, meat', 'name_th' => 'เนื้อปูทะเล', 'reason' => 'Reviewed ThaiFCD edible crab-meat record; imitation crab was rejected.'],
            ['ingredient_id' => 61, 'source' => 'INMU', 'record_id' => '297', 'expected_name' => 'Paste, curry, panang', 'name' => 'Paste, curry, panang', 'name_th' => 'น้ำพริกแกงพะแนง', 'reason' => 'Exact Panang curry-paste identity.'],
            ['ingredient_id' => 64, 'source' => 'INMU', 'record_id' => '1392', 'expected_name' => 'Melted sugar paste', 'name' => 'Melted sugar paste', 'name_th' => 'น้ำตาลปี๊บ (น้ำตาลหลอม)', 'reason' => 'The previous Palm Sugar label was too specific; renamed to the exact generic ThaiFCD melted sugar-paste record.'],
            ['ingredient_id' => 69, 'source' => 'INMU', 'record_id' => '549', 'expected_name' => 'Pepper, sweet, green, raw', 'name' => 'Pepper, sweet, green, raw', 'name_th' => 'พริกหวานสีเขียว ดิบ', 'reason' => 'The ambiguous sweet pepper was resolved to the green raw variant.'],
            ['ingredient_id' => 79, 'source' => 'INMU', 'record_id' => '174', 'expected_name' => 'Noodles, wheat, fresh', 'name' => 'Noodles, wheat, fresh (Khao soi style)', 'name_th' => 'เส้นข้าวซอยชนิดเส้นบะหมี่สด', 'reason' => 'Khao-soi noodles are represented by the closest unseasoned fresh wheat-noodle record.'],
            ['ingredient_id' => 81, 'source' => 'USDA', 'record_id' => '169773', 'expected_name' => 'Potsticker or wonton, pork and vegetable, frozen, unprepared', 'name' => 'Potsticker or wonton, pork and vegetable, frozen, unprepared', 'name_th' => 'เกี๊ยวหมูและผัก แช่แข็ง ยังไม่ปรุง', 'reason' => 'Exact generic pork-and-vegetable wonton product state.'],
            ['ingredient_id' => 91, 'source' => 'USDA', 'record_id' => '172802', 'expected_name' => 'Wonton wrappers (includes egg roll wrappers)', 'name' => 'Wonton wrappers (includes egg roll wrappers)', 'name_th' => 'แผ่นเกี๊ยวและแผ่นปอเปี๊ยะ', 'reason' => 'Closest official unfilled wrapper record; the previous gyoza-only label was too specific.'],
            ['ingredient_id' => 105, 'source' => 'ANAMAI', 'record_id' => '09045', 'expected_name' => '3-in-1 Instant Thai Milk Tea Powder', 'name' => '3-in-1 Instant Thai Milk Tea Powder', 'name_th' => 'ชาไทยปรุงสำเร็จ 3 อิน 1 ชนิดผง', 'reason' => 'Exact analysed Thai instant milk-tea powder; pure tea-leaf powder was not implied.'],
            ['ingredient_id' => 107, 'source' => 'ANAMAI', 'record_id' => '14082', 'expected_name' => '100% Arabica, medium roast, ground coffee', 'name' => '100% Arabica, medium roast, ground coffee', 'name_th' => 'กาแฟอาราบิก้า 100% คั่วกลาง บด', 'reason' => 'Exact unbrewed ground-coffee powder record.'],
            ['ingredient_id' => 112, 'source' => 'INMU', 'record_id' => '1625', 'expected_name' => 'Grass jelly (Chao kuai)', 'name' => 'Grass jelly (Chao kuai)', 'name_th' => 'เฉาก๊วย', 'reason' => 'Exact plain grass-jelly record; grass-jelly drink was rejected.'],
            ['ingredient_id' => 119, 'source' => 'USDA', 'record_id' => '174256', 'expected_name' => 'Mung beans, mature seeds, raw', 'name' => 'Mung beans, mature seeds, raw', 'name_th' => 'ถั่วเขียวเมล็ดแก่ ดิบ', 'reason' => 'The former toasted label had no defensible source record and was changed to the exact raw ingredient, consistent with the raw-first policy.'],
            ['ingredient_id' => 133, 'source' => 'USDA', 'record_id' => '168449', 'expected_name' => 'Pumpkin, cooked, boiled, drained, without salt', 'name' => 'Pumpkin, cooked, boiled or steamed, without salt', 'name_th' => 'ฟักทองต้มหรือนึ่ง ไม่เติมเกลือ', 'reason' => 'Boiled unsalted pumpkin is the closest official moist-heat record to steamed pumpkin.'],
            ['ingredient_id' => 156, 'source' => 'USDA', 'record_id' => '171319', 'expected_name' => 'Spices, chili powder', 'name' => 'Spices, chili powder', 'name_th' => 'พริกป่นแห้ง', 'reason' => 'Exact dried chili-powder class.'],
        ];
    }

    private function formulaRecords(): array
    {
        $i = fn (int $id, float $weight) => ['type' => 'ingredient', 'id' => $id, 'weight' => $weight];
        $u = fn (string $id, float $weight) => ['type' => 'usda', 'id' => $id, 'weight' => $weight];
        $w = fn (float $weight) => ['type' => 'water', 'id' => 'water', 'weight' => $weight];

        return [
            ['ingredient_id' => 35, 'name' => 'Tom yum seasoning paste, standard recipe', 'name_th' => 'เครื่องต้มยำ สูตรมาตรฐาน', 'reason' => 'Calculated from a documented 100 g standard aromatic paste because no exact analysed generic product exists.', 'components' => [$i(38, 25), $i(39, 20), $i(89, 15), $i(9, 15), $i(33, 10), $i(37, 5), $i(11, 5), $i(15, 5)]],
            ['ingredient_id' => 63, 'name' => 'Hung Lay curry paste, standard recipe', 'name_th' => 'พริกแกงฮังเล สูตรมาตรฐาน', 'reason' => 'Calculated from a standard northern curry-paste composition; complete Hung Lay curry dishes were rejected.', 'components' => [$i(34, 50), $i(89, 15), $i(9, 10), $i(38, 10), $i(39, 5), $i(158, 4), $i(16, 2), $i(14, 2), $i(15, 2)]],
            ['ingredient_id' => 84, 'name' => 'Nam Ngiao curry paste, standard recipe', 'name_th' => 'พริกแกงน้ำเงี้ยว สูตรมาตรฐาน', 'reason' => 'Calculated from a standard northern Nam Ngiao paste composition.', 'components' => [$i(34, 50), $i(49, 15), $i(89, 10), $i(9, 10), $i(38, 5), $i(15, 5), $i(33, 5)]],
            ['ingredient_id' => 95, 'name' => 'Pork satay marinade, standard recipe', 'name_th' => 'เครื่องหมักหมูสะเต๊ะ สูตรมาตรฐาน', 'reason' => 'Calculated from a standard coconut-milk and spice marinade.', 'components' => [$i(60, 35), $i(34, 15), $i(14, 15), $i(11, 10), $i(9, 5), $i(158, 5), $i(149, 5), $i(15, 2), $w(8)]],
            ['ingredient_id' => 99, 'name' => 'Ajad cucumber relish, standard recipe', 'name_th' => 'น้ำจิ้มอาจาด สูตรมาตรฐาน', 'reason' => 'Calculated from cucumber, sugar, distilled vinegar, chilli, salt, and water.', 'components' => [$i(42, 40), $i(14, 30), $u('172237', 20), $i(33, 3), $i(15, 2), $w(5)]],
            ['ingredient_id' => 113, 'name' => 'Sweet coconut sticky rice, standard recipe', 'name_th' => 'ข้าวเหนียวมูน สูตรมาตรฐาน', 'reason' => 'The former English name was generic; values are calculated for the Thai coconut sticky-rice preparation named in name_th.', 'components' => [$i(135, 70), $i(60, 20), $i(14, 9), $i(15, 1)]],
            ['ingredient_id' => 115, 'name' => 'Bua Loy glutinous rice balls, uncooked dough', 'name_th' => 'เม็ดบัวลอย แป้งดิบ', 'reason' => 'Calculated as 90% glutinous rice flour and 10% water; the complete coconut-milk dessert record was rejected.', 'components' => [$u('1104867', 90), $w(10)]],
            ['ingredient_id' => 116, 'name' => 'Coconut ice cream base, standard recipe', 'name_th' => 'เบสไอศกรีมกะทิ สูตรมาตรฐาน', 'reason' => 'Calculated from coconut milk, sugar, whole milk, salt, and water.', 'components' => [$i(60, 60), $i(14, 25), $i(17, 10), $i(15, 0.5), $w(4.5)]],
            ['ingredient_id' => 130, 'name' => 'Balsamic vinaigrette, standard recipe', 'name_th' => 'น้ำสลัดบัลซามิก สูตรมาตรฐาน', 'reason' => 'Calculated from olive oil, USDA balsamic vinegar, sugar, salt, and water.', 'components' => [$i(129, 50), $u('172241', 40), $i(14, 5), $i(15, 1), $w(4)]],
            ['ingredient_id' => 160, 'name' => 'Three-flavor dipping sauce, standard recipe', 'name_th' => 'น้ำจิ้มสามรส สูตรมาตรฐาน', 'reason' => 'Calculated from the standard sweet, sour, salty, chilli, and garlic composition.', 'components' => [$i(14, 35), $i(11, 15), $u('172237', 20), $i(65, 15), $i(9, 5), $i(33, 5), $w(5)]],
            ['ingredient_id' => 162, 'name' => 'Tamarind dipping sauce, standard recipe', 'name_th' => 'น้ำจิ้มมะขาม สูตรมาตรฐาน', 'reason' => 'Calculated from tamarind, sugar, fish sauce, garlic, chilli, and water.', 'components' => [$i(65, 35), $i(14, 35), $i(11, 15), $i(9, 5), $i(33, 3), $w(7)]],
            ['ingredient_id' => 163, 'name' => 'Jaew dipping sauce, standard recipe', 'name_th' => 'น้ำจิ้มแจ่ว สูตรมาตรฐาน', 'reason' => 'Calculated from fish sauce, lime juice, sugar, toasted rice, chilli, coriander, and water.', 'components' => [$i(11, 30), $i(40, 25), $i(14, 10), $i(155, 10), $i(156, 5), $i(149, 5), $w(15)]],
            ['ingredient_id' => 164, 'name' => 'Chicken rice dipping sauce, standard recipe', 'name_th' => 'น้ำจิ้มข้าวมันไก่ สูตรมาตรฐาน', 'reason' => 'Calculated from fermented soybean paste, soy sauce, vinegar, ginger, garlic, sugar, chilli, and water.', 'components' => [$i(49, 25), $i(10, 15), $u('172237', 20), $i(68, 10), $i(9, 10), $i(14, 10), $i(33, 5), $w(5)]],
            ['ingredient_id' => 165, 'name' => 'Braised pork leg dipping sauce, standard recipe', 'name_th' => 'น้ำจิ้มขาหมู สูตรมาตรฐาน', 'reason' => 'Calculated from distilled vinegar, chilli, garlic, sugar, salt, and water.', 'components' => [$u('172237', 50), $i(33, 20), $i(9, 15), $i(14, 10), $i(15, 2), $w(3)]],
            ['ingredient_id' => 169, 'name' => 'Black-vinegar dipping sauce, standard recipe', 'name_th' => 'จิ๊กโฉ่ว สูตรมาตรฐาน', 'reason' => 'Calculated using analysed dark vinegar as the closest documented proxy plus soy sauce, sugar, and chilli; metadata preserves the proxy limitation.', 'components' => [$u('172241', 70), $i(10, 15), $i(14, 10), $i(33, 5)]],
        ];
    }

    private function writeBackup(string $path): void
    {
        $tables = ['ingredients', 'ingredient_nutritions', 'ingredient_source_references', 'ingredient_nutrient_values', 'ingredient_aliases', 'recipe_ingredients', 'recipe_template_ingredients', 'inventory_items', 'inventory_transactions'];
        $payload = ['created_at' => now()->toIso8601String(), 'database' => DB::connection()->getDatabaseName(), 'tables' => []];
        foreach ($tables as $table) {
            if (Schema::hasTable($table)) {
                $payload['tables'][$table] = DB::table($table)->orderBy('id')->get()->map(fn ($row) => (array) $row)->all();
            }
        }
        Storage::disk('local')->put($path, json_encode($payload, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES));
    }
}
