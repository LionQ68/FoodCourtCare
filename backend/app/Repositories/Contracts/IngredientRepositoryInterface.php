<?php

namespace App\Repositories\Contracts;

use App\Models\Ingredient;

interface IngredientRepositoryInterface extends BaseRepositoryInterface
{
    public function getActive();

    public function findBySlug(string $slug);

    public function getPaginatedForVendor(int $vendorId, array $filters);

    public function getPaginatedGlobal(array $filters);

    public function findVisibleToVendor(int $id, int $vendorId): ?Ingredient;

    public function findGlobal(int $id): ?Ingredient;

    public function lookupGlobalByNameOrAlias(string $name): ?Ingredient;
}
