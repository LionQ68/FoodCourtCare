<?php

namespace App\Services;

use App\Models\Ingredient;
use Illuminate\Validation\ValidationException;

class NutritionCalculator
{
    private const NUTRIENTS = ['calories', 'protein', 'carbs', 'fat', 'sugar', 'sodium'];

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
            ->with('category')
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

        $totals = array_fill_keys(self::NUTRIENTS, 0.0);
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
            $nutrition = [];
            $incomplete = false;

            foreach (self::NUTRIENTS as $nutrient) {
                $value = $ingredient->{$nutrient.'_100g'};
                if ($value === null) {
                    $incomplete = true;
                    $value = 0;
                }
                if ((float) $value < 0) {
                    throw ValidationException::withMessages([
                        "ingredients.$index.ingredient_id" => ["{$ingredient->name} has invalid negative nutrition data."],
                    ]);
                }

                $nutrition[$nutrient] = (float) $value * $multiplier;
                $totals[$nutrient] += $nutrition[$nutrient];
            }

            // Flush any density fallback warnings produced by volumeToGrams()
            foreach ($this->pendingDensityWarnings as $dw) {
                $warnings[] = $dw;
            }
            $this->pendingDensityWarnings = [];

            if ($convertedGrams > 5000) {
                $warnings[] = $this->warning('unusually_large_quantity', $ingredient, 'Converted quantity is unusually large.');
            }
            if ($incomplete) {
                $warnings[] = $this->warning('incomplete_nutrition', $ingredient, 'Ingredient nutrition data is incomplete.');
            }

            $source = strtolower(trim((string) $ingredient->nutrition_source));
            if ($source === 'manual') {
                $warnings[] = $this->warning('manual_nutrition_source', $ingredient, 'Nutrition data was entered manually.');
            } elseif (in_array($source, ['ai', 'ai estimate', 'ai-estimated'], true)) {
                $warnings[] = $this->warning('ai_nutrition_source', $ingredient, 'Nutrition data is AI-estimated.');
            }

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
                ...$this->roundContribution($nutrition),
            ];
        }

        $normalizedTotals = collect($totals)
            ->map(fn ($value) => $value / $servings)
            ->all();
        $nutrition = $this->roundTotals($normalizedTotals);
        $batchNutrition = $this->roundTotals($totals);
        $servingWeightG = $cookedBatchWeightG !== null
            ? $cookedBatchWeightG / $servings
            : null;
        $nutritionPer100g = $cookedBatchWeightG !== null
            ? $this->roundTotals(
                collect($totals)
                    ->map(fn ($value) => ($value / $cookedBatchWeightG) * 100)
                    ->all()
            )
            : null;

        // Flat keys remain during the client transition for backward compatibility.
        return [
            'nutrition' => $nutrition,
            // This is the same normalized result, not a second calculation path.
            'nutrition_per_serving' => $nutrition,
            // Diagnostic/preview data only. Downstream snapshots use nutrition.
            'batch_nutrition' => $batchNutrition,
            'serving_weight_g' => $servingWeightG !== null
                ? round($servingWeightG, 2)
                : null,
            'nutrition_per_100g' => $nutritionPer100g,
            'ingredient_contributions' => $contributions,
            'warnings' => array_values($warnings),
            ...$nutrition,
        ];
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
