<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\RecipePreviewRequest;
use App\Http\Resources\RecipeIngredientResource;
use App\Http\Resources\RecipeResource;
use App\Services\RecipeIngredientSuggestionService;
use App\Services\RecipeService;
use App\Services\RecipeSuggestionAnalyticsService;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class RecipeController extends Controller
{
    public function __construct(
        private RecipeService $recipeService,
        private RecipeIngredientSuggestionService $suggestionService,
        private RecipeSuggestionAnalyticsService $suggestionAnalytics
    ) {}

    public function index(Request $request)
    {
        $request->validate([
            'food_id' => 'required|exists:foods,id',
        ]);

        $recipes = $this->recipeService->getRecipesForFood(
            (int) $request->query('food_id'),
            $this->vendorId($request)
        );

        return RecipeResource::collection($recipes);
    }

    public function show(Request $request, int $id)
    {
        $recipe = $this->recipeService->find($id, $this->vendorId($request));

        return new RecipeResource($recipe);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'food_id' => 'required|exists:foods,id',
            'name' => 'required|string|max:150',
            'description' => 'nullable|string',
            'recipe_type' => ['sometimes', Rule::in(['per_serving', 'batch'])],
            'yield_servings' => 'sometimes|required_if:recipe_type,batch|integer|min:1',
            'cooked_batch_weight_g' => 'nullable|numeric|gt:0|prohibited_unless:recipe_type,batch',
            'version' => 'nullable|integer',
            'is_active' => 'nullable|boolean',
            'ingredients' => 'required|array|min:1',
            'ingredients.*.ingredient_id' => 'required|integer|distinct:strict|exists:ingredients,id',
            'ingredients.*.quantity' => 'required|numeric|min:0.01',
            'ingredients.*.unit' => 'required|string|max:50',
            'ingredients.*.loss_percent' => 'nullable|numeric|min:0|max:100',
            'ingredients.*.optional' => 'nullable|boolean',
            'ingredients.*.sort_order' => 'nullable|integer',
        ]);

        $recipe = $this->recipeService->create($validated, $this->vendorId($request));

        return new RecipeResource($recipe);
    }

    public function update(Request $request, int $id)
    {
        $validated = $request->validate([
            'name' => 'sometimes|required|string|max:150',
            'description' => 'nullable|string',
            'recipe_type' => ['sometimes', Rule::in(['per_serving', 'batch'])],
            'yield_servings' => 'sometimes|required_if:recipe_type,batch|integer|min:1',
            'cooked_batch_weight_g' => 'nullable|numeric|gt:0|prohibited_unless:recipe_type,batch',
            'version' => 'sometimes|required|integer',
            'is_active' => 'sometimes|required|boolean',
            'ingredients' => 'sometimes|array|min:1',
            'ingredients.*.ingredient_id' => 'required|integer|distinct:strict|exists:ingredients,id',
            'ingredients.*.quantity' => 'required|numeric|min:0.01',
            'ingredients.*.unit' => 'required|string|max:50',
            'ingredients.*.loss_percent' => 'nullable|numeric|min:0|max:100',
            'ingredients.*.optional' => 'nullable|boolean',
            'ingredients.*.sort_order' => 'nullable|integer',
        ]);

        $recipe = $this->recipeService->update($id, $validated, $this->vendorId($request));

        return new RecipeResource($recipe);
    }

    public function destroy(Request $request, int $id)
    {
        $this->recipeService->delete($id, $this->vendorId($request));

        return response()->noContent();
    }

    /**
     * Get ingredients inside a specific recipe.
     */
    public function getIngredients(Request $request, int $id)
    {
        $recipe = $this->recipeService->find($id, $this->vendorId($request));

        return RecipeIngredientResource::collection($recipe->ingredients);
    }

    /**
     * Clone an existing recipe to create a new version.
     */
    public function clone(Request $request, int $id)
    {
        $validated = $request->validate([
            'description' => 'nullable|string',
        ]);

        $recipe = $this->recipeService->cloneRecipe(
            $id,
            $validated['description'] ?? null,
            $this->vendorId($request)
        );

        return new RecipeResource($recipe);
    }

    /**
     * Preview recipe nutrition based on list of draft ingredients.
     */
    public function previewNutrition(RecipePreviewRequest $request)
    {
        $validated = $request->validated();
        $usesRecipeContext = array_key_exists('recipe_type', $validated)
            || array_key_exists('yield_servings', $validated)
            || array_key_exists('cooked_batch_weight_g', $validated);
        $yieldServings = $usesRecipeContext
            ? (int) ($validated['yield_servings'] ?? 1)
            : (int) ($validated['servings'] ?? 1);
        $preview = $this->recipeService->preview(
            $validated['ingredients'],
            $yieldServings,
            $this->vendorId($request),
            isset($validated['cooked_batch_weight_g'])
                ? (float) $validated['cooked_batch_weight_g']
                : null,
            $usesRecipeContext
                ? ($validated['recipe_type'] ?? 'per_serving')
                : null
        );

        return response()->json([
            'success' => true,
            'data' => $preview,
        ]);
    }

    /**
     * Build a reviewable ingredient draft from a menu name without saving it.
     */
    public function suggestIngredients(Request $request)
    {
        $validated = $request->validate([
            'menu_name' => ['required', 'string', 'max:150'],
            'recipe_type' => ['sometimes', Rule::in(['per_serving', 'batch'])],
            'yield_servings' => ['required_if:recipe_type,batch', 'integer', 'min:1'],
            'servings' => ['prohibited'],
        ]);
        $recipeType = $validated['recipe_type'] ?? 'per_serving';
        $yieldServings = $recipeType === 'batch'
            ? (int) ($validated['yield_servings'] ?? 1)
            : 1;

        $vendorId = $this->vendorId($request);
        $result = $this->suggestionService->suggest(
            $validated['menu_name'],
            $vendorId,
            $recipeType,
            $yieldServings
        );
        if ($vendorId !== null) {
            $result['suggestion_session_id'] = $this->suggestionAnalytics->recordSuggestion(
                $vendorId,
                $validated['menu_name'],
                $result
            );
        }

        return response()->json([
            'success' => true,
            'data' => $result,
        ]);
    }

    public function suggestionFeedback(Request $request)
    {
        $validated = $request->validate([
            'session_id' => ['required', 'uuid'],
            'event_type' => ['required', Rule::in(['candidate_selected', 'no_similar'])],
            'candidate_key' => [
                'nullable',
                'required_if:event_type,candidate_selected',
                'string',
                'max:191',
                'regex:/^(template|recipe):[A-Za-z0-9_-]+$/',
            ],
        ]);
        $vendorId = $this->vendorId($request);
        abort_unless($vendorId !== null, 403);
        $this->suggestionAnalytics->recordFeedback(
            $vendorId,
            $validated['session_id'],
            $validated['event_type'],
            $validated['candidate_key'] ?? null
        );

        return response()->noContent();
    }

    private function vendorId(Request $request): ?int
    {
        if (! $request->is('api/vendor/*')) {
            return null;
        }

        $vendor = $request->user()?->vendors()->first();
        abort_unless($vendor, 403, 'Vendor profile is required.');

        return $vendor->id;
    }
}
