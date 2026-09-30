<?php

namespace App\Repositories\Eloquent;

use App\Models\Ingredient;
use App\Repositories\Contracts\IngredientRepositoryInterface;

class IngredientRepository extends BaseRepository implements IngredientRepositoryInterface
{
    public function __construct(Ingredient $model)
    {
        parent::__construct($model);
    }

    public function getActive()
    {
        return $this->model->newQuery()->where('is_active', true)->get();
    }

    public function findBySlug(string $slug)
    {
        return $this->model->newQuery()->where('name', $slug)->firstOrFail();
    }

    public function getPaginatedForVendor(int $vendorId, array $filters)
    {
        $query = $this->model->newQuery()
            ->with($this->relations());

        // Filter: see both global (vendor_id = null) and their own (vendor_id = vendorId)
        $query->where(function ($q) use ($vendorId) {
            $q->whereNull('vendor_id')
                ->orWhere('vendor_id', $vendorId);
        });

        return $this->applyFilters($query, $filters)->paginate($this->perPage($filters));
    }

    public function getPaginatedGlobal(array $filters)
    {
        $query = $this->model->newQuery()
            ->with($this->relations())
            ->whereNull('vendor_id');

        return $this->applyFilters($query, $filters)->paginate($this->perPage($filters));
    }

    public function findVisibleToVendor(int $id, int $vendorId): ?Ingredient
    {
        return $this->model->newQuery()
            ->with($this->relations())
            ->whereKey($id)
            ->where(function ($query) use ($vendorId) {
                $query->whereNull('vendor_id')->orWhere('vendor_id', $vendorId);
            })
            ->first();
    }

    public function findGlobal(int $id): ?Ingredient
    {
        return $this->model->newQuery()
            ->with($this->relations())
            ->whereKey($id)
            ->whereNull('vendor_id')
            ->first();
    }

    public function lookupGlobalByNameOrAlias(string $name): ?Ingredient
    {
        $normalizedName = mb_strtolower(trim($name), 'UTF-8');
        $baseQuery = fn () => $this->model->newQuery()
            ->with($this->relations())
            ->whereNull('vendor_id')
            ->where('is_active', true);

        $nameMatch = $baseQuery()
            ->where(function ($query) use ($normalizedName) {
                $query->whereRaw('LOWER(name) = ?', [$normalizedName])
                    ->orWhereRaw('LOWER(name_th) = ?', [$normalizedName]);
            })
            ->orderBy('id')
            ->first();
        if ($nameMatch) {
            return $nameMatch;
        }

        return $baseQuery()
            ->whereHas('aliases', fn ($query) => $query->whereRaw('LOWER(alias) = ?', [$normalizedName]))
            ->orderBy('id')
            ->first();
    }

    private function applyFilters($query, array $filters)
    {
        // Search name, supplier, barcode, or alias
        if (! empty($filters['search'])) {
            $search = trim($filters['search']);
            $query->where(function ($q) use ($search) {
                $q->where('name', 'like', "%{$search}%")
                    ->orWhere('name_th', 'like', "%{$search}%")
                    ->orWhere('supplier', 'like', "%{$search}%")
                    ->orWhere('barcode', 'like', "%{$search}%")
                    ->orWhereHas('aliases', function ($aq) use ($search) {
                        $aq->where('alias', 'like', "%{$search}%");
                    });
            });
        }

        // Category filter
        if (! empty($filters['category_id'])) {
            $query->where('category_id', $filters['category_id']);
        }

        // Sorting
        $allowedSorts = ['name', 'category', 'is_active'];
        $sortBy = in_array($filters['sort_by'] ?? 'name', $allowedSorts, true)
            ? ($filters['sort_by'] ?? 'name')
            : 'name';
        $sortDir = ($filters['sort_dir'] ?? 'asc') === 'desc' ? 'desc' : 'asc';

        if ($sortBy === 'category') {
            $query->select('ingredients.*')
                ->join('ingredient_categories', 'ingredients.category_id', '=', 'ingredient_categories.id')
                ->orderBy('ingredient_categories.name', $sortDir);
        } else {
            $query->orderBy($sortBy, $sortDir);
        }

        return $query;
    }

    private function perPage(array $filters): int
    {
        return min(max((int) ($filters['per_page'] ?? 10), 1), 100);
    }

    private function relations(): array
    {
        return ['category', 'aliases', 'primarySourceReference.source', 'nutrientValues.definition'];
    }
}
