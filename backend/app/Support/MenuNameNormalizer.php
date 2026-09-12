<?php

namespace App\Support;

use App\Models\MenuNameAlias;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Schema;

class MenuNameNormalizer
{
    private const ALIAS_CACHE_KEY = 'approved_menu_name_aliases_v1';

    public static function normalize(string $name): string
    {
        $normalized = mb_strtolower(trim($name), 'UTF-8');
        foreach (config('menu_ingredient_suggestions.replacements', []) as $search => $replacement) {
            $normalized = str_replace($search, $replacement, $normalized);
        }
        foreach (self::approvedAliases() as $search => $replacement) {
            $normalized = str_replace($search, $replacement, $normalized);
        }

        return preg_replace('/[^\p{Thai}a-z0-9]+/u', '', $normalized) ?? $normalized;
    }

    public static function learningKey(string $name): string
    {
        $normalized = self::normalize($name);
        foreach (config('menu_ingredient_suggestions.marketing_terms', []) as $term) {
            $normalized = str_replace(self::normalize($term), '', $normalized);
        }

        return $normalized;
    }

    public static function clearAliasCache(): void
    {
        Cache::forget(self::ALIAS_CACHE_KEY);
    }

    private static function approvedAliases(): array
    {
        if (! Schema::hasTable('menu_name_aliases')) {
            return [];
        }

        return Cache::remember(self::ALIAS_CACHE_KEY, 300, function (): array {
            return MenuNameAlias::query()
                ->where('status', 'approved')
                ->where('is_active', true)
                ->orderByDesc('version')
                ->get()
                ->unique(fn (MenuNameAlias $alias) => mb_strtolower(trim($alias->alias), 'UTF-8'))
                ->mapWithKeys(fn (MenuNameAlias $alias) => [
                    mb_strtolower(trim($alias->alias), 'UTF-8') => mb_strtolower(trim($alias->canonical_term), 'UTF-8'),
                ])
                ->all();
        });
    }
}
