<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\VendorMenuOptionGroupResource;
use App\Http\Resources\VendorMenuOptionResource;
use App\Models\VendorMenuOption;
use App\Models\VendorMenuOptionGroup;
use App\Services\VendorMenuOptionService;
use Illuminate\Http\Request;

class VendorMenuOptionController extends Controller
{
    public function __construct(private VendorMenuOptionService $optionService) {}

    /**
     * Public endpoint to get options for a vendor menu.
     */
    public function getOptions(int $id)
    {
        $groups = $this->optionService->getOptionsForMenu($id);

        return response()->json([
            'groups' => VendorMenuOptionGroupResource::collection($groups->load('options')),
        ]);
    }

    /**
     * Vendor/Admin CRUD: list option groups
     */
    public function indexGroups(Request $request)
    {
        $query = VendorMenuOptionGroup::query()->with('options');
        if ($request->has('vendor_menu_id')) {
            $query->where('vendor_menu_id', $request->query('vendor_menu_id'));
        }

        return VendorMenuOptionGroupResource::collection($query->orderBy('sort_order')->get());
    }

    /**
     * Vendor/Admin CRUD: store option group
     */
    public function storeGroup(Request $request)
    {
        $validated = $request->validate([
            'vendor_menu_id' => 'required|exists:vendor_menus,id',
            'name' => 'required|string|max:255',
            'selection_type' => 'required|in:single,multiple',
            'minimum' => 'required|integer|min:0',
            'maximum' => 'required|integer|min:1',
            'sort_order' => 'nullable|integer',
        ]);

        $group = VendorMenuOptionGroup::query()->create($validated);

        return new VendorMenuOptionGroupResource($group->load('options'));
    }

    /**
     * Vendor/Admin CRUD: update option group
     */
    public function updateGroup(Request $request, int $id)
    {
        $group = VendorMenuOptionGroup::query()->findOrFail($id);

        $validated = $request->validate([
            'name' => 'sometimes|required|string|max:255',
            'selection_type' => 'sometimes|required|in:single,multiple',
            'minimum' => 'sometimes|required|integer|min:0',
            'maximum' => 'sometimes|required|integer|min:1',
            'sort_order' => 'nullable|integer',
        ]);

        $group->update($validated);

        return new VendorMenuOptionGroupResource($group->load('options'));
    }

    /**
     * Vendor/Admin CRUD: delete option group
     */
    public function destroyGroup(int $id)
    {
        $group = VendorMenuOptionGroup::query()->findOrFail($id);
        $group->delete();

        return response()->noContent();
    }

    /**
     * Vendor/Admin CRUD: store option
     */
    public function storeOption(Request $request)
    {
        $validated = $request->validate([
            'option_group_id' => 'required|exists:vendor_menu_option_groups,id',
            'name' => 'required|string|max:255',
            'price_adjustment' => 'required|numeric|min:0',
            'is_default' => 'nullable|boolean',
            'sort_order' => 'nullable|integer',
        ]);

        $option = VendorMenuOption::query()->create($validated);

        return new VendorMenuOptionResource($option);
    }

    /**
     * Vendor/Admin CRUD: update option
     */
    public function updateOption(Request $request, int $id)
    {
        $option = VendorMenuOption::query()->findOrFail($id);

        $validated = $request->validate([
            'name' => 'sometimes|required|string|max:255',
            'price_adjustment' => 'sometimes|required|numeric|min:0',
            'is_default' => 'sometimes|required|boolean',
            'sort_order' => 'nullable|integer',
        ]);

        $option->update($validated);

        return new VendorMenuOptionResource($option);
    }

    /**
     * Vendor/Admin CRUD: delete option
     */
    public function destroyOption(int $id)
    {
        $option = VendorMenuOption::query()->findOrFail($id);
        $option->delete();

        return response()->noContent();
    }
}
