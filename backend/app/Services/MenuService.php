<?php

namespace App\Services;

use App\Models\Menu;
use Illuminate\Support\Str;

class MenuService
{
    public function create(array $data): Menu
    {
        $tasteIds = $data['taste_tag_ids'] ?? [];
        $allergenIds = $data['allergen_ids'] ?? [];
        unset($data['taste_tag_ids'], $data['allergen_ids']);

        $menu = Menu::query()->create($data + ['slug' => Str::slug($data['name'])]);
        $menu->tasteTags()->sync($tasteIds);
        $menu->allergens()->sync($allergenIds);

        return $menu->load(['vendor', 'category', 'nutrition', 'tasteTags', 'allergens']);
    }

    public function update(Menu $menu, array $data): Menu
    {
        $tasteIds = $data['taste_tag_ids'] ?? null;
        $allergenIds = $data['allergen_ids'] ?? null;
        unset($data['taste_tag_ids'], $data['allergen_ids']);

        if (isset($data['name'])) {
            $data['slug'] = Str::slug($data['name']);
        }

        $menu->update($data);
        if ($tasteIds !== null) $menu->tasteTags()->sync($tasteIds);
        if ($allergenIds !== null) $menu->allergens()->sync($allergenIds);

        return $menu->load(['vendor', 'category', 'nutrition', 'tasteTags', 'allergens']);
    }
}