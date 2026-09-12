<?php

namespace App\Repositories\Contracts;

use App\Models\User;

interface CartRepositoryInterface extends BaseRepositoryInterface
{
    public function getCart(User $user);

    public function add(User $user, int $vendorMenuId, int $quantity, ?string $note, array $selectedOptions);

    public function updateCartItem(int $cartItemId, int $quantity, ?string $note, array $selectedOptions);

    public function remove(int $cartItemId);

    public function clear(User $user);

    public function calculateTotal(User $user);

    public function groupByVendor(User $user);
}
