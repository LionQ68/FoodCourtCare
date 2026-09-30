<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\MenuNameAlias;
use App\Models\RecipeTemplate;
use App\Services\RecipeSuggestionAnalyticsService;
use App\Services\RecipeTemplateCatalogService;
use App\Support\MenuNameNormalizer;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class RecipeSuggestionAdminController extends Controller
{
    public function __construct(
        private RecipeSuggestionAnalyticsService $analyticsService,
        private RecipeTemplateCatalogService $templateCatalog
    ) {}

    public function analytics(Request $request)
    {
        $validated = $request->validate(['days' => ['sometimes', 'integer', Rule::in([7, 30, 90])]]);

        return response()->json(['success' => true, 'data' => $this->analyticsService->summary((int) ($validated['days'] ?? 30))]);
    }

    public function templates(Request $request)
    {
        $templates = RecipeTemplate::query()
            ->with(['ingredients.ingredient', 'reviewer:id,name'])
            ->when($request->query('status'), fn ($query, $status) => $query->where('status', $status))
            ->orderBy('key')
            ->orderByDesc('version')
            ->get();

        return response()->json(['success' => true, 'data' => $templates]);
    }

    public function storeTemplate(Request $request)
    {
        $data = $this->validateTemplate($request, true);
        $template = DB::transaction(function () use ($data, $request) {
            $version = ((int) RecipeTemplate::withTrashed()->where('key', $data['key'])->max('version')) + 1;
            $template = RecipeTemplate::query()->create([
                ...$this->templateAttributes($data),
                'version' => max(1, $version),
                'status' => 'draft',
                'is_active' => false,
                'created_by' => $request->user()->id,
            ]);
            $this->replaceTemplateIngredients($template, $data['ingredients']);

            return $template;
        });

        return response()->json(['success' => true, 'data' => $template->load('ingredients.ingredient')], 201);
    }

    public function reviseTemplate(Request $request, RecipeTemplate $template)
    {
        $data = $this->validateTemplate($request, false);
        $revision = DB::transaction(function () use ($data, $request, $template) {
            $template->load('ingredients');
            $merged = array_merge($template->only([
                'key', 'label', 'menu_group', 'name_pattern', 'aliases', 'semantic_tags', 'prefer_minced_pork',
            ]), $data);
            $version = ((int) RecipeTemplate::withTrashed()->where('key', $merged['key'])->max('version')) + 1;
            $revision = RecipeTemplate::query()->create([
                ...$this->templateAttributes($merged),
                'version' => $version,
                'status' => 'draft',
                'is_active' => false,
                'created_by' => $request->user()->id,
            ]);
            $ingredients = $data['ingredients'] ?? $template->ingredients->map(fn ($row) => [
                'ingredient_id' => $row->ingredient_id,
                'quantity' => (float) $row->quantity,
                'unit' => $row->unit,
            ])->all();
            $this->replaceTemplateIngredients($revision, $ingredients);

            return $revision;
        });

        return response()->json(['success' => true, 'data' => $revision->load('ingredients.ingredient')]);
    }

    public function approveTemplate(Request $request, RecipeTemplate $template)
    {
        $data = $request->validate(['review_note' => ['nullable', 'string', 'max:1000']]);
        abort_if($template->ingredients()->count() === 0 && ! array_key_exists($template->key, config('menu_ingredient_suggestions.profiles', [])), 422, 'Template must contain ingredients.');
        DB::transaction(function () use ($data, $request, $template) {
            RecipeTemplate::query()->where('key', $template->key)->whereKeyNot($template->id)->update(['is_active' => false]);
            $template->update([
                'status' => 'approved',
                'is_active' => true,
                'reviewed_by' => $request->user()->id,
                'reviewed_at' => now(),
                'review_note' => $data['review_note'] ?? null,
            ]);
        });
        $this->templateCatalog->forgetCache();

        return response()->json(['success' => true, 'data' => $template->fresh(['ingredients.ingredient', 'reviewer:id,name'])]);
    }

    public function archiveTemplate(RecipeTemplate $template)
    {
        $template->update(['status' => 'archived', 'is_active' => false]);
        $template->delete();
        $this->templateCatalog->forgetCache();

        return response()->noContent();
    }

    public function aliases(Request $request)
    {
        $aliases = MenuNameAlias::query()
            ->when($request->query('status'), fn ($query, $status) => $query->where('status', $status))
            ->orderBy('alias')
            ->orderByDesc('version')
            ->get();

        return response()->json(['success' => true, 'data' => $aliases]);
    }

    public function storeAlias(Request $request)
    {
        $data = $this->validateAlias($request, true);
        $version = ((int) MenuNameAlias::query()->where('alias', $data['alias'])->max('version')) + 1;
        $alias = MenuNameAlias::query()->create([
            ...$data,
            'version' => max(1, $version),
            'status' => 'draft',
            'is_active' => false,
            'created_by' => $request->user()->id,
        ]);

        return response()->json(['success' => true, 'data' => $alias], 201);
    }

    public function reviseAlias(Request $request, MenuNameAlias $alias)
    {
        $data = array_merge($alias->only(['canonical_term', 'alias', 'term_type']), $this->validateAlias($request, false));
        $version = ((int) MenuNameAlias::query()->where('alias', $data['alias'])->max('version')) + 1;
        $revision = MenuNameAlias::query()->create([
            ...$data,
            'version' => $version,
            'status' => 'draft',
            'is_active' => false,
            'created_by' => $request->user()->id,
        ]);

        return response()->json(['success' => true, 'data' => $revision]);
    }

    public function approveAlias(Request $request, MenuNameAlias $alias)
    {
        $data = $request->validate(['review_note' => ['nullable', 'string', 'max:1000']]);
        DB::transaction(function () use ($data, $request, $alias) {
            MenuNameAlias::query()->where('alias', $alias->alias)->whereKeyNot($alias->id)->update(['is_active' => false]);
            $alias->update([
                'status' => 'approved',
                'is_active' => true,
                'reviewed_by' => $request->user()->id,
                'reviewed_at' => now(),
                'review_note' => $data['review_note'] ?? null,
            ]);
        });
        MenuNameNormalizer::clearAliasCache();

        return response()->json(['success' => true, 'data' => $alias->fresh()]);
    }

    public function archiveAlias(MenuNameAlias $alias)
    {
        $alias->update(['status' => 'archived', 'is_active' => false]);
        MenuNameNormalizer::clearAliasCache();

        return response()->noContent();
    }

    private function validateTemplate(Request $request, bool $creating): array
    {
        return $request->validate([
            'key' => [$creating ? 'required' : 'sometimes', 'string', 'max:100', 'regex:/^[a-z0-9_-]+$/'],
            'label' => [$creating ? 'required' : 'sometimes', 'string', 'max:150'],
            'menu_group' => ['sometimes', 'nullable', Rule::in(['made_to_order', 'curry_rice', 'other'])],
            'name_pattern' => [$creating ? 'required' : 'sometimes', 'string', 'max:255'],
            'aliases' => [$creating ? 'required' : 'sometimes', 'array', 'min:1'],
            'aliases.*' => ['required', 'string', 'max:150', 'distinct'],
            'semantic_tags' => ['sometimes', 'array'],
            'semantic_tags.*' => ['string', Rule::in(array_keys(config('menu_ingredient_suggestions.semantic_concepts', [])))],
            'prefer_minced_pork' => ['sometimes', 'boolean'],
            'ingredients' => [$creating ? 'required' : 'sometimes', 'array', 'min:1'],
            'ingredients.*.ingredient_id' => ['required', 'integer', 'distinct:strict', 'exists:ingredients,id'],
            'ingredients.*.quantity' => ['required', 'numeric', 'gt:0'],
            'ingredients.*.unit' => ['required', 'string', 'max:50'],
        ]);
    }

    private function validateAlias(Request $request, bool $creating): array
    {
        return $request->validate([
            'canonical_term' => [$creating ? 'required' : 'sometimes', 'string', 'max:150'],
            'alias' => [$creating ? 'required' : 'sometimes', 'string', 'max:150'],
            'term_type' => ['sometimes', Rule::in(['spelling', 'regional', 'colloquial', 'marketing'])],
        ]);
    }

    private function templateAttributes(array $data): array
    {
        return [
            'key' => $data['key'],
            'label' => $data['label'],
            'menu_group' => $data['menu_group'] ?? null,
            'name_pattern' => $data['name_pattern'],
            'aliases' => array_values($data['aliases']),
            'semantic_tags' => array_values($data['semantic_tags'] ?? []),
            'prefer_minced_pork' => (bool) ($data['prefer_minced_pork'] ?? false),
        ];
    }

    private function replaceTemplateIngredients(RecipeTemplate $template, array $ingredients): void
    {
        $template->ingredients()->delete();
        foreach (array_values($ingredients) as $sortOrder => $ingredient) {
            $template->ingredients()->create([
                'ingredient_id' => $ingredient['ingredient_id'],
                'quantity' => $ingredient['quantity'],
                'unit' => $ingredient['unit'],
                'sort_order' => $sortOrder,
            ]);
        }
    }
}
