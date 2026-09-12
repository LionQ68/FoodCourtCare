<?php

namespace App\Repositories\Eloquent;

use App\Models\CartItem;
use App\Models\User;
use App\Models\VendorMenu;
use App\Models\VendorMenuOption;
use App\Repositories\Contracts\CartRepositoryInterface;

class CartRepository extends BaseRepository implements CartRepositoryInterface
{
    public function __construct(CartItem $model)
    {
        parent::__construct($model);
    }

    public function getCart(User $user)
    {
        return $this->model->newQuery()
            ->where('user_id', $user->id)
            ->with(['vendorMenu.vendor', 'vendorMenu.food'])
            ->get();
    }

    public function add(User $user, int $vendorMenuId, int $quantity, ?string $note, array $selectedOptions)
    {
        $menu = VendorMenu::with('food')->findOrFail($vendorMenuId);

        // Convert simple option IDs list to rich snapshots if needed
        $richOptions = [];
        $optionIds = [];

        if (empty($selectedOptions)) {
            $richOptions = [];
        } elseif (isset($selectedOptions[0]['id'])) {
            // Already rich options snapshots
            $richOptions = $selectedOptions;
            $optionIds = collect($selectedOptions)->pluck('id')->toArray();
        } else {
            // List of option IDs
            $optionIds = $selectedOptions;
            $options = VendorMenuOption::whereIn('id', $selectedOptions)->get();
            $richOptions = $options->map(function ($opt) {
                return [
                    'id' => $opt->id,
                    'name' => $opt->name,
                    'price' => (float) $opt->price_adjustment,
                    'price_adjustment' => (float) $opt->price_adjustment,
                ];
            })->toArray();
        }

        // Calculate unit price: base price + option adjustments
        $basePrice = (float) $menu->price;
        $adjustments = 0.0;
        foreach ($richOptions as $opt) {
            $adjustments += (float) ($opt['price'] ?? $opt['price_adjustment'] ?? 0.0);
        }
        $unitPrice = $basePrice + $adjustments;

        // Build menu snapshot
        $menuSnapshot = [
            'id' => $menu->id,
            'name' => $menu->food->name ?? $menu->name,
            'description' => $menu->description ?? $menu->food->description ?? '',
            'image' => $menu->image ?? $menu->food->default_image ?? '',
            'base_price' => $basePrice,
        ];

        // Check if matching item exists in cart
        sort($optionIds);
        $existing = $this->model->newQuery()
            ->where('user_id', $user->id)
            ->where('vendor_menu_id', $vendorMenuId)
            ->where('note', $note)
            ->get()
            ->first(function ($item) use ($optionIds) {
                // Parse existing item options
                $itemOptionIds = [];
                if (is_array($item->selected_options) && isset($item->selected_options[0]['id'])) {
                    $itemOptionIds = collect($item->selected_options)->pluck('id')->toArray();
                } else {
                    $itemOptionIds = (array) $item->selected_options;
                }
                sort($itemOptionIds);

                return $itemOptionIds === $optionIds;
            });

        if ($existing) {
            $newQty = $existing->quantity + $quantity;
            $existing->update([
                'quantity' => $newQty,
                'unit_price' => $unitPrice,
                'subtotal' => $unitPrice * $newQty,
                'menu_snapshot' => $menuSnapshot,
            ]);

            return $existing;
        }

        return $this->create([
            'user_id' => $user->id,
            'vendor_menu_id' => $vendorMenuId,
            'quantity' => $quantity,
            'unit_price' => $unitPrice,
            'subtotal' => $unitPrice * $quantity,
            'note' => $note,
            'selected_options' => $richOptions,
            'menu_snapshot' => $menuSnapshot,
        ]);
    }

    public function updateCartItem(int $cartItemId, int $quantity, ?string $note, array $selectedOptions)
    {
        $item = $this->model->findOrFail($cartItemId);
        $menu = VendorMenu::with('food')->findOrFail($item->vendor_menu_id);

        $richOptions = [];
        if (empty($selectedOptions)) {
            $richOptions = [];
        } elseif (isset($selectedOptions[0]['id'])) {
            $richOptions = $selectedOptions;
        } else {
            $options = VendorMenuOption::whereIn('id', $selectedOptions)->get();
            $richOptions = $options->map(function ($opt) {
                return [
                    'id' => $opt->id,
                    'name' => $opt->name,
                    'price' => (float) $opt->price_adjustment,
                    'price_adjustment' => (float) $opt->price_adjustment,
                ];
            })->toArray();
        }

        $basePrice = (float) $menu->price;
        $adjustments = 0.0;
        foreach ($richOptions as $opt) {
            $adjustments += (float) ($opt['price'] ?? $opt['price_adjustment'] ?? 0.0);
        }
        $unitPrice = $basePrice + $adjustments;

        $menuSnapshot = [
            'id' => $menu->id,
            'name' => $menu->food->name ?? $menu->name,
            'description' => $menu->description ?? $menu->food->description ?? '',
            'image' => $menu->image ?? $menu->food->default_image ?? '',
            'base_price' => $basePrice,
        ];

        $item->update([
            'quantity' => $quantity,
            'unit_price' => $unitPrice,
            'subtotal' => $unitPrice * $quantity,
            'note' => $note,
            'selected_options' => $richOptions,
            'menu_snapshot' => $menuSnapshot,
        ]);

        return $item;
    }

    public function remove(int $cartItemId)
    {
        return $this->delete($cartItemId);
    }

    public function clear(User $user)
    {
        return $this->model->newQuery()
            ->where('user_id', $user->id)
            ->delete();
    }

    public function calculateTotal(User $user)
    {
        return (float) $this->model->newQuery()
            ->where('user_id', $user->id)
            ->sum('subtotal');
    }

    public function groupByVendor(User $user)
    {
        $items = $this->getCart($user);

        return $items->groupBy(function ($item) {
            return $item->vendorMenu->vendor_id;
        });
    }
}
