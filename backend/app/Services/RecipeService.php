<?php

namespace App\Services;

use App\Models\Recipe;
use App\Models\VendorMenu;
use App\Repositories\Contracts\RecipeRepositoryInterface;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class RecipeService extends BaseService
{
    public function __construct(
        private RecipeRepositoryInterface $recipeRepository,
        private NutritionCalculator $nutritionCalculator,
        private NutritionService $nutritionService,
    ) {}

    public function getRecipesForFood(int $foodId, ?int $vendorId = null)
    {
        $this->assertFoodOwnership($foodId, $vendorId);

        return $this->recipeRepository->getRecipesForFood($foodId);
    }

    public function getActiveRecipeForFood(int $foodId, ?int $vendorId = null)
    {
        $this->assertFoodOwnership($foodId, $vendorId);

        return $this->recipeRepository->getActiveRecipeForFood($foodId);
    }

    public function find(int $id, ?int $vendorId = null)
    {
        $recipe = $this->recipeRepository->getRecipeWithIngredients($id);
        $this->assertFoodOwnership($recipe->food_id, $vendorId);

        return $recipe;
    }

    public function preview(
        array $ingredients,
        int $servings = 1,
        ?int $vendorId = null,
        ?float $cookedBatchWeightG = null,
        ?string $recipeType = null
    ): array {
        // A null type is the legacy preview contract where `servings` was the
        // divisor. New callers always provide recipe_type and yield_servings.
        $resolvedType = $recipeType ?? ($servings === 1 ? 'per_serving' : 'batch');
        $context = $this->resolveRecipeContext([
            'recipe_type' => $resolvedType,
            'yield_servings' => $servings,
            'cooked_batch_weight_g' => $cookedBatchWeightG,
        ]);

        return [
            ...$context,
            ...$this->nutritionCalculator->calculate(
                $ingredients,
                $context['yield_servings'],
                $vendorId,
                $context['cooked_batch_weight_g']
            ),
        ];
    }

    public function create(array $data, ?int $vendorId = null)
    {
        $this->assertFoodOwnership((int) $data['food_id'], $vendorId);
        $ingredients = $data['ingredients'] ?? [];
        $context = $this->resolveRecipeContext($data);
        $data = [...$data, ...$context];
        $calculation = $this->preview(
            $ingredients,
            $context['yield_servings'],
            $vendorId,
            $context['cooked_batch_weight_g'],
            $context['recipe_type']
        );

        return DB::transaction(function () use ($data, $ingredients, $calculation) {
            unset($data['ingredients']);

            if (! empty($data['is_active'])) {
                Recipe::query()->where('food_id', $data['food_id'])->update(['is_active' => false]);
            }

            $recipe = $this->recipeRepository->create($data);
            $this->replaceIngredients($recipe, $ingredients, $calculation);
            $this->nutritionService->writeRecipeSnapshot($recipe->food_id, $calculation);

            return $this->recipeRepository->getRecipeWithIngredients($recipe->id);
        });
    }

    public function update(int $id, array $data, ?int $vendorId = null)
    {
        $recipe = $this->find($id, $vendorId);
        $ingredients = $data['ingredients'] ?? null;
        $context = $this->resolveRecipeContext($data, $recipe);
        $representationChanged = $this->nutritionRepresentationChanged($recipe, $context);
        $data = [...$data, ...$context];
        $calculationRows = $ingredients;
        if ($calculationRows === null && $representationChanged) {
            $calculationRows = $this->storedIngredientRows($recipe);
        }
        $calculation = $calculationRows !== null
            ? $this->preview(
                $calculationRows,
                $context['yield_servings'],
                $vendorId,
                $context['cooked_batch_weight_g'],
                $context['recipe_type']
            )
            : null;

        return DB::transaction(function () use ($recipe, $data, $ingredients, $calculation) {
            unset($data['ingredients']);

            if (($data['is_active'] ?? false) === true) {
                Recipe::query()
                    ->where('food_id', $recipe->food_id)
                    ->where('id', '!=', $recipe->id)
                    ->update(['is_active' => false]);
            }

            $recipe->update($data);

            if ($ingredients !== null && $calculation !== null) {
                $this->replaceIngredients($recipe, $ingredients, $calculation);
            }
            if ($calculation !== null) {
                $this->nutritionService->writeRecipeSnapshot($recipe->food_id, $calculation);
            }

            return $this->recipeRepository->getRecipeWithIngredients($recipe->id);
        });
    }

    public function delete(int $id, ?int $vendorId = null)
    {
        $recipe = $this->find($id, $vendorId);

        return DB::transaction(fn () => $recipe->delete());
    }

    public function cloneRecipe(int $recipeId, ?string $description = null, ?int $vendorId = null): Recipe
    {
        $sourceRecipe = $this->find($recipeId, $vendorId);
        $ingredients = $sourceRecipe->ingredients->map(fn ($item) => [
            'ingredient_id' => $item->ingredient_id,
            'quantity' => (float) $item->quantity,
            'unit' => $item->unit,
            'loss_percent' => (float) $item->loss_percent,
            'optional' => (bool) $item->optional,
            'sort_order' => $item->sort_order,
        ])->all();

        $maxVersion = Recipe::query()->where('food_id', $sourceRecipe->food_id)->max('version') ?? 1;

        return $this->create([
            'food_id' => $sourceRecipe->food_id,
            'name' => $sourceRecipe->name,
            'description' => $description ?? "Copied from version {$sourceRecipe->version}",
            'recipe_type' => $sourceRecipe->recipe_type,
            'yield_servings' => $sourceRecipe->yield_servings,
            'cooked_batch_weight_g' => $sourceRecipe->cooked_batch_weight_g,
            'version' => $maxVersion + 1,
            'is_active' => true,
            'ingredients' => $ingredients,
        ], $vendorId);
    }

    private function replaceIngredients(Recipe $recipe, array $ingredients, array $calculation): void
    {
        $convertedByIngredient = collect($calculation['ingredient_contributions'])
            ->keyBy('ingredient_id');

        $recipe->ingredients()->delete();

        foreach (array_values($ingredients) as $index => $item) {
            $contribution = $convertedByIngredient->get((int) $item['ingredient_id']);
            $recipe->ingredients()->create([
                'ingredient_id' => $item['ingredient_id'],
                'quantity' => $item['quantity'],
                'unit' => $item['unit'],
                'converted_quantity_g' => $contribution['converted_quantity_g'],
                'loss_percent' => $item['loss_percent'] ?? 0,
                'optional' => $item['optional'] ?? false,
                'sort_order' => $item['sort_order'] ?? $index,
            ]);
        }
    }

    private function assertFoodOwnership(int $foodId, ?int $vendorId): void
    {
        if ($vendorId === null) {
            return;
        }

        $owned = VendorMenu::query()
            ->where('food_id', $foodId)
            ->where('vendor_id', $vendorId)
            ->exists();

        if (! $owned) {
            throw ValidationException::withMessages([
                'food_id' => ['The selected food does not belong to this vendor.'],
            ]);
        }
    }

    private function storedIngredientRows(Recipe $recipe): array
    {
        $recipe->loadMissing('ingredients');

        return $recipe->ingredients->map(fn ($item) => [
            'ingredient_id' => $item->ingredient_id,
            'quantity' => (float) $item->quantity,
            'unit' => $item->unit,
            'loss_percent' => (float) $item->loss_percent,
            'optional' => (bool) $item->optional,
            'sort_order' => $item->sort_order,
        ])->all();
    }

    private function nutritionRepresentationChanged(Recipe $recipe, array $context): bool
    {
        $existingWeight = $recipe->cooked_batch_weight_g !== null
            ? (float) $recipe->cooked_batch_weight_g
            : null;
        $newWeight = $context['cooked_batch_weight_g'];

        return $recipe->recipe_type !== $context['recipe_type']
            || (int) $recipe->yield_servings !== $context['yield_servings']
            || ($existingWeight === null) !== ($newWeight === null)
            || ($existingWeight !== null
                && $newWeight !== null
                && abs($existingWeight - $newWeight) > 0.00005);
    }

    /**
     * Resolve the authoritative recipe context. Yield is a whole nutritional
     * serving count in Phase 12B.2; cooked weight belongs to batch recipes only.
     */
    private function resolveRecipeContext(array $data, ?Recipe $existing = null): array
    {
        $type = (string) ($data['recipe_type'] ?? $existing?->recipe_type ?? 'per_serving');
        if (! in_array($type, ['per_serving', 'batch'], true)) {
            throw ValidationException::withMessages([
                'recipe_type' => ['Recipe type must be per_serving or batch.'],
            ]);
        }

        if ($type === 'per_serving') {
            if (array_key_exists('yield_servings', $data)
                && (string) $data['yield_servings'] !== '1') {
                throw ValidationException::withMessages([
                    'yield_servings' => ['Per-serving recipes must have a yield of exactly 1.'],
                ]);
            }
            if (array_key_exists('cooked_batch_weight_g', $data)
                && $data['cooked_batch_weight_g'] !== null
                && $data['cooked_batch_weight_g'] !== '') {
                throw ValidationException::withMessages([
                    'cooked_batch_weight_g' => ['Cooked batch weight is available only for batch recipes.'],
                ]);
            }

            return [
                'recipe_type' => 'per_serving',
                'yield_servings' => 1,
                'cooked_batch_weight_g' => null,
            ];
        }

        $rawYield = $data['yield_servings']
            ?? ($existing?->recipe_type === 'batch' ? $existing->yield_servings : null);
        if (! is_int($rawYield)
            && ! (is_string($rawYield) && preg_match('/^[1-9][0-9]*$/', $rawYield) === 1)) {
            throw ValidationException::withMessages([
                'yield_servings' => ['Batch yield must be a positive whole number.'],
            ]);
        }
        $yield = (int) $rawYield;
        if ($yield < 1) {
            throw ValidationException::withMessages([
                'yield_servings' => ['Batch yield must be at least 1.'],
            ]);
        }

        $rawWeight = array_key_exists('cooked_batch_weight_g', $data)
            ? $data['cooked_batch_weight_g']
            : ($existing?->recipe_type === 'batch' ? $existing->cooked_batch_weight_g : null);
        $weight = ($rawWeight === null || $rawWeight === '') ? null : (float) $rawWeight;
        if ($weight !== null && (! is_finite($weight) || $weight <= 0)) {
            throw ValidationException::withMessages([
                'cooked_batch_weight_g' => ['Cooked batch weight must be greater than zero.'],
            ]);
        }

        return [
            'recipe_type' => 'batch',
            'yield_servings' => $yield,
            'cooked_batch_weight_g' => $weight,
        ];
    }
}
