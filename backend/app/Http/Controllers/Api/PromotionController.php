<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Promotion;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class PromotionController extends Controller
{
    public function index()
    {
        $promotions = Promotion::query()
            ->orderBy('priority', 'desc')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $promotions,
        ]);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'type' => ['required', Rule::in(['percentage', 'fixed', 'free_item'])],
            'minimum_spend' => 'required|numeric|min:0',
            'discount_value' => 'required|numeric|min:0',
            'maximum_discount' => 'nullable|numeric|min:0',
            'start_at' => 'nullable|date',
            'end_at' => 'nullable|date|after_or_equal:start_at',
            'is_active' => 'boolean',
            'priority' => 'integer',
            'stackable' => 'boolean',
        ]);

        $promotion = Promotion::create($validated);

        return response()->json([
            'success' => true,
            'data' => $promotion,
        ], 201);
    }

    public function show(Promotion $promotion)
    {
        return response()->json([
            'success' => true,
            'data' => $promotion,
        ]);
    }

    public function update(Request $request, Promotion $promotion)
    {
        $validated = $request->validate([
            'name' => 'sometimes|string|max:255',
            'type' => ['sometimes', Rule::in(['percentage', 'fixed', 'free_item'])],
            'minimum_spend' => 'sometimes|numeric|min:0',
            'discount_value' => 'sometimes|numeric|min:0',
            'maximum_discount' => 'nullable|numeric|min:0',
            'start_at' => 'nullable|date',
            'end_at' => 'nullable|date|after_or_equal:start_at',
            'is_active' => 'sometimes|boolean',
            'priority' => 'sometimes|integer',
            'stackable' => 'sometimes|boolean',
        ]);

        $promotion->update($validated);

        return response()->json([
            'success' => true,
            'data' => $promotion,
        ]);
    }

    public function destroy(Promotion $promotion)
    {
        $promotion->delete();

        return response()->json([
            'success' => true,
            'message' => 'Promotion deleted successfully.',
        ]);
    }
}
