<?php

namespace App\Services;

use App\Models\Ingredient;
use App\Models\Recipe;
use App\Models\RecipeSuggestionChoice;
use App\Support\MenuNameNormalizer;
use Illuminate\Support\Collection;

class RecipeIngredientSuggestionService
{
    public function __construct(
        private MenuSearchIndexer $searchIndexer,
        private RecipeTemplateCatalogService $templateCatalog,
        private MenuSemanticSearchService $semanticSearch
    ) {}

    /**
     * Suggest a reviewable recipe draft or ask the vendor to choose a similar dish.
     * Nothing is persisted by this method.
     */
    public function suggest(
        string $menuName,
        ?int $vendorId,
        string $recipeType = 'per_serving',
        int $yieldServings = 1
    ): array {
        $normalizedName = $this->normalizeMenuName($menuName);
        $targetServings = $recipeType === 'batch' ? $yieldServings : 1;
        $analysis = $this->analyzeName($normalizedName);
        $semanticSignals = $this->semanticSearch->signals($menuName);
        $learned = $this->learnedVendorRecipe($menuName, $vendorId);
        if ($learned !== null) {
            $result = $this->fromExistingRecipe(
                $learned,
                0.96,
                $targetServings,
                $recipeType,
                $menuName,
                $normalizedName
            );
            $result['source'] = 'learned_recipe';
            $result['source_label'] = 'สูตรที่ร้านเคยยืนยันสำหรับชื่อใกล้เคียงนี้';
            $result['candidate_key'] = 'recipe:'.$learned->id;

            return $result;
        }

        $existing = $this->closestVendorRecipe($normalizedName, $vendorId);

        if ($existing !== null) {
            $result = $this->fromExistingRecipe(
                $existing['recipe'],
                $existing['similarity'],
                $targetServings,
                $recipeType,
                $menuName,
                $normalizedName
            );
            $result['candidate_key'] = 'recipe:'.$existing['recipe']->id;

            return $result;
        }

        $profileKey = $this->directProfileKey($normalizedName);
        if ($profileKey !== null) {
            $result = $this->fromProfile(
                $profileKey,
                $menuName,
                $normalizedName,
                $analysis,
                $recipeType,
                $targetServings,
                $vendorId,
                $semanticSignals
            );
            $result['candidate_key'] = 'template:'.$profileKey;

            return $result;
        }

        if ($analysis['base'] !== null || $analysis['protein'] !== null) {
            return $this->clarificationResponse(
                $menuName,
                $normalizedName,
                $analysis,
                $recipeType,
                $targetServings,
                $vendorId,
                $semanticSignals
            );
        }

        $result = $this->response(
            $menuName,
            $normalizedName,
            'no_match',
            'no_match',
            'ไม่พบแม่แบบหรือองค์ประกอบอาหารที่ตรงกัน',
            0.0,
            $recipeType,
            $targetServings,
            [],
            ['ยังไม่เข้าใจชื่อเมนูนี้ กรุณาเพิ่มวัตถุดิบด้วยตนเอง'],
            [],
            $analysis['marketing_terms'],
            [],
            $semanticSignals
        );

        return $result;
    }

    private function closestVendorRecipe(string $normalizedName, ?int $vendorId): ?array
    {
        if (! $vendorId) {
            return null;
        }

        $recipes = Recipe::query()
            ->where('is_active', true)
            ->whereHas('food.vendorMenus', fn ($query) => $query->where('vendor_id', $vendorId))
            ->with(['food', 'ingredients.ingredient.category'])
            ->limit(100)
            ->get();

        $best = null;
        foreach ($recipes as $recipe) {
            $candidateName = $this->normalizeMenuName((string) $recipe->food?->name);
            $similarity = $this->similarity($normalizedName, $candidateName);
            if ($similarity >= 0.78 && ($best === null || $similarity > $best['similarity'])) {
                $best = ['recipe' => $recipe, 'similarity' => $similarity];
            }
        }

        return $best;
    }

    private function fromExistingRecipe(
        Recipe $recipe,
        float $similarity,
        int $targetServings,
        string $recipeType,
        string $menuName,
        string $normalizedName
    ): array {
        $sourceYield = max(1, (int) $recipe->yield_servings);
        $scale = $targetServings / $sourceYield;
        $ingredients = $recipe->ingredients
            ->filter(fn ($row) => $row->ingredient && $row->ingredient->is_active)
            ->values()
            ->map(fn ($row) => $this->ingredientPayload(
                $row->ingredient,
                round((float) $row->quantity * $scale, 4),
                $row->unit,
                (float) $row->loss_percent,
                'อ้างอิงจากสูตรเดิมของร้าน: '.($recipe->food?->name ?? $recipe->name),
                min(0.99, max(0.80, $similarity))
            ))
            ->all();

        return $this->response(
            $menuName,
            $normalizedName,
            'suggest_draft',
            'existing_recipe',
            'สูตรเดิมของร้าน: '.($recipe->food?->name ?? $recipe->name),
            min(0.99, max(0.80, $similarity)),
            $recipeType,
            $targetServings,
            $ingredients
        );
    }

    private function fromProfile(
        string $profileKey,
        string $menuName,
        string $normalizedName,
        array $analysis,
        string $recipeType,
        int $targetServings,
        ?int $vendorId,
        array $semanticSignals = []
    ): array {
        $profile = $this->profiles()[$profileKey];
        [$ingredients, $warnings] = $this->profileIngredients(
            $profileKey,
            $profile,
            $analysis,
            $targetServings,
            $vendorId
        );
        $detectedTerms = $this->detectedTerms($analysis, $profile['label']);
        $confidence = $analysis['protein'] !== null ? 0.90 : 0.80;

        $result = $this->response(
            $menuName,
            $normalizedName,
            $ingredients === [] ? 'no_match' : 'suggest_draft',
            $ingredients === [] ? 'no_match' : 'name_template',
            'แม่แบบ'.$profile['label'].'จากชื่อเมนู',
            $ingredients === [] ? 0.0 : $confidence,
            $recipeType,
            $targetServings,
            $ingredients,
            $warnings,
            $detectedTerms,
            $analysis['marketing_terms'],
            [],
            $semanticSignals
        );
        $result['template_id'] = $profile['template_id'] ?? null;
        $result['template_version'] = $profile['version'] ?? null;
        $result['template_reviewed_at'] = $profile['reviewed_at'] ?? null;

        return $result;
    }

    private function clarificationResponse(
        string $menuName,
        string $normalizedName,
        array $analysis,
        string $recipeType,
        int $targetServings,
        ?int $vendorId,
        array $semanticSignals = []
    ): array {
        $candidates = $this->indexedVendorCandidates(
            $analysis,
            $recipeType,
            $targetServings,
            $vendorId
        );
        $preferredGroup = str_contains($normalizedName, 'แกง')
            ? 'curry_rice'
            : ($analysis['base'] !== null ? 'made_to_order' : null);
        foreach ($this->semanticSearch->rankProfiles($this->profiles(), $semanticSignals, $preferredGroup) as $rankedProfile) {
            if (count($candidates) >= 4) {
                break;
            }
            $profileKey = $rankedProfile['key'];
            $profile = $rankedProfile['profile'];
            [$ingredients, $warnings] = $this->profileIngredients(
                $profileKey,
                $profile,
                $analysis,
                $targetServings,
                $vendorId
            );
            if ($ingredients === []) {
                continue;
            }

            $candidateName = strtr($profile['name_pattern'], [
                '{base}' => $analysis['base']['label'] ?? '',
                '{protein}' => $this->profileProtein($profile, $analysis)['label'] ?? '',
            ]);
            $candidates[] = [
                'candidate_id' => 'template:'.$profileKey,
                'name' => $candidateName,
                'source' => 'name_template',
                'source_label' => 'แม่แบบ'.$profile['label'],
                'confidence' => min(0.85, 0.60 + $rankedProfile['semantic_score']),
                'confidence_label' => $rankedProfile['semantic_score'] >= 0.15 ? 'ปานกลาง' : 'ต่ำ',
                'allergen_status' => 'unverified',
                'semantic_score' => $rankedProfile['semantic_score'],
                'matched_semantic_tags' => $rankedProfile['matched_semantic_tags'],
                'template_version' => $profile['version'] ?? null,
                'template_reviewed_at' => $profile['reviewed_at'] ?? null,
                'ingredients' => $ingredients,
                'warnings' => $this->standardWarnings($warnings),
            ];

        }

        return $this->response(
            $menuName,
            $normalizedName,
            $candidates === [] ? 'no_match' : 'needs_clarification',
            $candidates === [] ? 'no_match' : 'clarification',
            $candidates === []
                ? 'ไม่พบเมนูใกล้เคียง'
                : 'ชื่อเมนูยังไม่ระบุวิธีปรุง กรุณาเลือกเมนูที่ใช้วัตถุดิบใกล้เคียง',
            $candidates === [] ? 0.0 : 0.55,
            $recipeType,
            $targetServings,
            [],
            $candidates === [] ? ['กรุณาเพิ่มวัตถุดิบด้วยตนเอง'] : [],
            $this->detectedTerms($analysis),
            $analysis['marketing_terms'],
            $candidates,
            $semanticSignals
        );
    }

    private function learnedVendorRecipe(string $menuName, ?int $vendorId): ?Recipe
    {
        if (! $vendorId) {
            return null;
        }

        $choice = RecipeSuggestionChoice::query()
            ->where('vendor_id', $vendorId)
            ->where('normalized_menu_name', MenuNameNormalizer::learningKey($menuName))
            ->whereNotNull('recipe_id')
            ->orderByDesc('selection_count')
            ->orderByDesc('last_selected_at')
            ->with(['recipe.food', 'recipe.ingredients.ingredient.category'])
            ->first();
        $recipe = $choice?->recipe;
        if (! $recipe || ! $recipe->is_active) {
            return null;
        }

        $owned = $recipe->food?->vendorMenus()->where('vendor_id', $vendorId)->exists() ?? false;

        return $owned ? $recipe : null;
    }

    private function indexedVendorCandidates(
        array $analysis,
        string $recipeType,
        int $targetServings,
        ?int $vendorId
    ): array {
        if (! $vendorId) {
            return [];
        }

        $terms = array_values(array_filter([
            $analysis['base']['label'] ?? null,
            $analysis['protein']['family'] ?? $analysis['protein']['label'] ?? null,
        ]));
        $foodIds = $this->searchIndexer->indexedFoodIds($terms, $vendorId, 12);
        if ($foodIds === []) {
            return [];
        }

        $recipes = Recipe::query()
            ->where('is_active', true)
            ->whereIn('food_id', $foodIds)
            ->whereHas('food.vendorMenus', fn ($query) => $query->where('vendor_id', $vendorId))
            ->with(['food', 'ingredients.ingredient.category'])
            ->get()
            ->keyBy('food_id');

        $candidates = [];
        foreach ($foodIds as $foodId) {
            $recipe = $recipes->get($foodId);
            if (! $recipe) {
                continue;
            }
            $draft = $this->fromExistingRecipe(
                $recipe,
                0.72,
                $targetServings,
                $recipeType,
                (string) $recipe->food?->name,
                MenuNameNormalizer::normalize((string) $recipe->food?->name)
            );
            $candidates[] = [
                'candidate_id' => 'recipe:'.$recipe->id,
                'name' => $recipe->food?->name ?? $recipe->name,
                'source' => 'vendor_recipe',
                'source_label' => 'สูตรที่ร้านเคยบันทึก',
                'confidence' => 0.72,
                'confidence_label' => 'ปานกลาง',
                'allergen_status' => 'unverified',
                'ingredients' => $draft['ingredients'],
                'warnings' => $draft['warnings'],
            ];
            if (count($candidates) === 4) {
                break;
            }
        }

        return $candidates;
    }

    private function profileIngredients(
        string $profileKey,
        array $profile,
        array $analysis,
        int $targetServings,
        ?int $vendorId
    ): array {
        $components = [];
        $completeRecipe = (bool) ($profile['complete_recipe'] ?? false);

        if (! $completeRecipe && $analysis['base'] !== null) {
            $components[] = $this->ruleComponent($analysis['base'], 'คำว่า “'.$analysis['base']['label'].'” ในชื่อเมนู');
        }

        $protein = $completeRecipe ? null : $this->profileProtein($profile, $analysis);
        if ($protein !== null) {
            $components[] = $this->ruleComponent($protein, 'คำว่า “'.$analysis['protein']['label'].'” ในชื่อเมนู');
        }

        foreach ($profile['components'] as $component) {
            $components[] = $this->component(
                $component['ingredient'],
                $component['quantity'],
                $component['unit'],
                'แม่แบบ'.$profile['label']
            );
        }

        if (! $completeRecipe && $analysis['has_fried_egg']) {
            $components[] = $this->component('Egg', 1, 'egg', 'คำว่า “ไข่ดาว” ในชื่อเมนู');
            $components[] = $this->component('Cooking Oil', 5, 'ml', 'น้ำมันที่ประมาณว่าสำหรับทอดไข่');
        }

        return $this->componentsToIngredients(
            $this->mergeComponents($components),
            $targetServings,
            $vendorId,
            0.82
        );
    }

    private function profileProtein(array $profile, array $analysis): ?array
    {
        $protein = $analysis['protein'];
        if ($protein === null) {
            return null;
        }

        if (($profile['prefer_minced_pork'] ?? false) && $protein['ingredient'] === 'Sliced Pork') {
            return [
                'ingredient' => 'Minced Pork',
                'quantity' => 100,
                'unit' => 'g',
                'label' => 'หมูสับ',
            ];
        }

        return $protein;
    }

    private function componentsToIngredients(
        array $components,
        int $targetServings,
        ?int $vendorId,
        float $confidence
    ): array {
        $ingredients = [];
        $warnings = [];
        foreach ($components as $component) {
            $ingredient = $this->findVisibleIngredient($component['ingredient'], $vendorId);
            if (! $ingredient) {
                $warnings[] = 'ไม่พบวัตถุดิบ “'.$component['ingredient'].'” ในฐานข้อมูล จึงยังไม่เพิ่มในร่าง';

                continue;
            }
            $ingredients[] = $this->ingredientPayload(
                $ingredient,
                round($component['quantity'] * $targetServings, 4),
                $component['unit'],
                0,
                $component['reason'],
                $confidence
            );
        }

        if ($ingredients === []) {
            $warnings[] = 'พบรูปแบบเมนู แต่ยังไม่มีวัตถุดิบที่ตรงกันในฐานข้อมูล';
        }

        return [$ingredients, $warnings];
    }

    private function analyzeName(string $normalizedName): array
    {
        $base = $this->firstMatchedRule($normalizedName, config('menu_ingredient_suggestions.base_rules', []));
        $protein = $this->firstMatchedRule($normalizedName, config('menu_ingredient_suggestions.protein_rules', []));
        $marketingTerms = [];
        foreach (config('menu_ingredient_suggestions.marketing_terms', []) as $term) {
            $normalizedTerm = $this->normalizeMenuName($term);
            if ($normalizedTerm !== '' && str_contains($normalizedName, $normalizedTerm)) {
                $marketingTerms[] = $term;
            }
        }

        return [
            'base' => $base,
            'protein' => $protein,
            'has_fried_egg' => str_contains($normalizedName, 'ไข่ดาว'),
            'marketing_terms' => $this->removeContainedTerms($marketingTerms),
        ];
    }

    private function firstMatchedRule(string $normalizedName, array $rules): ?array
    {
        foreach ($rules as $rule) {
            foreach ($rule['terms'] as $term) {
                if (str_contains($normalizedName, $this->normalizeMenuName($term))) {
                    return $rule;
                }
            }
        }

        return null;
    }

    private function directProfileKey(string $normalizedName): ?string
    {
        $matchedKey = null;
        $matchedLength = 0;
        foreach ($this->profiles() as $key => $profile) {
            foreach ($profile['aliases'] as $alias) {
                $normalizedAlias = $this->normalizeMenuName($alias);
                $aliasLength = mb_strlen($normalizedAlias, 'UTF-8');
                if ($normalizedAlias !== ''
                    && str_contains($normalizedName, $normalizedAlias)
                    && $aliasLength > $matchedLength) {
                    $matchedKey = $key;
                    $matchedLength = $aliasLength;
                }
            }
        }

        return $matchedKey;
    }

    private function detectedTerms(array $analysis, ?string $profileLabel = null): array
    {
        return array_values(array_filter(array_unique([
            $analysis['base']['label'] ?? null,
            $analysis['protein']['label'] ?? null,
            $analysis['has_fried_egg'] ? 'ไข่ดาว' : null,
            $profileLabel,
        ])));
    }

    private function response(
        string $menuName,
        string $normalizedName,
        string $decision,
        string $source,
        string $sourceLabel,
        float $confidence,
        string $recipeType,
        int $targetServings,
        array $ingredients,
        array $warnings = [],
        array $detectedTerms = [],
        array $ignoredTerms = [],
        array $similarMenus = [],
        array $semanticSignals = []
    ): array {
        return [
            'menu_name' => $menuName,
            'normalized_name' => $normalizedName,
            'decision' => $decision,
            'source' => $source,
            'source_label' => $sourceLabel,
            'confidence' => round($confidence, 4),
            'confidence_label' => $confidence >= 0.85 ? 'สูง' : ($confidence >= 0.70 ? 'ปานกลาง' : 'ต่ำ'),
            'recipe_type' => $recipeType,
            'yield_servings' => $targetServings,
            'allergen_status' => 'unverified',
            'detected_terms' => array_values($detectedTerms),
            'ignored_terms' => array_values($ignoredTerms),
            'semantic_signals' => array_values($semanticSignals),
            'ingredients' => $ingredients,
            'similar_menus' => $similarMenus,
            'warnings' => $this->standardWarnings($warnings),
        ];
    }

    private function standardWarnings(array $warnings = []): array
    {
        return array_values(array_unique(array_merge([
            'ปริมาณทั้งหมดเป็นค่าประมาณ ร้านค้าต้องตรวจสอบก่อนบันทึก',
            'ระบบยังไม่ยืนยันสารก่อภูมิแพ้จากวัตถุดิบหรือชื่อซอส กรุณาตรวจสอบฉลากและส่วนประกอบจริง',
        ], $warnings)));
    }

    private function ingredientPayload(
        Ingredient $ingredient,
        float $quantity,
        string $unit,
        float $lossPercent,
        string $reason,
        float $confidence
    ): array {
        return [
            'ingredient_id' => $ingredient->id,
            'id' => $ingredient->id,
            'name' => $ingredient->name,
            'name_th' => $ingredient->name_th,
            'display_name' => $ingredient->display_name,
            'category' => $ingredient->category?->name ?? 'อื่นๆ',
            'base_unit' => $ingredient->base_unit,
            'display_unit' => $ingredient->display_unit,
            'weight_per_unit' => (float) $ingredient->weight_per_unit,
            'density_g_per_ml' => $ingredient->density_g_per_ml,
            'nutrition_source' => $ingredient->nutrition_source ?? 'Manual',
            'quantity' => $quantity,
            'unit' => $unit,
            'loss_percent' => $lossPercent,
            'optional' => false,
            'suggestion_reason' => $reason,
            'confidence' => round($confidence, 4),
        ];
    }

    private function findVisibleIngredient(string $canonicalName, ?int $vendorId): ?Ingredient
    {
        return Ingredient::query()
            ->with('category')
            ->where('is_active', true)
            ->where('name', $canonicalName)
            ->where(function ($query) use ($vendorId) {
                $query->whereNull('vendor_id');
                if ($vendorId) {
                    $query->orWhere('vendor_id', $vendorId);
                }
            })
            ->orderByRaw('vendor_id IS NULL DESC')
            ->first();
    }

    private function profiles(): array
    {
        return $this->templateCatalog->approvedProfiles();
    }

    private function ruleComponent(array $rule, string $reason): array
    {
        return $this->component($rule['ingredient'], $rule['quantity'], $rule['unit'], $reason);
    }

    private function component(string $ingredient, float $quantity, string $unit, string $reason): array
    {
        return compact('ingredient', 'quantity', 'unit', 'reason');
    }

    private function mergeComponents(array $components): array
    {
        return collect($components)
            ->groupBy(fn ($row) => $row['ingredient'].'|'.$row['unit'])
            ->map(function (Collection $rows) {
                $first = $rows->first();
                $first['quantity'] = $rows->sum('quantity');
                $first['reason'] = $rows->pluck('reason')->unique()->implode(' และ ');

                return $first;
            })
            ->values()
            ->all();
    }

    private function normalizeMenuName(string $name): string
    {
        return MenuNameNormalizer::normalize($name);
    }

    private function removeContainedTerms(array $terms): array
    {
        usort($terms, fn ($left, $right) => mb_strlen($right) <=> mb_strlen($left));
        $result = [];
        foreach ($terms as $term) {
            if (! collect($result)->contains(fn ($kept) => str_contains($kept, $term))) {
                $result[] = $term;
            }
        }

        return $result;
    }

    private function similarity(string $left, string $right): float
    {
        if ($left === '' || $right === '') {
            return 0.0;
        }
        if ($left === $right) {
            return 1.0;
        }
        if (str_contains($left, $right) || str_contains($right, $left)) {
            return min(mb_strlen($left), mb_strlen($right)) / max(mb_strlen($left), mb_strlen($right));
        }

        similar_text($left, $right, $percent);

        return $percent / 100;
    }
}
