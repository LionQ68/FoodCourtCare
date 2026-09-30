<?php

namespace App\Services;

use App\Models\RecipeTemplate;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Schema;

class RecipeTemplateCatalogService
{
    public const CACHE_KEY = 'approved_recipe_template_profiles_v1';

    public const CATALOG_MENU_PREFIX = 'catalog_menu_';

    public function approvedProfiles(): array
    {
        $defaults = array_merge(
            config('menu_ingredient_suggestions.profiles', []),
            config('menu_ingredient_template_expansion', [])
        );
        if (! Schema::hasTable('recipe_templates')) {
            return $defaults;
        }

        return Cache::remember(self::CACHE_KEY, 300, function () use ($defaults): array {
            $profiles = $defaults;
            $templates = RecipeTemplate::query()
                ->where('status', 'approved')
                ->where('is_active', true)
                ->with('ingredients.ingredient')
                ->orderBy('key')
                ->orderByDesc('version')
                ->get()
                ->unique('key');

            foreach ($templates as $template) {
                $components = $template->ingredients
                    ->filter(fn ($row) => $row->ingredient && $row->ingredient->is_active)
                    ->map(fn ($row) => [
                        'ingredient' => $row->ingredient->name,
                        'quantity' => (float) $row->quantity,
                        'unit' => $row->unit,
                    ])
                    ->values()
                    ->all();
                $fallback = $defaults[$template->key] ?? [];
                $profiles[$template->key] = [
                    'label' => $template->label,
                    'menu_group' => $template->menu_group ?? ($fallback['menu_group'] ?? null),
                    'aliases' => $template->aliases ?: ($fallback['aliases'] ?? []),
                    'name_pattern' => $template->name_pattern,
                    'semantic_tags' => $template->semantic_tags ?: ($fallback['semantic_tags'] ?? []),
                    'prefer_minced_pork' => $template->prefer_minced_pork,
                    'complete_recipe' => str_starts_with($template->key, self::CATALOG_MENU_PREFIX),
                    'components' => $components ?: ($fallback['components'] ?? []),
                    'template_id' => $template->id,
                    'version' => $template->version,
                    'reviewed_by' => $template->reviewed_by,
                    'reviewed_at' => $template->reviewed_at?->toIso8601String(),
                ];
            }

            return $profiles;
        });
    }

    public function forgetCache(): void
    {
        Cache::forget(self::CACHE_KEY);
    }
}
