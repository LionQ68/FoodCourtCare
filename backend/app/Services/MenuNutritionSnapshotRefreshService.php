<?php

namespace App\Services;

use App\Models\VendorMenu;

class MenuNutritionSnapshotRefreshService
{
    public function __construct(private NutritionService $nutritionService) {}

    /**
     * Refresh each active menu recipe that uses the given ingredient.
     *
     * A food can technically be exposed by more than one VendorMenu. The
     * recipe snapshot belongs to the food, so it must only be recalculated
     * once. The vendor id is retained for ingredient visibility validation.
     *
     * @return array<int, array{food_id:int,vendor_id:int|null,calculation:array}>
     */
    public function refreshForIngredient(int $ingredientId): array
    {
        $targets = VendorMenu::query()
            ->select(['food_id', 'vendor_id'])
            ->whereHas('food.activeRecipe.ingredients', function ($query) use ($ingredientId) {
                $query->where('ingredient_id', $ingredientId);
            })
            ->orderBy('food_id')
            ->get()
            ->unique('food_id')
            ->values();

        return $this->refreshTargets($targets->all());
    }

    /**
     * Refresh every food that currently has an active recipe and a menu.
     *
     * @return array<int, array{food_id:int,vendor_id:int|null,calculation:array}>
     */
    public function refreshAll(): array
    {
        $targets = VendorMenu::query()
            ->select(['food_id', 'vendor_id'])
            ->whereHas('food.activeRecipe')
            ->orderBy('food_id')
            ->get()
            ->unique('food_id')
            ->values();

        return $this->refreshTargets($targets->all());
    }

    /**
     * @param  array<int, VendorMenu>  $targets
     * @return array<int, array{food_id:int,vendor_id:int|null,calculation:array}>
     */
    private function refreshTargets(array $targets): array
    {
        $refreshed = [];

        foreach ($targets as $target) {
            $calculation = $this->nutritionService->recalculateMenuNutrition(
                (int) $target->food_id,
                $target->vendor_id !== null ? (int) $target->vendor_id : null,
            );

            if ($calculation === null) {
                continue;
            }

            $refreshed[] = [
                'food_id' => (int) $target->food_id,
                'vendor_id' => $target->vendor_id !== null ? (int) $target->vendor_id : null,
                'calculation' => $calculation,
            ];
        }

        return $refreshed;
    }
}
