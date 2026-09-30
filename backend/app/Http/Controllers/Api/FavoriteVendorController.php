<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\FavoriteVendorRequest;
use App\Http\Resources\FavoriteVendorResource;
use App\Models\FavoriteVendor;
use Illuminate\Http\Request;

class FavoriteVendorController extends Controller
{
    public function index(Request $request)
    {
        $favorites = $request->user()
            ->favoriteVendors()
            ->whereHas('vendor', fn ($q) => $q->where('is_active', true))
            ->with(['vendor.category', 'vendor.owner'])
            ->latest()
            ->paginate();

        return FavoriteVendorResource::collection($favorites);
    }

    public function store(FavoriteVendorRequest $request)
    {
        $favorite = $request->user()->favoriteVendors()->firstOrCreate([
            'vendor_id' => $request->validated('vendor_id'),
        ]);

        $favorite->load(['vendor.category', 'vendor.owner']);

        return new FavoriteVendorResource($favorite);
    }

    public function destroy(Request $request, $id)
    {
        // Support deleting by either favorite_vendor record ID or by vendor_id directly
        $favorite = $request->user()->favoriteVendors()
            ->where(function ($query) use ($id) {
                $query->where('id', $id)
                    ->orWhere('vendor_id', $id);
            })
            ->first();

        if (! $favorite) {
            // Check if it exists for another user to return 403 Forbidden
            $existsOther = FavoriteVendor::where('id', $id)->orWhere('vendor_id', $id)->exists();
            if ($existsOther) {
                abort(403, 'Unauthorized to remove this favorite.');
            }
            abort(404, 'Favorite not found.');
        }

        $favorite->delete();

        return response()->noContent();
    }
}
