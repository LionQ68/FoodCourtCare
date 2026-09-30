<?php

namespace App\Services;

use App\Models\Ingredient;
use App\Models\NutrientDefinition;
use Illuminate\Validation\ValidationException;

class NutritionCalculator
{
    private const NUTRIENTS = ['calories', 'protein', 'carbs', 'fat', 'sugar', 'sodium'];

    private const PRIMARY_NUTRIENT_CODES = [
        'energy',
        'protein',
        'carbohydrate',
        'fat',
        'sugar',
        'sodium',
    ];

    private const LEGACY_ATTRIBUTE_BY_CODE = [
        'energy' => 'calories_100g',
        'protein' => 'protein_100g',
        'carbohydrate' => 'carbs_100g',
        'fat' => 'fat_100g',
        'sugar' => 'sugar_100g',
        'sodium' => 'sodium_100g',
    ];

    private const LEGACY_KEY_BY_CODE = [
        'energy' => 'calories',
        'protein' => 'protein',
        'carbohydrate' => 'carbs',
        'fat' => 'fat',
        'sugar' => 'sugar',
        'sodium' => 'sodium',
    ];

    /** Warnings accumulated by volumeToGrams() during a single calculate() call. */
    private array $pendingDensityWarnings = [];

    /**
     * Authoritative calculation path used by preview, create, and update.
     *
     * Original quantity/unit are retained by the recipe. converted_quantity_g is
     * the audited raw gram-equivalent before any optional loss adjustment.
     */
    public function calculate(
        array $rows,
        int $servings = 1,
        ?int $vendorId = null,
        ?float $cookedBatchWeightG = null
    ): array {
        if ($servings < 1) {
            throw ValidationException::withMessages([
                'servings' => ['Servings must be at least 1.'],
            ]);
        }

        if ($cookedBatchWeightG !== null
            && (! is_finite($cookedBatchWeightG) || $cookedBatchWeightG <= 0)) {
            throw ValidationException::withMessages([
                'cooked_batch_weight_g' => ['Cooked batch weight must be greater than zero.'],
            ]);
        }

        if ($rows === []) {
            throw ValidationException::withMessages([
                'ingredients' => ['At least one recipe ingredient is required.'],
            ]);
        }

        $this->assertNoDuplicateIngredients($rows);

        $ingredientIds = collect($rows)
            ->pluck('ingredient_id')
            ->filter()
            ->map(fn ($id) => (int) $id)
            ->unique()
            ->values();

        $ingredients = Ingredient::query()
            ->with(['category', 'nutrientValues.definition'])
            ->whereIn('id', $ingredientIds)
            ->where('is_active', true)
            ->when($vendorId !== null, function ($query) use ($vendorId) {
                $query->where(function ($scope) use ($vendorId) {
                    $scope->whereNull('vendor_id')->orWhere('vendor_id', $vendorId);
                });
            })
            ->get()
            ->keyBy('id');

        if ($ingredients->count() !== $ingredientIds->count()) {
            $missing = $ingredientIds->reject(fn ($id) => $ingredients->has($id))->values();
            throw ValidationException::withMessages([
                'ingredients' => ['One or more ingredients are inactive, unavailable, or outside this vendor.'],
                'ingredient_ids' => $missing->all(),
            ]);
        }

        $definitions = $this->nutrientDefinitions();
        $totalsByCode = array_fill_keys(array_column($definitions, 'code'), 0.0);
        $statusesByCode = array_fill_keys(array_column($definitions, 'code'), 'available');
        $hasNumericValueByCode = array_fill_keys(array_column($definitions, 'code'), false);
        $contributions = [];
        $warnings = [];
        $this->pendingDensityWarnings = []; // reset for each call

        foreach (array_values($rows) as $index => $row) {
            $ingredient = $ingredients->get((int) ($row['ingredient_id'] ?? 0));
            $quantity = (float) ($row['quantity'] ?? 0);
            $unit = trim((string) ($row['unit'] ?? ''));
            $lossPercent = (float) ($row['loss_percent'] ?? 0);

            if ($quantity <= 0) {
                throw ValidationException::withMessages([
                    "ingredients.$index.quantity" => ['Quantity must be greater than zero.'],
                ]);
            }

            if ($unit === '') {
                throw ValidationException::withMessages([
                    "ingredients.$index.unit" => ['A unit is required.'],
                ]);
            }

            if ($lossPercent < 0 || $lossPercent > 100) {
                throw ValidationException::withMessages([
                    "ingredients.$index.loss_percent" => ['Loss percent must be between 0 and 100.'],
                ]);
            }

            $convertedGrams = $this->convertToGrams($ingredient, $quantity, $unit, $index);
            $calculationGrams = $convertedGrams * (1 - ($lossPercent / 100));
            $multiplier = $calculationGrams / 100;
            $nutritionByCode = [];
            $nutritionStatuses = [];
            $incompletePrimaryNutrition = false;
            $missingPrimaryNutrients = [];
            $flexibleValues = $ingredient->nutrientValues
                ->filter(fn ($item) => $item->definition !== null)
                ->keyBy(fn ($item) => $item->definition->code);
            $usesFlexibleNutrition = $flexibleValues->isNotEmpty();

            foreach ($definitions as $definition) {
                $code = $definition['code'];
                $value = null;
                $status = 'not_analysed';

                if ($usesFlexibleNutrition) {
                    $storedValue = $flexibleValues->get($code);
                    if ($storedValue !== null) {
                        $value = $storedValue->value === null
                            ? null
                            : (float) $storedValue->value;
                        $status = (string) $storedValue->status;
                    }
                } elseif (isset(self::LEGACY_ATTRIBUTE_BY_CODE[$code])) {
                    $legacyValue = $ingredient->{self::LEGACY_ATTRIBUTE_BY_CODE[$code]};
                    $value = $legacyValue === null ? null : (float) $legacyValue;
                    $status = $value === null ? 'not_analysed' : 'available';
                }

                if ($status === 'available' && $value === null) {
                    $status = 'not_analysed';
                }
                if ($value !== null && $value < 0) {
                    throw ValidationException::withMessages([
                        "ingredients.$index.ingredient_id" => ["{$ingredient->name} has invalid negative nutrition data."],
                    ]);
                }

                $contribution = $value === null ? null : $value * $multiplier;
                $nutritionByCode[$code] = $contribution;
                $nutritionStatuses[$code] = $status;
                if ($contribution !== null) {
                    $totalsByCode[$code] += $contribution;
                    $hasNumericValueByCode[$code] = true;
                }
                $statusesByCode[$code] = $this->mergeNutritionStatus(
                    $statusesByCode[$code],
                    $status
                );

                if (in_array($code, self::PRIMARY_NUTRIENT_CODES, true)
                    && $status === 'not_analysed') {
                    $incompletePrimaryNutrition = true;
                    $missingPrimaryNutrients[] = $definition['name_th'];
                }
            }

            // Flush any density fallback warnings produced by volumeToGrams()
            foreach ($this->pendingDensityWarnings as $dw) {
                $warnings[] = $dw;
            }
            $this->pendingDensityWarnings = [];

            if ($convertedGrams > 5000) {
                $warnings[] = $this->warning('unusually_large_quantity', $ingredient, 'Converted quantity is unusually large.');
            }
            if ($incompletePrimaryNutrition) {
                $warnings[] = $this->warning(
                    'incomplete_nutrition',
                    $ingredient,
                    "ข้อมูลโภชนาการของ {$ingredient->display_name} ยังไม่ครบ: "
                        .implode(', ', $missingPrimaryNutrients)
                        .' ระบบจะแสดงผลรวมจากข้อมูลที่มีอยู่'
                );
            }

            $source = strtolower(trim((string) $ingredient->nutrition_source));
            if ($source === 'manual') {
                $warnings[] = $this->warning('manual_nutrition_source', $ingredient, 'Nutrition data was entered manually.');
            } elseif (in_array($source, ['ai', 'ai estimate', 'ai-estimated'], true)) {
                $warnings[] = $this->warning('ai_nutrition_source', $ingredient, 'Nutrition data is AI-estimated.');
            }

            $legacyContribution = $this->legacyNutritionFromCodeTotals($nutritionByCode);
            $contributions[] = [
                'ingredient_id' => $ingredient->id,
                'name' => $ingredient->name,
                'name_th' => $ingredient->name_th,
                'display_name' => $ingredient->display_name,
                'input_quantity' => $quantity,
                'input_unit' => $unit,
                'converted_quantity_g' => round($convertedGrams, 4),
                'calculation_quantity_g' => round($calculationGrams, 4),
                'nutrition_source' => $ingredient->nutrition_source ?? 'Manual',
                'nutrient_values' => $this->formatNutrientValues(
                    $definitions,
                    $nutritionByCode,
                    $nutritionStatuses
                ),
                ...$this->roundContribution($legacyContribution),
            ];
        }

        $legacyBatchTotals = $this->legacyNutritionFromCodeTotals($totalsByCode);
        $normalizedTotals = collect($legacyBatchTotals)
            ->map(fn ($value) => $value / $servings)
            ->all();
        $nutrition = $this->roundTotals($normalizedTotals);
        $batchNutrition = $this->roundTotals($legacyBatchTotals);
        $servingWeightG = $cookedBatchWeightG !== null
            ? $cookedBatchWeightG / $servings
            : null;
        $nutritionPer100g = $cookedBatchWeightG !== null
            ? $this->roundTotals(
                collect($legacyBatchTotals)
                    ->map(fn ($value) => ($value / $cookedBatchWeightG) * 100)
                    ->all()
            )
            : null;
        $nutrientValues = $this->formatNutrientValues(
            $definitions,
            collect($totalsByCode)->map(fn ($value) => $value / $servings)->all(),
            $statusesByCode,
            $hasNumericValueByCode
        );
        $batchNutrientValues = $this->formatNutrientValues(
            $definitions,
            $totalsByCode,
            $statusesByCode,
            $hasNumericValueByCode
        );
        $nutrientValuesPer100g = $cookedBatchWeightG !== null
            ? $this->formatNutrientValues(
                $definitions,
                collect($totalsByCode)
                    ->map(fn ($value) => ($value / $cookedBatchWeightG) * 100)
                    ->all(),
                $statusesByCode,
                $hasNumericValueByCode
            )
            : null;

        // Flat keys remain during the client transition for backward compatibility.
        return [
            'nutrition' => $nutrition,
            // This is the same normalized result, not a second calculation path.
            'nutrition_per_serving' => $nutrition,
            // Flexible 26-value result used by current menu and ingredient UIs.
            'nutrient_values' => $nutrientValues,
            // Diagnostic/preview data only. Downstream snapshots use nutrition.
            'batch_nutrition' => $batchNutrition,
            'batch_nutrient_values' => $batchNutrientValues,
            'serving_weight_g' => $servingWeightG !== null
                ? round($servingWeightG, 2)
                : null,
            'nutrition_per_100g' => $nutritionPer100g,
            'nutrient_values_per_100g' => $nutrientValuesPer100g,
            'ingredient_contributions' => $contributions,
            'warnings' => array_values($warnings),
            ...$nutrition,
        ];
    }

    /**
     * Use the database catalogue so the calculator and ingredient master share
     * the same active nutrient definitions and display order.
     */
    private function nutrientDefinitions(): array
    {
        return NutrientDefinition::query()
            ->where('is_active', true)
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get(['code', 'name', 'name_th', 'unit'])
            ->map(fn (NutrientDefinition $definition) => [
                'code' => $definition->code,
                'name' => $definition->name,
                'name_th' => $definition->name_th,
                'unit' => $definition->unit,
            ])
            ->all();
    }

    private function mergeNutritionStatus(string $current, string $incoming): string
    {
        $rank = [
            'available' => 0,
            'trace' => 1,
            'not_analysed' => 2,
        ];
        $normalizedIncoming = array_key_exists($incoming, $rank)
            ? $incoming
            : 'not_analysed';

        return $rank[$normalizedIncoming] > $rank[$current]
            ? $normalizedIncoming
            : $current;
    }

    private function legacyNutritionFromCodeTotals(array $totalsByCode): array
    {
        $legacy = array_fill_keys(self::NUTRIENTS, 0.0);

        foreach (self::LEGACY_KEY_BY_CODE as $code => $legacyKey) {
            $legacy[$legacyKey] = (float) ($totalsByCode[$code] ?? 0);
        }

        return $legacy;
    }

    private function formatNutrientValues(
        array $definitions,
        array $valuesByCode,
        array $statusesByCode,
        ?array $hasNumericValueByCode = null
    ): array {
        return collect($definitions)
            ->map(function (array $definition) use ($valuesByCode, $statusesByCode, $hasNumericValueByCode) {
                $code = $definition['code'];
                $status = $statusesByCode[$code] ?? 'not_analysed';
                $value = $valuesByCode[$code] ?? null;
                $hasNumericValue = $hasNumericValueByCode === null
                    ? $value !== null
                    : ($hasNumericValueByCode[$code] ?? false);
                $outputStatus = $status === 'not_analysed' && $hasNumericValue
                    ? 'partial'
                    : $status;

                return [
                    ...$definition,
                    'value' => ! $hasNumericValue || $value === null
                        ? null
                        : round((float) $value, 4),
                    'status' => $outputStatus,
                ];
            })
            ->values()
            ->all();
    }

    public function supportedUnits(Ingredient $ingredient): array
    {
        $units = ['g', 'kg'];
        $baseUnit = $this->normalizeUnit($ingredient->base_unit);
        $displayUnit = trim((string) $ingredient->display_unit);

        if ($baseUnit === 'ml') {
            $units[] = 'ml';
            $units[] = 'L';
        }
        if ($displayUnit !== '' && ! in_array($this->normalizeUnit($displayUnit), ['g', 'kg', 'ml', 'l'], true)) {
            $units[] = $displayUnit;
        }

        return array_values(array_unique($units));
    }

    private function convertToGrams(Ingredient $ingredient, float $quantity, string $unit, int $index): float
    {
        $normalizedUnit = $this->normalizeUnit($unit);
        $baseUnit = $this->normalizeUnit($ingredient->base_unit);
        $displayUnit = $this->normalizeUnit($ingredient->display_unit);

        if ($normalizedUnit === 'g') {
            return $quantity;
        }
        if ($normalizedUnit === 'kg') {
            return $quantity * 1000;
        }

        if ($baseUnit === 'ml' && in_array($normalizedUnit, ['ml', 'l'], true)) {
            $millilitres = $normalizedUnit === 'l' ? $quantity * 1000 : $quantity;

            return $this->volumeToGrams($ingredient, $millilitres, $index);
        }

        if ($displayUnit !== '' && $normalizedUnit === $displayUnit) {
            $perUnit = (float) $ingredient->weight_per_unit;
            if ($perUnit <= 0) {
                throw ValidationException::withMessages([
                    "ingredients.$index.unit" => ["{$ingredient->name} is missing a valid display-unit conversion."],
                ]);
            }

            if ($baseUnit === 'g') {
                return $quantity * $perUnit;
            }
            if ($baseUnit === 'ml') {
                return $this->volumeToGrams($ingredient, $quantity * $perUnit, $index);
            }
        }

        throw ValidationException::withMessages([
            "ingredients.$index.unit" => [
                "Unit '{$unit}' is not supported for {$ingredient->name}. Supported units: ".implode(', ', $this->supportedUnits($ingredient)).'.',
            ],
        ]);
    }

    private function volumeToGrams(Ingredient $ingredient, float $millilitres, int $index): float
    {
        $density = (float) $ingredient->density_g_per_ml;

        // Graceful fallback: if no density is recorded, assume 1.0 g/ml (water).
        // This avoids a hard crash on the nutrition results screen and lets the
        // user still see a preview. A warning is recorded instead.
        if ($density <= 0) {
            $density = 1.0;
            // Append a warning to the calling context via a shared property.
            $this->pendingDensityWarnings[] = [
                'code' => 'missing_density',
                'ingredient_id' => $ingredient->id,
                'message' => "{$ingredient->name}: density_g_per_ml not set; defaulting to 1.0 g/ml (water). Set the density in the ingredient library for accurate results.",
            ];
        }

        return $millilitres * $density;
    }

    private function assertNoDuplicateIngredients(array $rows): void
    {
        $ids = collect($rows)->pluck('ingredient_id')->filter()->map(fn ($id) => (int) $id);
        $duplicates = $ids->duplicates()->unique()->values();

        if ($duplicates->isNotEmpty()) {
            throw ValidationException::withMessages([
                'ingredients' => ['The same ingredient cannot appear more than once in a recipe.'],
                'duplicate_ingredient_ids' => $duplicates->all(),
            ]);
        }
    }

    private function normalizeUnit(?string $unit): string
    {
        return match (strtolower(trim((string) $unit))) {
            'gram', 'grams', 'กรัม' => 'g',
            'kilogram', 'kilograms', 'กก.', 'กิโลกรัม' => 'kg',
            'milliliter', 'milliliters', 'millilitre', 'millilitres', 'มล.' => 'ml',
            'liter', 'liters', 'litre', 'litres', 'ลิตร' => 'l',
            'pcs' => 'piece',
            'tbsp' => 'tablespoon',
            'tsp' => 'teaspoon',
            default => strtolower(trim((string) $unit)),
        };
    }

    private function warning(string $code, Ingredient $ingredient, string $message): array
    {
        return [
            'code' => $code,
            'ingredient_id' => $ingredient->id,
            'message' => $message,
        ];
    }

    private function roundContribution(array $nutrition): array
    {
        return collect($nutrition)->map(fn ($value) => round($value, 2))->all();
    }

    private function roundTotals(array $totals): array
    {
        return [
            'calories' => (int) round($totals['calories']),
            'protein' => round($totals['protein'], 1),
            'carbs' => round($totals['carbs'], 1),
            'fat' => round($totals['fat'], 1),
            'sugar' => round($totals['sugar'], 1),
            'sodium' => (int) round($totals['sodium']),
        ];
    }
}
