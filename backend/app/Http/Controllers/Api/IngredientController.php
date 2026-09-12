<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\IngredientStoreRequest;
use App\Http\Requests\IngredientUpdateRequest;
use App\Http\Resources\IngredientResource;
use App\Models\IngredientCategory;
use App\Services\IngredientService;
use Illuminate\Http\Request;
use Throwable;

class IngredientController extends Controller
{
    public function __construct(private IngredientService $ingredientService) {}

    public function index(Request $request)
    {
        $filters = $request->validate([
            'search' => ['nullable', 'string', 'max:150'],
            'category_id' => ['nullable', 'integer', 'exists:ingredient_categories,id'],
            'sort_by' => ['nullable', 'in:name,category,is_active'],
            'sort_dir' => ['nullable', 'in:asc,desc'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        if ($this->isAdminRoute($request)) {
            return IngredientResource::collection(
                $this->ingredientService->getPaginatedGlobal($filters)
            );
        }

        $vendor = $request->user()?->vendors()->first();
        if (! $vendor) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }

        $ingredients = $this->ingredientService->getPaginatedForVendor($vendor->id, $filters);

        return IngredientResource::collection($ingredients);
    }

    public function search(Request $request)
    {
        $vendor = $request->user()?->vendors()->first();
        $vendorId = $vendor ? $vendor->id : null;
        $validated = $request->validate([
            'q' => ['nullable', 'string', 'max:150'],
        ]);
        $query = trim($validated['q'] ?? '');

        $ingredients = $this->ingredientService->search($query, $vendorId);

        return IngredientResource::collection($ingredients);
    }

    public function lookup(Request $request)
    {
        $validated = $request->validate([
            'name' => ['nullable', 'string', 'max:150'],
        ]);
        $ingredient = $this->ingredientService->lookupGlobal($validated['name'] ?? '');

        return $ingredient
            ? new IngredientResource($ingredient)
            : response()->json(['data' => null]);
    }

    public function categories()
    {
        $categories = IngredientCategory::orderBy('name')->get();

        return response()->json($categories);
    }

    public function show(Request $request, int $id)
    {
        if ($this->isAdminRoute($request)) {
            $ingredient = $this->ingredientService->findGlobal($id);
        } else {
            $vendor = $request->user()?->vendors()->first();
            if (! $vendor) {
                return response()->json(['message' => 'Unauthorized'], 403);
            }
            $ingredient = $this->ingredientService->findVisibleToVendor($vendor->id, $id);
        }

        return new IngredientResource($ingredient);
    }

    public function store(IngredientStoreRequest $request)
    {
        $validated = $request->validated();

        if ($this->isAdminRoute($request)) {
            return new IngredientResource(
                $this->ingredientService->createGlobal($validated)
            );
        }

        $vendor = $request->user()?->vendors()->first();
        if (! $vendor) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }

        $ingredient = $this->ingredientService->createForVendor($vendor->id, $validated);

        return new IngredientResource($ingredient);
    }

    public function update(IngredientUpdateRequest $request, int $id)
    {
        $validated = $request->validated();

        if ($this->isAdminRoute($request)) {
            try {
                return new IngredientResource(
                    $this->ingredientService->updateGlobal($id, $validated)
                );
            } catch (Throwable $error) {
                return response()->json(['message' => $error->getMessage()], 422);
            }
        }

        $vendor = $request->user()?->vendors()->first();
        if (! $vendor) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }

        try {
            $ingredient = $this->ingredientService->updateForVendor($vendor->id, $id, $validated);

            return new IngredientResource($ingredient);
        } catch (Throwable $error) {
            return response()->json(['message' => $error->getMessage()], 422);
        }
    }

    public function destroy(Request $request, int $id)
    {
        if ($this->isAdminRoute($request)) {
            try {
                $this->ingredientService->deleteGlobal($id);

                return response()->json(null, 204);
            } catch (Throwable $error) {
                return response()->json(['message' => $error->getMessage()], 422);
            }
        }

        $vendor = $request->user()?->vendors()->first();
        if (! $vendor) {
            return response()->json(['message' => 'Unauthorized'], 403);
        }

        try {
            $this->ingredientService->deleteForVendor($vendor->id, $id);

            return response()->json(null, 204);
        } catch (Throwable $error) {
            return response()->json(['message' => $error->getMessage()], 422);
        }
    }

    private function isAdminRoute(Request $request): bool
    {
        return $request->is('api/admin/*');
    }
}
