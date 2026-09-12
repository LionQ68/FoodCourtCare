<?php

namespace App\Services;

use App\Models\User;
use App\Models\VendorMenu;
use App\Models\VendorMenuOption;
use App\Repositories\Contracts\CartRepositoryInterface;
use Illuminate\Validation\ValidationException;

class CartService
{
    protected CartRepositoryInterface $cartRepository;

    public function __construct(CartRepositoryInterface $cartRepository)
    {
        $this->cartRepository = $cartRepository;
    }

    public function getCart(User $user)
    {
        return $this->cartRepository->getCart($user);
    }

    public function addToCart(User $user, int $vendorMenuId, int $quantity, ?string $note, array $selectedOptions)
    {
        $this->validateItem($user, $vendorMenuId, $quantity, $selectedOptions);

        return $this->cartRepository->add($user, $vendorMenuId, $quantity, $note, $selectedOptions);
    }

    public function updateCartItem(User $user, int $cartItemId, int $quantity, ?string $note, array $selectedOptions)
    {
        $cartItem = $this->cartRepository->find($cartItemId);
        if (! $cartItem || $cartItem->user_id !== $user->id) {
            throw ValidationException::withMessages(['cart_item' => ['ไม่พบรายการสินค้าในตะกร้า']]);
        }

        $this->validateItem($user, $cartItem->vendor_menu_id, $quantity, $selectedOptions, $cartItemId);

        return $this->cartRepository->updateCartItem($cartItemId, $quantity, $note, $selectedOptions);
    }

    public function removeFromCart(User $user, int $cartItemId)
    {
        $cartItem = $this->cartRepository->find($cartItemId);
        if (! $cartItem || $cartItem->user_id !== $user->id) {
            throw ValidationException::withMessages(['cart_item' => ['ไม่พบรายการสินค้าในตะกร้า']]);
        }

        return $this->cartRepository->remove($cartItemId);
    }

    public function clearCart(User $user)
    {
        return $this->cartRepository->clear($user);
    }

    public function validateItem(User $user, int $vendorMenuId, int $quantity, array $selectedOptions, ?int $excludeCartItemId = null)
    {
        $menu = VendorMenu::with(['optionGroups.options', 'food'])->find($vendorMenuId);
        if (! $menu) {
            throw ValidationException::withMessages(['menu' => ['ไม่พบเมนูอาหารนี้ในระบบ']]);
        }

        if (! $menu->is_available) {
            throw ValidationException::withMessages(['menu' => ['เมนูอาหารนี้ไม่พร้อมให้บริการในขณะนี้']]);
        }

        if ($quantity <= 0) {
            throw ValidationException::withMessages(['quantity' => ['จำนวนสินค้าต้องมากกว่า 0']]);
        }

        // Include matching cart rows when enforcing the existing daily limit.
        $inCartQty = $this->cartRepository->getCart($user)
            ->where('vendor_menu_id', $vendorMenuId)
            ->when($excludeCartItemId, function ($query) use ($excludeCartItemId) {
                return $query->where('id', '!=', $excludeCartItemId);
            })
            ->sum('quantity');

        $totalDesiredQty = $inCartQty + $quantity;

        // Daily limit checking
        if ($menu->daily_limit !== null && $totalDesiredQty > $menu->daily_limit) {
            throw ValidationException::withMessages(['daily_limit' => ['จำนวนสินค้าเกินโควตาการสั่งซื้อต่อวันสำหรับเมนูนี้ (จำกัด '.$menu->daily_limit.' จานต่อวัน)']]);
        }

        // Selected options checking
        $options = VendorMenuOption::whereIn('id', $selectedOptions)->get();
        $groupOptionIds = $menu->optionGroups->flatMap(fn ($g) => $g->options->pluck('id'))->toArray();

        foreach ($selectedOptions as $optId) {
            if (! in_array($optId, $groupOptionIds)) {
                throw ValidationException::withMessages(['selected_options' => ['ตัวเลือกอาหารที่เลือกไม่ถูกต้องสำหรับเมนูนี้']]);
            }
        }

        // Enforce Min/Max per option group
        foreach ($menu->optionGroups as $group) {
            $selectedInGroup = $options->where('option_group_id', $group->id)->count();

            if ($selectedInGroup < $group->minimum) {
                throw ValidationException::withMessages(['selected_options' => ['กรุณาเลือกตัวเลือกในกลุ่ม "'.$group->name.'" อย่างน้อย '.$group->minimum.' รายการ']]);
            }

            if ($selectedInGroup > $group->maximum) {
                throw ValidationException::withMessages(['selected_options' => ['คุณสามารถเลือกตัวเลือกในกลุ่ม "'.$group->name.'" ได้ไม่เกิน '.$group->maximum.' รายการ']]);
            }
        }
    }

    public function getSummary(User $user)
    {
        return app(PricingService::class)->calculateCart($user, $this->getCart($user));
    }
}
