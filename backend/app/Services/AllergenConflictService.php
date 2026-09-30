<?php

namespace App\Services;

use App\Models\User;
use App\Models\VendorMenu;
use Illuminate\Database\Eloquent\Builder;

/**
 * AllergenConflictService — Phase 12G.2
 *
 * Stateless domain service responsible for:
 *   - Directional allergen conflict matrix mapping.
 *   - Normalized Thai and English keyword dictionary definitions.
 *   - Ingredient keyword matching with parameter-bound SQL constraints.
 *   - False-positive protection (e.g. egg vs eggplant, bread vs breadfruit).
 *   - Ambiguous/generic ingredient detection for user-facing cautions.
 *   - Shared SQL safety pipeline construction.
 */
class AllergenConflictService
{
    /**
     * Directional conflict matrix: Member allergen slug => List of conflicting menu allergen slugs.
     */
    private const DIRECTIONAL_ALLERGEN_MAP = [
        'seafood' => ['seafood', 'fish', 'shrimp', 'shellfish', 'crustacean', 'mollusc'],
        'fish' => ['fish', 'seafood'],
        // A recorded shrimp allergy is intentionally specific: only shrimp is
        // a conflict. Other seafood must not produce a shrimp-allergy warning.
        'shrimp' => ['shrimp'],
        'shellfish' => ['shellfish', 'shrimp', 'seafood', 'crustacean', 'mollusc'],
        'crustacean' => ['crustacean', 'shrimp', 'shellfish', 'seafood'],
        'mollusc' => ['mollusc', 'shellfish', 'seafood'],
        'milk' => ['milk'],
        'egg' => ['egg'],
        'soy' => ['soy'],
        'wheat' => ['wheat'],
        'peanut' => ['peanut'],
        'sesame' => ['sesame'],
        'tree-nut' => ['tree-nut'],
        'celery' => ['celery'],
        'mustard' => ['mustard'],
        'sulfite' => ['sulfite'],
        'lupin' => ['lupin'],
        'gluten-cereal' => ['gluten-cereal', 'wheat'],
    ];

    /**
     * Thai & English ingredient keywords mapped by member allergen slug.
     */
    private const ALLERGEN_KEYWORDS = [
        'seafood' => [
            'กุ้ง', 'ทะเล', 'ปลา', 'หอย', 'ปู', 'กั้ง', 'หมึก',
            'shrimp', 'prawn', 'fish', 'seafood', 'shellfish', 'crab', 'squid',
        ],
        'fish' => [
            'ปลา', 'fish', 'แซลมอน', 'ทูน่า', 'ซาบะ', 'กะพง', 'salmon', 'tuna',
        ],
        'shrimp' => [
            'กุ้ง', 'shrimp', 'prawn',
        ],
        'shellfish' => [
            'หอย', 'ปู', 'กั้ง', 'หมึก', 'shellfish', 'crab', 'squid', 'ทะเล', 'seafood',
        ],
        'crustacean' => [
            'กุ้ง', 'ปู', 'กั้ง', 'shrimp', 'prawn', 'crab', 'crayfish', 'lobster',
        ],
        'mollusc' => [
            'หอย', 'หมึก', 'mollusc', 'mollusk', 'mussel', 'oyster', 'clam', 'scallop', 'squid', 'octopus',
        ],
        'milk' => [
            'นม', 'milk', 'เนย', 'ชีส', 'โยเกิร์ต', 'butter', 'cheese', 'yogurt', 'cream', 'ครีม',
        ],
        'egg' => [
            'ไข่', 'egg', 'มายองเนส', 'mayo', 'mayonnaise',
        ],
        'soy' => [
            'ถั่วเหลือง', 'soy', 'เต้าหู้', 'tofu', 'ซีอิ๊ว', 'soy sauce', 'edamame',
        ],
        'wheat' => [
            'แป้งสาลี', 'wheat', 'ขนมปัง', 'bread', 'pasta', 'พาสต้า', 'บะหมี่',
        ],
        'peanut' => [
            'ถั่วลิสง', 'peanut',
        ],
        'sesame' => [
            'งา', 'sesame',
        ],
        'tree-nut' => [
            'อัลมอนด์', 'เม็ดมะม่วงหิมพานต์', 'วอลนัท', 'พิสตาชิโอ', 'พีแคน', 'แมคคาเดเมีย', 'เฮเซลนัท',
            'almond', 'cashew', 'walnut', 'pistachio', 'pecan', 'macadamia', 'hazelnut', 'brazil nut',
        ],
        'celery' => ['ขึ้นฉ่าย', 'เซเลอรี', 'celery'],
        'mustard' => ['มัสตาร์ด', 'mustard'],
        'sulfite' => ['ซัลไฟต์', 'ซัลเฟอร์ไดออกไซด์', 'sulfite', 'sulphite', 'sulfur dioxide'],
        'lupin' => ['ลูพิน', 'lupin', 'lupine'],
        'gluten-cereal' => [
            'กลูเตน', 'แป้งสาลี', 'ข้าวสาลี', 'ข้าวไรย์', 'ข้าวบาร์เลย์', 'ขนมปัง', 'พาสต้า', 'บะหมี่',
            'gluten', 'wheat', 'rye', 'barley', 'bread', 'pasta', 'noodle',
        ],
    ];

    /**
     * Ambiguous/generic ingredient terms that obscure allergen content.
     * When present in an allergic member's recipe, the recipe is uninspectable (fail-closed).
     */
    private const AMBIGUOUS_TERMS = [
        'ซอส', 'เครื่องปรุง', 'ผงปรุงรส', 'น้ำสลัด', 'ซุป', 'น้ำซุป',
        'sauce', 'seasoning', 'premix', 'soup', 'gravy', 'dressing', 'flavoring',
    ];

    /**
     * Safely escape SQL LIKE pattern special characters (%, _, \).
     */
    public function escapeLike(string $value): string
    {
        return str_replace(['\\', '%', '_'], ['\\\\', '\%', '\_'], $value);
    }

    /**
     * Resolve all conflicting allergen slugs for a given set of member allergen slugs (Directional).
     *
     * @param  string[]  $memberAllergenSlugs
     * @return string[]
     */
    public function getConflictingAllergenSlugs(array $memberAllergenSlugs): array
    {
        $conflicts = [];

        foreach ($memberAllergenSlugs as $slug) {
            $normalized = strtolower(trim($slug));
            $mapped = self::DIRECTIONAL_ALLERGEN_MAP[$normalized] ?? [$normalized];
            foreach ($mapped as $target) {
                $conflicts[] = $target;
            }
        }

        return array_values(array_unique($conflicts));
    }

    /**
     * Resolve ingredient keywords for a given set of member allergen slugs.
     *
     * @param  string[]  $memberAllergenSlugs
     * @return string[]
     */
    public function getIngredientKeywords(array $memberAllergenSlugs): array
    {
        $keywords = [];

        foreach ($memberAllergenSlugs as $slug) {
            $normalized = strtolower(trim($slug));
            if (isset(self::ALLERGEN_KEYWORDS[$normalized])) {
                foreach (self::ALLERGEN_KEYWORDS[$normalized] as $kw) {
                    $keywords[] = strtolower(trim($kw));
                }
            }
        }

        return array_values(array_unique($keywords));
    }

    /**
     * Build non-blocking allergy cautions for a menu that passed the direct
     * allergen filter. These messages deliberately distinguish a direct
     * allergy from incomplete ingredient data. A shrimp allergy does not
     * generate cautions for crab, lobster, mollusks, squid, fish, or generic
     * seafood; only a direct shrimp match is treated as a conflict.
     *
     * @return string[]
     */
    public function getWarningsForMenu(User $user, VendorMenu $menu): array
    {
        $user->loadMissing('allergens');
        $memberSlugs = $user->allergens
            ->pluck('slug')
            ->map(fn ($slug) => strtolower(trim((string) $slug)))
            ->filter()
            ->unique()
            ->values()
            ->all();

        if ($memberSlugs === []) {
            return [];
        }

        // For a shrimp-only profile, the UI must remain silent unless the menu
        // contains shrimp itself. Direct shrimp detection is handled by
        // getDirectConflictsForMenu(), so there is no separate caution here.
        if ($memberSlugs === ['shrimp']) {
            return [];
        }

        $food = $menu->food;
        $ingredientNames = [];
        $ingredientEntries = [];
        foreach ($food?->activeRecipe?->ingredients ?? [] as $recipeIngredient) {
            $ingredient = $recipeIngredient->ingredient;
            if (! $ingredient) {
                continue;
            }

            $searchNames = [];
            foreach ([$ingredient->name, $ingredient->name_th] as $name) {
                $normalized = mb_strtolower(trim((string) $name));
                if ($normalized !== '') {
                    $ingredientNames[] = $normalized;
                    $searchNames[] = $normalized;
                }
            }

            if ($searchNames !== []) {
                $thaiName = trim((string) $ingredient->name_th);
                $englishName = trim((string) $ingredient->name);
                $ingredientEntries[] = [
                    'display_name' => $thaiName !== '' ? $thaiName : $englishName,
                    'search_names' => $searchNames,
                ];
            }
        }

        $warnings = [];

        if ($this->containsExactTerm($ingredientNames, self::AMBIGUOUS_TERMS)) {
            $ambiguousIngredients = $this->matchingIngredientNames(
                $ingredientEntries,
                self::AMBIGUOUS_TERMS,
                exact: true
            );
            $source = $ambiguousIngredients === []
                ? ''
                : ' (วัตถุดิบ: '.implode(', ', $ambiguousIngredients).')';
            $warnings[] = 'ข้อมูลส่วนผสมบางรายการยังไม่ละเอียด'.$source.': โปรดสอบถามร้าน';
        }

        return array_values(array_unique($warnings));
    }

    /**
     * Return the member allergens that directly conflict with this menu.
     * This uses the same directional matrix and ingredient dictionary as the
     * recommendation safety query, while keeping cautions separate.
     *
     * @return string[]
     */
    public function getDirectConflictsForMenu(User $user, VendorMenu $menu): array
    {
        $user->loadMissing('allergens');

        $menuAllergenSlugs = $menu->food?->allergens
            ?->pluck('slug')
            ->map(fn ($slug) => strtolower(trim((string) $slug)))
            ->filter()
            ->unique()
            ->values()
            ->all() ?? [];

        $ingredientNames = [];
        foreach ($menu->food?->activeRecipe?->ingredients ?? [] as $recipeIngredient) {
            $ingredient = $recipeIngredient->ingredient;
            if (! $ingredient) {
                continue;
            }

            $name = mb_strtolower(trim(
                ((string) $ingredient->name).' '.((string) $ingredient->name_th)
            ));
            if ($name !== '') {
                $ingredientNames[] = $name;
            }
        }

        $conflicts = [];
        foreach ($user->allergens as $allergen) {
            $slug = strtolower(trim((string) $allergen->slug));
            if ($slug === '') {
                continue;
            }

            $conflictingSlugs = $this->getConflictingAllergenSlugs([$slug]);
            $hasFoodConflict = array_intersect($menuAllergenSlugs, $conflictingSlugs) !== [];
            $keywords = self::ALLERGEN_KEYWORDS[$slug]
                ?? $this->customAllergenKeywords((string) $allergen->name);
            $hasIngredientConflict = false;

            foreach ($ingredientNames as $ingredientName) {
                foreach ($keywords as $keyword) {
                    $normalizedKeyword = mb_strtolower(trim((string) $keyword));
                    if ($normalizedKeyword === '') {
                        continue;
                    }
                    if ($slug === 'egg' && $normalizedKeyword === 'egg'
                        && str_contains($ingredientName, 'eggplant')) {
                        continue;
                    }
                    if ($slug === 'wheat' && $normalizedKeyword === 'bread'
                        && str_contains($ingredientName, 'breadfruit')) {
                        continue;
                    }
                    if (str_contains($ingredientName, $normalizedKeyword)) {
                        $hasIngredientConflict = true;
                        break 2;
                    }
                }
            }

            if ($hasFoodConflict || $hasIngredientConflict) {
                $conflicts[] = (string) $allergen->name;
            }
        }

        return array_values(array_unique($conflicts));
    }

    /**
     * Apply shared SQL safety filters to a Menu Eloquent builder query.
     *
     * Shared pipeline enforces:
     *   1. Menu active status (`status = 'active'` AND `is_available = true`).
     *   2. Vendor active status (`vendor.is_active = true` AND `vendor.is_open = true`).
     *   3. Allergen safety filters for members with 1+ recorded allergies (fail-closed).
     */
    public function applySafetyFilters(Builder $query, User $user): Builder
    {
        // 1. Menu active filter
        $query->where('vendor_menus.status', 'active')
            ->where('vendor_menus.is_available', true);

        // 2. Vendor active & open filter
        $query->whereHas('vendor', function ($q) {
            $q->where('vendors.is_active', true)->where('vendors.is_open', true);
        });

        // 3. Member Allergen Safety Filters
        $allergens = $user->allergens;

        if ($allergens->isEmpty()) {
            return $query;
        }

        // Allergic member: apply conservative fail-closed filters
        $memberSlugs = $allergens->pluck('slug')->toArray();
        $conflictingSlugs = $this->getConflictingAllergenSlugs($memberSlugs);
        $keywords = $this->getIngredientKeywords($memberSlugs);
        foreach ($allergens as $allergen) {
            $slug = strtolower(trim((string) $allergen->slug));
            if (! array_key_exists($slug, self::ALLERGEN_KEYWORDS)) {
                $keywords = array_merge($keywords, $this->customAllergenKeywords((string) $allergen->name));
            }
        }
        $keywords = array_values(array_unique(array_filter($keywords)));

        // 4a. Exclude Food-level allergen matches
        $query->whereHas('food', function ($q) use ($conflictingSlugs) {
            $q->whereDoesntHave('allergens', function ($q2) use ($conflictingSlugs) {
                $q2->whereIn('allergens.slug', $conflictingSlugs);
            });
        });

        // 4b. Recipe inspectability requirement: Must have an active recipe with ingredients
        $query->whereHas('food.activeRecipe.ingredients');

        // Exclude if any recipe_ingredient has null ingredient_id (orphaned)
        $query->whereDoesntHave('food.activeRecipe.ingredients', function ($riQuery) {
            $riQuery->whereNull('ingredient_id');
        });

        // Exclude if any ingredient has both name and name_th blank/null
        $query->whereDoesntHave('food.activeRecipe.ingredients.ingredient', function ($ingQuery) {
            $ingQuery->where(function ($q) {
                $q->where(function ($q1) {
                    $q1->whereNull('name')->orWhere('name', '');
                })->where(function ($q2) {
                    $q2->whereNull('name_th')->orWhere('name_th', '');
                });
            });
        });

        // Generic ingredient names are no longer treated as proof of a direct
        // allergen conflict. The menu remains visible and receives a caution
        // from getWarningsForMenu() instead.

        // Exclude if any ingredient matches allergen keywords (with false-positive exemption for eggplant/breadfruit)
        if (! empty($keywords)) {
            $query->whereDoesntHave('food.activeRecipe.ingredients.ingredient', function ($ingQuery) use ($keywords, $memberSlugs) {
                $ingQuery->where(function ($sub) use ($keywords, $memberSlugs) {
                    foreach ($keywords as $kw) {
                        $escaped = $this->escapeLike($kw);
                        $sub->orWhere(function ($clause) use ($escaped, $kw, $memberSlugs) {
                            $clause->where(function ($c) use ($escaped) {
                                $c->where('ingredients.name', 'like', "%{$escaped}%")
                                    ->orWhere('ingredients.name_th', 'like', "%{$escaped}%");
                            });

                            // False positive guards
                            if ($kw === 'egg' && in_array('egg', $memberSlugs, true)) {
                                $clause->where('ingredients.name', 'not like', '%eggplant%');
                            }
                            if ($kw === 'bread' && in_array('wheat', $memberSlugs, true)) {
                                $clause->where('ingredients.name', 'not like', '%breadfruit%');
                            }
                        });
                    }
                });
            });
        }

        return $query;
    }

    /** @return string[] */
    private function customAllergenKeywords(string $name): array
    {
        $normalized = mb_strtolower(trim($name));
        if ($normalized === '') {
            return [];
        }

        preg_match_all('/[\p{L}\p{N}]+/u', $normalized, $matches);
        $tokens = array_values(array_filter(
            $matches[0] ?? [],
            fn (string $token) => mb_strlen($token) >= 2
        ));

        return array_values(array_unique(array_merge([$normalized], $tokens)));
    }

    /** @param string[] $haystacks @param string[] $keywords */
    private function containsKeyword(array $haystacks, array $keywords): bool
    {
        foreach ($haystacks as $haystack) {
            foreach ($keywords as $keyword) {
                if (str_contains($haystack, mb_strtolower($keyword))) {
                    return true;
                }
            }
        }

        return false;
    }

    /** @param string[] $values @param string[] $terms */
    private function containsExactTerm(array $values, array $terms): bool
    {
        $normalizedTerms = array_map(
            fn (string $term) => mb_strtolower(trim($term)),
            $terms
        );

        return array_intersect($values, $normalizedTerms) !== [];
    }

    /**
     * Return localized ingredient names responsible for a warning.
     *
     * @param  array<int, array{display_name: string, search_names: string[]}>  $ingredients
     * @param  string[]  $keywords
     * @return string[]
     */
    private function matchingIngredientNames(array $ingredients, array $keywords, bool $exact = false): array
    {
        $matches = [];
        $normalizedKeywords = array_map(
            fn (string $keyword) => mb_strtolower(trim($keyword)),
            $keywords
        );

        foreach ($ingredients as $ingredient) {
            $matched = $exact
                ? array_intersect($ingredient['search_names'], $normalizedKeywords) !== []
                : $this->containsKeyword($ingredient['search_names'], $normalizedKeywords);

            if ($matched) {
                $matches[] = $ingredient['display_name'];
            }
        }

        return array_values(array_unique($matches));
    }
}
