<?php

namespace Database\Seeders;

use App\Models\Food;
use App\Models\RecipeTemplate;
use App\Services\RecipeTemplateCatalogService;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class ExistingMenuRecipeTemplateSeeder extends Seeder
{
    private const REVIEW_NOTE = 'สร้างอัตโนมัติจากสูตรเมนูที่มีอยู่ในระบบ';

    public function run(): void
    {
        $foods = Food::query()
            ->whereHas('vendorMenus')
            ->whereHas('activeRecipe.ingredients')
            ->with([
                'category:id,name',
                'activeRecipe.ingredients.ingredient',
            ])
            ->orderBy('id')
            ->get();

        $created = 0;

        foreach ($foods as $food) {
            $recipe = $food->activeRecipe;
            if (! $recipe) {
                continue;
            }

            $key = RecipeTemplateCatalogService::CATALOG_MENU_PREFIX.substr(
                hash('sha256', mb_strtolower(trim($food->name), 'UTF-8')),
                0,
                16
            );

            // Respect administrator revisions and archived templates on repeated runs.
            if (RecipeTemplate::withTrashed()->where('key', $key)->exists()) {
                continue;
            }

            $ingredients = $recipe->ingredients
                ->filter(fn ($row) => $row->ingredient?->is_active && $row->ingredient->vendor_id === null)
                ->groupBy('ingredient_id')
                ->map(function ($rows) use ($recipe): array {
                    $first = $rows->first();
                    $servings = $recipe->recipe_type === 'batch'
                        ? max(1, (int) $recipe->yield_servings)
                        : 1;

                    return [
                        'ingredient_id' => $first->ingredient_id,
                        'quantity' => round((float) $rows->sum('quantity') / $servings, 4),
                        'unit' => $first->unit,
                    ];
                })
                ->filter(fn (array $row) => $row['quantity'] > 0)
                ->values();

            if ($ingredients->isEmpty()) {
                continue;
            }

            DB::transaction(function () use ($food, $key, $ingredients): void {
                $template = RecipeTemplate::query()->create([
                    'key' => $key,
                    'label' => $food->name,
                    'menu_group' => $this->menuGroup($food->category?->name),
                    'name_pattern' => $food->name,
                    'aliases' => $this->aliases($food->name),
                    'semantic_tags' => $this->semanticTags($food->name),
                    'prefer_minced_pork' => false,
                    'version' => 1,
                    'status' => 'approved',
                    'is_active' => true,
                    'reviewed_at' => now(),
                    'review_note' => self::REVIEW_NOTE,
                ]);

                foreach ($ingredients as $sortOrder => $ingredient) {
                    $template->ingredients()->create([
                        ...$ingredient,
                        'sort_order' => $sortOrder,
                    ]);
                }
            });

            $created++;
        }

        app(RecipeTemplateCatalogService::class)->forgetCache();
        $this->command?->info("Recipe templates created from existing menus: {$created}");
    }

    private function menuGroup(?string $category): string
    {
        return match ($category) {
            'อาหารตามสั่ง' => 'made_to_order',
            'ข้าวราดแกง' => 'curry_rice',
            default => 'other',
        };
    }

    private function aliases(string $name): array
    {
        $withoutParentheses = trim((string) preg_replace('/\s*[\(（][^\)）]*[\)）]\s*/u', ' ', $name));

        return array_values(array_unique(array_filter([
            trim($name),
            $withoutParentheses,
        ])));
    }

    private function semanticTags(string $name): array
    {
        $tags = [];
        if ($this->containsAny($name, ['พริก', 'ต้มยำ', 'น้ำตก', 'แกง', 'น้ำพริก'])) {
            $tags[] = 'spicy';
        }
        if ($this->containsAny($name, ['ทอด', 'กรอบ', 'เฟรนช์ฟรายส์'])) {
            $tags[] = 'crispy';
        }
        if (str_contains($name, 'ย่าง')) {
            $tags[] = 'smoky';
        }
        if ($this->containsAny($name, ['แกง', 'ข้าวซอย', 'ก๋วยเตี๋ยว', 'ผัดไทย', 'ขนมจีน', 'น้ำพริก'])) {
            $tags[] = 'traditional';
        }

        return $tags;
    }

    private function containsAny(string $name, array $terms): bool
    {
        foreach ($terms as $term) {
            if (str_contains($name, $term)) {
                return true;
            }
        }

        return false;
    }
}
