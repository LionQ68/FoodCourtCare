<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\WarehouseResource;
use App\Models\Warehouse;
use Illuminate\Http\Request;

class WarehouseController extends Controller
{
    public function index()
    {
        return WarehouseResource::collection(Warehouse::query()->get());
    }

    public function show(int $id)
    {
        return new WarehouseResource(Warehouse::query()->findOrFail($id));
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'code' => 'required|string|max:100|unique:warehouses,code',
            'address' => 'nullable|string',
            'description' => 'nullable|string',
            'is_active' => 'nullable|boolean',
        ]);

        $warehouse = Warehouse::query()->create($validated);

        return new WarehouseResource($warehouse);
    }

    public function update(Request $request, int $id)
    {
        $warehouse = Warehouse::query()->findOrFail($id);

        $validated = $request->validate([
            'name' => 'sometimes|required|string|max:255',
            'code' => 'sometimes|required|string|max:100|unique:warehouses,code,'.$id,
            'address' => 'nullable|string',
            'description' => 'nullable|string',
            'is_active' => 'sometimes|required|boolean',
        ]);

        $warehouse->update($validated);

        return new WarehouseResource($warehouse);
    }

    public function destroy(int $id)
    {
        $warehouse = Warehouse::query()->findOrFail($id);
        $warehouse->delete();

        return response()->noContent();
    }
}
