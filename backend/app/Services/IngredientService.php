<?php

namespace App\Services;

use App\Models\Ingredient;
use App\Models\NutrientDefinition;
use App\Repositories\Contracts\IngredientRepositoryInterface;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Throwable;

class IngredientService
{
    public function __construct(
        private IngredientRepositoryInterface $ingredientRepository,
        private MenuNutritionSnapshotRefreshService $menuNutritionSnapshotRefresh,
    ) {}

    public function getPaginatedForVendor(int $vendorId, array $filters)
    {
        return $this->ingredientRepository->getPaginatedForVendor($vendorId, $filters);
    }

    public function getPaginatedGlobal(array $filters)
    {
        return $this->ingredientRepository->getPaginatedGlobal($filters);
    }

    public function getAll()
    {
        return Ingredient::with($this->relations())->get();
    }

    public function getActive()
    {
        return Ingredient::with($this->relations())
            ->where('is_active', true)
            ->get();
    }

    public function find(int $id)
    {
        return Ingredient::with($this->relations())->findOrFail($id);
    }

    public function findVisibleToVendor(int $vendorId, int $id): Ingredient
    {
        $ingredient = $this->ingredientRepository->findVisibleToVendor($id, $vendorId);

        if (! $ingredient) {
            throw (new ModelNotFoundException)->setModel(Ingredient::class, [$id]);
        }

        return $ingredient;
    }

    public function findGlobal(int $id): Ingredient
    {
        $ingredient = $this->ingredientRepository->findGlobal($id);

        if (! $ingredient) {
            throw (new ModelNotFoundException)->setModel(Ingredient::class, [$id]);
        }

        return $ingredient;
    }

    public function lookupGlobal(string $name): ?Ingredient
    {
        $name = trim($name);

        return $name === '' ? null : $this->ingredientRepository->lookupGlobalByNameOrAlias($name);
    }

    public function search(string $query, ?int $vendorId = null)
    {
        $query = trim($query);
        $q = Ingredient::query()
            ->with($this->relations())
            ->where('is_active', true)
            ->where(function ($sub) use ($vendorId) {
                $sub->whereNull('vendor_id');
                if ($vendorId) {
                    $sub->orWhere('vendor_id', $vendorId);
                }
            });

        if (! empty($query)) {
            $q->where(function ($sub) use ($query) {
                $sub->where('name', 'like', '%'.$query.'%')
                    ->orWhere('name_th', 'like', '%'.$query.'%')
                    ->orWhere('barcode', 'like', '%'.$query.'%')
                    ->orWhereHas('aliases', function ($aq) use ($query) {
                        $aq->where('alias', 'like', '%'.$query.'%');
                    });
            });
        }

        return $q->limit(20)->get();
    }

    public function createForVendor(int $vendorId, array $data)
    {
        return $this->createWithOwner($vendorId, $data);
    }

    public function createGlobal(array $data)
    {
        return $this->createWithOwner(null, $data);
    }

    private function createWithOwner(?int $vendorId, array $data)
    {
        $data['vendor_id'] = $vendorId;
        $storedImage = null;

        if (isset($data['image_file']) && $data['image_file']->isValid()) {
            $storedImage = $data['image_file']->store('ingredients', 'public');
            $data['image'] = $storedImage;
        }
        unset($data['image_file']);

        $aliases = $data['aliases'] ?? [];
        unset($data['aliases']);
        $nutrientValues = $data['nutrient_values'] ?? null;
        unset($data['nutrient_values']);

        try {
            return DB::transaction(function () use ($data, $aliases, $nutrientValues) {
                $ingredient = $this->ingredientRepository->create($data);

                foreach ($aliases as $alias) {
                    $ingredient->aliases()->create(['alias' => trim($alias)]);
                }

                $this->syncNutrientValues($ingredient, $nutrientValues, $data, true);

                return $ingredient->load($this->relations());
            });
        } catch (Throwable $error) {
            if ($storedImage) {
                Storage::disk('public')->delete($storedImage);
            }
            throw $error;
        }
    }

    public function updateForVendor(int $vendorId, int $id, array $data)
    {
        $ingredient = $this->ingredientRepository->find($id);

        // Security check: Only editable if owned by this vendor
        if (! $ingredient || $ingredient->vendor_id !== $vendorId) {
            throw new \RuntimeException('Ingredient not found or is not editable by this vendor.');
        }

        return $this->updateIngredient($ingredient, $data);
    }

    public function updateGlobal(int $id, array $data)
    {
        $ingredient = $this->ingredientRepository->findGlobal($id);

        if (! $ingredient) {
            throw new \RuntimeException('Global ingredient not found.');
        }

        return $this->updateIngredient($ingredient, $data);
    }

    private function updateIngredient(Ingredient $ingredient, array $data)
    {
        $newImage = null;
        $oldImage = $ingredient->image;

        if (isset($data['image_file']) && $data['image_file']->isValid()) {
            $newImage = $data['image_file']->store('ingredients', 'public');
            $data['image'] = $newImage;
        }
        unset($data['image_file']);

        $aliases = $data['aliases'] ?? null;
        unset($data['aliases']);
        $nutrientValues = $data['nutrient_values'] ?? null;
        $hasNutrientPayload = array_key_exists('nutrient_values', $data);
        $hasLegacyNutrientPayload = collect([
            'calories_100g',
            'protein_100g',
            'carbs_100g',
            'fat_100g',
            'sugar_100g',
            'sodium_100g',
        ])->contains(fn (string $column) => array_key_exists($column, $data));
        unset($data['nutrient_values']);

        try {
            $updated = DB::transaction(function () use ($ingredient, $data, $aliases, $nutrientValues, $hasNutrientPayload, $hasLegacyNutrientPayload) {
                $ingredient->update($data);

                if (is_array($aliases)) {
                    $ingredient->aliases()->delete();
                    foreach ($aliases as $alias) {
                        $ingredient->aliases()->create(['alias' => trim($alias)]);
                    }
                }

                if ($hasNutrientPayload || $hasLegacyNutrientPayload) {
                    $this->syncNutrientValues($ingredient, $nutrientValues, $data, false);
                    $this->menuNutritionSnapshotRefresh->refreshForIngredient($ingredient->id);
                }

                return $ingredient->load($this->relations());
            });
        } catch (Throwable $error) {
            if ($newImage) {
                Storage::disk('public')->delete($newImage);
            }
            throw $error;
        }

        if ($newImage && $oldImage) {
            Storage::disk('public')->delete($oldImage);
        }

        return $updated;
    }

    public function deleteForVendor(int $vendorId, int $id)
    {
        $ingredient = $this->ingredientRepository->find($id);

        // Security check: Only deletable if owned by this vendor
        if (! $ingredient || $ingredient->vendor_id !== $vendorId) {
            throw new \RuntimeException('Ingredient not found or is not deletable by this vendor.');
        }

        return $this->deleteIngredient($ingredient);
    }

    public function deleteGlobal(int $id)
    {
        $ingredient = $this->ingredientRepository->findGlobal($id);

        if (! $ingredient) {
            throw new \RuntimeException('Global ingredient not found.');
        }

        return $this->deleteIngredient($ingredient);
    }

    private function deleteIngredient(Ingredient $ingredient)
    {

        if ($ingredient->recipeItems()->exists()) {
            throw new \RuntimeException('Ingredient cannot be deleted while it is used in a recipe.');
        }

        // Delete image if exists
        if ($ingredient->image) {
            Storage::disk('public')->delete($ingredient->image);
        }

        return $this->ingredientRepository->delete($ingredient->id);
    }

    private function relations(): array
    {
        return ['category', 'aliases', 'primarySourceReference.source', 'nutrientValues.definition'];
    }

    private function syncNutrientValues(
        Ingredient $ingredient,
        ?array $payload,
        array $legacyData,
        bool $fillAllDefinitions,
    ): void {
        $legacyColumns = [
            'energy' => 'calories_100g',
            'protein' => 'protein_100g',
            'carbohydrate' => 'carbs_100g',
            'fat' => 'fat_100g',
            'sugar' => 'sugar_100g',
            'sodium' => 'sodium_100g',
        ];
        $valuesByCode = collect($payload ?? [])->keyBy('code');
        $definitions = NutrientDefinition::query()->where('is_active', true)->get();

        foreach ($definitions as $definition) {
            $submitted = $valuesByCode->get($definition->code);
            $legacyColumn = $legacyColumns[$definition->code] ?? null;
            $hasLegacyValue = $legacyColumn !== null && array_key_exists($legacyColumn, $legacyData);
            if ($submitted === null && ! $fillAllDefinitions && ! $hasLegacyValue) {
                continue;
            }

            $fallbackValue = $legacyColumn !== null && array_key_exists($legacyColumn, $legacyData)
                ? $legacyData[$legacyColumn]
                : null;
            $value = $submitted['value'] ?? $fallbackValue;
            $status = $submitted['status'] ?? (is_numeric($value) ? 'available' : 'not_analysed');
            if (in_array($status, ['not_analysed', 'trace'], true)
                && ! is_numeric($submitted['value'] ?? null)) {
                $value = null;
            }

            $ingredient->nutrientValues()->updateOrCreate(
                ['nutrient_definition_id' => $definition->id],
                [
                    'source_reference_id' => null,
                    'value' => is_numeric($value) ? $value : null,
                    'status' => $status,
                    'source_nutrient_code' => null,
                ]
            );
        }
    }
}
