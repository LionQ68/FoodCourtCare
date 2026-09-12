<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\SupplierResource;
use App\Models\Supplier;
use Illuminate\Http\Request;

class SupplierController extends Controller
{
    public function index()
    {
        return SupplierResource::collection(Supplier::query()->get());
    }

    public function show(int $id)
    {
        return new SupplierResource(Supplier::query()->findOrFail($id));
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'contact_person' => 'nullable|string|max:255',
            'phone' => 'nullable|string|max:20',
            'email' => 'nullable|email|max:255',
            'address' => 'nullable|string',
            'tax_id' => 'nullable|string|max:50',
            'notes' => 'nullable|string',
            'is_active' => 'nullable|boolean',
        ]);

        $supplier = Supplier::query()->create($validated);

        return new SupplierResource($supplier);
    }

    public function update(Request $request, int $id)
    {
        $supplier = Supplier::query()->findOrFail($id);

        $validated = $request->validate([
            'name' => 'sometimes|required|string|max:255',
            'contact_person' => 'nullable|string|max:255',
            'phone' => 'nullable|string|max:20',
            'email' => 'nullable|email|max:255',
            'address' => 'nullable|string',
            'tax_id' => 'nullable|string|max:50',
            'notes' => 'nullable|string',
            'is_active' => 'sometimes|required|boolean',
        ]);

        $supplier->update($validated);

        return new SupplierResource($supplier);
    }

    public function destroy(int $id)
    {
        $supplier = Supplier::query()->findOrFail($id);
        $supplier->delete();

        return response()->noContent();
    }
}
