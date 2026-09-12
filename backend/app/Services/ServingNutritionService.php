<?php

namespace App\Services;

use App\Models\VendorMenu;

/**
 * ServingNutritionService — Phase 12G.1
 *
 * Reads the existing authoritative Nutrition snapshot and the saved RecipeIngredient
 * rows to produce:
 *   - nutrition_per_serving  (from snapshot, never recalculated)
 *   - serving_weight_g       (legacy converted grams, or cooked batch weight / yield)
 *   - nutrition_per_100g     (computed from above two values using unrounded weight)
 *   - nutrition_data_warnings (metadata array in fixed priority order)
 *
 * Strict Guarantees:
 *   - Zero accidental lazy loading: relation guards verify relations before reading.
 *   - Strict missing-snapshot contract: if snapshot is missing, all 3 values return null.
 *   - Complete per-ingredient validation before summing.
 *   - Deterministic, duplicate-free warning ordering.
 */
class ServingNutritionService
{
    /** Priority order for public warnings (deterministic, duplicate-free output). */
    private const WARNING_PRIORITY = [
        'missing_nutrition_snapshot',
        'missing_recipe',
        'incomplete_conversion_data',
        'invalid_ingredient_data',
        'invalid_serving_weight',
    ];

    /**
     * Resolve all serving-nutrition fields for the given VendorMenu.
     *
     * Precondition: Relations must be eager-loaded by the caller.
     * Safe execution: Does NOT trigger lazy loading if relations are missing.
     *
     * @return array{
     *   serving_weight_g: float|null,
     *   nutrition_per_serving: array<string,int|float>|null,
     *   nutrition_per_100g: array<string,int|float>|null,
     *   nutrition_data_warnings: string[]
     * }
     */
    public function resolveServingNutrition(VendorMenu $menu): array
    {
        $warnings = [];

        // ── 1. Resolve Nutrition Snapshot using relation guards ─────────────
        $nutrition = null;

        if ($menu->relationLoaded('nutrition') && $menu->nutrition !== null) {
            $nutrition = $menu->nutrition;
        } elseif (
            $menu->relationLoaded('food') &&
            $menu->food !== null &&
            $menu->food->relationLoaded('nutrition')
        ) {
            $nutrition = $menu->food->nutrition;
        }

        if ($nutrition === null) {
            $warnings[] = 'missing_nutrition_snapshot';
        }

        // ── 2. Resolve Serving Weight using relation guards ──────────────────
        [$servingWeightRaw, $weightWarnings] = $this->computeServingWeightRaw($menu);

        foreach ($weightWarnings as $w) {
            $warnings[] = $w;
        }

        // ── 3. Enforce Missing Nutrition Snapshot contract & build outputs ───
        // Required contract: When active nutrition snapshot is missing,
        // serving_weight_g, nutrition_per_serving, and nutrition_per_100g MUST ALL BE NULL.
        if ($nutrition === null) {
            $nutritionPerServing = null;
            $servingWeightOutput = null;
            $nutritionPer100g = null;
        } else {
            $nutritionPerServing = $this->buildNutritionPerServing($nutrition);
            $servingWeightOutput = $servingWeightRaw !== null ? round($servingWeightRaw, 2) : null;
            $nutritionPer100g = ($servingWeightRaw !== null && $servingWeightRaw > 0)
                ? $this->computePer100g($nutritionPerServing, $servingWeightRaw)
                : null;
        }

        return [
            'serving_weight_g' => $servingWeightOutput,
            'nutrition_per_serving' => $nutritionPerServing,
            'nutrition_per_100g' => $nutritionPer100g,
            'nutrition_data_warnings' => $this->normalizeWarnings($warnings),
        ];
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Private helpers
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * Build the nutrition_per_serving array from the active Nutrition snapshot.
     * Maps internal 'carbs' model attribute to public 'carbohydrate' key.
     *
     * @return array<string, int|float>
     */
    private function buildNutritionPerServing(object $nutrition): array
    {
        return [
            'calories' => (int) round((float) $nutrition->calories),
            'protein' => round((float) $nutrition->protein, 1),
            'carbohydrate' => round((float) $nutrition->carbs, 1),
            'fat' => round((float) $nutrition->fat, 1),
            'sugar' => round((float) $nutrition->sugar, 1),
            'sodium' => (int) round((float) $nutrition->sodium),
        ];
    }

    /**
     * Compute the raw (unrounded) serving weight in grams.
     * Uses strict relation guards so lazy loading is never triggered.
     *
     * Rules:
     *   - Each RecipeIngredient is validated individually.
     *   - null loss_percent is treated as 0.0 (no loss), no warning.
     *   - All converted_quantity_g must be non-null and > 0.
     *   - loss_percent must be in [0, 100].
     *   - Any invalid ingredient aborts the entire weight calculation.
     *   - Empty ingredients collection returns missing_recipe.
     *
     * Returns [float|null $raw_weight, string[] $warnings].
     */
    private function computeServingWeightRaw(VendorMenu $menu): array
    {
        $warnings = [];

        // Relation guards — do NOT lazy load
        if (! $menu->relationLoaded('food') || $menu->food === null) {
            $warnings[] = 'missing_recipe';

            return [null, $warnings];
        }

        $food = $menu->food;

        if (! $food->relationLoaded('activeRecipe') || $food->activeRecipe === null) {
            $warnings[] = 'missing_recipe';

            return [null, $warnings];
        }

        $recipe = $food->activeRecipe;

        // Batch recipes use only the Vendor's explicit cooked weight. Estimated
        // ingredient weight remains the unchanged per-serving rule and must not
        // be treated as authoritative cooked batch weight.
        if ($recipe->recipe_type === 'batch') {
            $yield = (int) $recipe->yield_servings;
            $cookedWeight = $recipe->cooked_batch_weight_g !== null
                ? (float) $recipe->cooked_batch_weight_g
                : null;

            if ($cookedWeight === null) {
                return [null, $warnings];
            }
            if ($yield < 1 || $cookedWeight <= 0) {
                $warnings[] = 'invalid_serving_weight';

                return [null, $warnings];
            }

            return [$cookedWeight / $yield, $warnings];
        }

        if (! $recipe->relationLoaded('ingredients')) {
            $warnings[] = 'missing_recipe';

            return [null, $warnings];
        }

        $ingredients = $recipe->ingredients;

        if ($ingredients->isEmpty()) {
            $warnings[] = 'missing_recipe';

            return [null, $warnings];
        }

        $hasIncomplete = false;
        $hasInvalid = false;

        foreach ($ingredients as $ri) {
            $convertedG = $ri->converted_quantity_g;
            $lossPercent = $ri->loss_percent;

            if ($convertedG === null) {
                $hasIncomplete = true;

                continue;
            }

            $convertedGFloat = (float) $convertedG;
            if ($convertedGFloat <= 0) {
                $hasInvalid = true;
            }

            if ($lossPercent !== null) {
                $lossFloat = (float) $lossPercent;
                if ($lossFloat < 0 || $lossFloat > 100) {
                    $hasInvalid = true;
                }
            }
        }

        if ($hasIncomplete) {
            $warnings[] = 'incomplete_conversion_data';
        }
        if ($hasInvalid) {
            $warnings[] = 'invalid_ingredient_data';
        }

        if ($hasIncomplete || $hasInvalid) {
            return [null, $warnings];
        }

        // All ingredients valid — compute sum at full precision
        $total = 0.0;
        foreach ($ingredients as $ri) {
            $convertedG = (float) $ri->converted_quantity_g;
            $lossPercent = $ri->loss_percent !== null ? (float) $ri->loss_percent : 0.0;
            $total += $convertedG * (1.0 - ($lossPercent / 100.0));
        }

        if ($total <= 0) {
            $warnings[] = 'invalid_serving_weight';

            return [null, $warnings];
        }

        return [$total, $warnings];
    }

    /**
     * Compute nutrition per 100g from per-serving values and the raw (unrounded) weight.
     * Uses $servingWeightRaw at full precision; rounds only the final output values.
     *
     * @param  array<string, int|float>  $perServing
     * @return array<string, int|float>
     */
    private function computePer100g(array $perServing, float $servingWeightRaw): array
    {
        $factor = 100.0 / $servingWeightRaw;

        return [
            'calories' => (int) round($perServing['calories'] * $factor),
            'protein' => round($perServing['protein'] * $factor, 1),
            'carbohydrate' => round($perServing['carbohydrate'] * $factor, 1),
            'fat' => round($perServing['fat'] * $factor, 1),
            'sugar' => round($perServing['sugar'] * $factor, 1),
            'sodium' => (int) round($perServing['sodium'] * $factor),
        ];
    }

    /**
     * Deduplicate and sort warnings strictly according to public priority order.
     *
     * @param  string[]  $warnings
     * @return string[]
     */
    private function normalizeWarnings(array $warnings): array
    {
        $unique = array_unique($warnings);
        $ordered = [];

        foreach (self::WARNING_PRIORITY as $w) {
            if (in_array($w, $unique, true)) {
                $ordered[] = $w;
            }
        }

        return $ordered;
    }
}
