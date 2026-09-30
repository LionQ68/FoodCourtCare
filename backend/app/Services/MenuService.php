<?php

namespace App\Services;

use App\Models\Food;
use App\Models\Menu;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Throwable;

class MenuService
{
    public function __construct(
        private RecipeService $recipeService,
        private RecipeSuggestionLearningService $suggestionLearningService
    ) {}

    public function create(array $data): Menu
    {
        $uploadedPath = $this->storeUploadedImage($data['image'] ?? null);
        if ($uploadedPath !== null) {
            $data['image'] = $uploadedPath;
        }

        try {
            return DB::transaction(function () use ($data) {
                $tasteIds = $data['taste_tag_ids'] ?? [];
                $allergenIds = $data['allergen_ids'] ?? [];
                $ingredients = $data['ingredients'];
                $suggestionContext = $data['suggestion_context'] ?? null;

                // A new vendor menu receives its own Food. Existing Food records are
                // never replaced when the menu is later edited.
                $food = Food::query()->create([
                    'category_id' => $data['category_id'] ?? null,
                    'name' => $data['name'],
                    'slug' => Str::slug($data['name']).'-'.Str::lower(Str::random(8)),
                    'description' => $data['description'] ?? null,
                    'default_image' => $data['image'] ?? null,
                ]);

                $food->tasteTags()->sync($tasteIds);
                $food->allergens()->sync($allergenIds);

                $menu = Menu::query()->create([
                    'vendor_id' => $data['vendor_id'],
                    'food_id' => $food->id,
                    'price' => $data['price'],
                    'cook_time_minutes' => $data['cook_time_minutes'],
                    'is_available' => $data['is_available'] ?? true,
                    'approval_status' => 'pending',
                    'is_recommended' => $data['is_recommended'] ?? false,
                    'image' => $data['image'] ?? null,
                    'special_note' => $data['special_note'] ?? null,
                ]);

                $recipe = $this->recipeService->create([
                    'food_id' => $food->id,
                    'name' => 'Recipe: '.$food->name,
                    'description' => 'Created from the vendor menu recipe builder',
                    'recipe_type' => $data['recipe_type'] ?? 'per_serving',
                    'yield_servings' => $data['yield_servings'] ?? 1,
                    'cooked_batch_weight_g' => $data['cooked_batch_weight_g'] ?? null,
                    'is_active' => true,
                    'ingredients' => $ingredients,
                ], (int) $data['vendor_id']);

                if (is_array($suggestionContext)) {
                    $this->suggestionLearningService->recordSelection(
                        (int) $data['vendor_id'],
                        $food->name,
                        $suggestionContext,
                        (int) $recipe->id
                    );
                }

                app(ApprovalNotificationService::class)->notify($menu, 'pending', true);

                return $this->loadMenu($menu);
            });
        } catch (Throwable $error) {
            if ($uploadedPath !== null) {
                Storage::disk('public')->delete($uploadedPath);
            }
            throw $error;
        }
    }

    public function update(Menu $menu, array $data): Menu
    {
        $oldImage = $menu->image;
        $uploadedPath = $this->storeUploadedImage($data['image'] ?? null);
        if ($uploadedPath !== null) {
            $data['image'] = $uploadedPath;
        }

        try {
            $updated = DB::transaction(function () use ($menu, $data) {
                $tasteIds = $data['taste_tag_ids'] ?? null;
                $allergenIds = $data['allergen_ids'] ?? null;
                $ingredients = $data['ingredients'] ?? null;
                $suggestionContext = $data['suggestion_context'] ?? null;
                $savedRecipe = null;

                $menu->update(array_intersect_key($data, array_flip([
                    'price', 'cook_time_minutes', 'is_available', 'is_recommended', 'image', 'special_note',
                ])));

                // Keep and update this menu's existing Food record.
                $food = $menu->food()->lockForUpdate()->firstOrFail();
                $foodData = array_intersect_key($data, array_flip([
                    'category_id', 'name', 'description',
                ]));
                if (isset($data['name'])) {
                    $foodData['slug'] = Str::slug($data['name']).'-'.$food->id;
                }
                if ($foodData !== []) {
                    $food->update($foodData);
                }

                if ($tasteIds !== null) {
                    $food->tasteTags()->sync($tasteIds);
                }
                if ($allergenIds !== null) {
                    $food->allergens()->sync($allergenIds);
                }

                $hasRecipeContext = array_key_exists('recipe_type', $data)
                    || array_key_exists('yield_servings', $data)
                    || array_key_exists('cooked_batch_weight_g', $data);

                if ($ingredients !== null || $hasRecipeContext) {
                    $activeRecipe = $food->activeRecipe;
                    if ($activeRecipe) {
                        $recipeData = [
                            'name' => 'Recipe: '.$food->name,
                        ];
                        foreach (['recipe_type', 'yield_servings', 'cooked_batch_weight_g'] as $field) {
                            if (array_key_exists($field, $data)) {
                                $recipeData[$field] = $data[$field];
                            }
                        }
                        if ($ingredients !== null) {
                            $recipeData['ingredients'] = $ingredients;
                        }
                        $savedRecipe = $this->recipeService->update(
                            $activeRecipe->id,
                            $recipeData,
                            (int) $menu->vendor_id
                        );
                    } else {
                        if ($ingredients === null) {
                            return $this->loadMenu($menu);
                        }
                        $savedRecipe = $this->recipeService->create([
                            'food_id' => $food->id,
                            'name' => 'Recipe: '.$food->name,
                            'description' => 'Created from the vendor menu recipe builder',
                            'recipe_type' => $data['recipe_type'] ?? 'per_serving',
                            'yield_servings' => $data['yield_servings'] ?? 1,
                            'cooked_batch_weight_g' => $data['cooked_batch_weight_g'] ?? null,
                            'is_active' => true,
                            'ingredients' => $ingredients,
                        ], (int) $menu->vendor_id);
                    }
                }

                if (is_array($suggestionContext) && $savedRecipe) {
                    $this->suggestionLearningService->recordSelection(
                        (int) $menu->vendor_id,
                        $food->name,
                        $suggestionContext,
                        (int) $savedRecipe->id
                    );
                }

                return $this->loadMenu($menu);
            });
        } catch (Throwable $error) {
            if ($uploadedPath !== null) {
                Storage::disk('public')->delete($uploadedPath);
            }
            throw $error;
        }

        if (array_key_exists('image', $data)
            && $oldImage
            && $oldImage !== $updated->image
            && ! Str::startsWith($oldImage, ['http://', 'https://', 'assets/'])) {
            Storage::disk('public')->delete($oldImage);
        }

        return $updated;
    }

    private function storeUploadedImage(mixed $image): ?string
    {
        return $image instanceof UploadedFile
            ? $image->store('menus', 'public')
            : null;
    }

    private function loadMenu(Menu $menu): Menu
    {
        return $menu->refresh()->load([
            'vendor',
            'food.category',
            'food.nutrition',
            'food.activeRecipe.ingredients.ingredient.category',
            'tasteTags',
            'allergens',
        ]);
    }
}
