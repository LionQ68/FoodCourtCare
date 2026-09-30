<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\MenuResource;
use App\Models\Menu;
use App\Services\ApprovalNotificationService;
use App\Services\MenuService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class AdminMenuController extends Controller
{
    public function __construct(private MenuService $menuService) {}

    public function index(Request $request)
    {
        $query = Menu::query()
            ->with([
                'vendor', 'food.category', 'food.nutrition',
                'food.activeRecipe.ingredients.ingredient.category', 'tasteTags', 'allergens',
            ]);

        // Search by menu name or vendor name
        if ($request->filled('q')) {
            $search = $request->query('q');
            $query->where(function ($q) use ($search) {
                $q->whereHas('food', function ($foodQuery) use ($search) {
                    $foodQuery->where('name', 'like', '%'.$search.'%');
                })->orWhereHas('vendor', function ($vendorQuery) use ($search) {
                    $vendorQuery->where('name', 'like', '%'.$search.'%');
                });
            });
        }

        // Filters
        if ($request->filled('vendor_id')) {
            $query->where('vendor_id', $request->query('vendor_id'));
        }

        if ($request->filled('category_id')) {
            $query->whereHas('food', function ($q) use ($request) {
                $q->where('category_id', $request->query('category_id'));
            });
        }

        if ($request->filled('status') && $request->query('status') !== 'all') {
            $request->validate(['status' => [Rule::in(['pending', 'approved', 'rejected'])]]);
            $query->where('approval_status', $request->query('status'));
        }

        // Return paginated or list
        if ($request->query('all') === 'true') {
            return MenuResource::collection($query->latest()->get());
        }

        return MenuResource::collection($query->latest()->paginate(15));
    }

    public function show($id)
    {
        $menu = Menu::query()
            ->with([
                'vendor', 'food.category', 'food.nutrition',
                'food.activeRecipe.ingredients.ingredient.category', 'tasteTags', 'allergens',
            ])
            ->findOrFail($id);

        return new MenuResource($menu);
    }

    public function store(Request $request)
    {
        abort(403, 'Administrators may review menus but cannot create them.');
    }

    public function update(Request $request, $id)
    {
        abort(403, 'Administrators may review menus but cannot edit them.');
    }

    public function destroy($id)
    {
        abort(403, 'Administrators may review menus but cannot delete them.');
    }

    public function changeStatus(Request $request, $id)
    {
        $validated = $request->validate([
            'status' => ['required', Rule::in(['pending', 'approved', 'rejected'])],
        ]);

        $menu = DB::transaction(function () use ($validated, $id) {
            $menu = Menu::query()->lockForUpdate()->findOrFail($id);
            $previous = $menu->approval_status;
            $menu->approval_status = $validated['status'];
            if ($validated['status'] === 'approved' && $previous !== 'approved') {
                $menu->is_available = $menu->status === 'active';
            }
            $menu->save();
            if ($previous !== $validated['status']) {
                app(ApprovalNotificationService::class)->notify($menu, $validated['status']);
            }

            return $menu;
        });

        return new MenuResource($menu->load([
            'vendor', 'food.category', 'food.nutrition',
            'food.activeRecipe.ingredients.ingredient.category', 'tasteTags', 'allergens',
        ]));
    }
}
