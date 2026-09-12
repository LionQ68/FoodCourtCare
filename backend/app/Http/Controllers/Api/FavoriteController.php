<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\FavoriteRequest;
use App\Http\Resources\FavoriteResource;
use App\Models\Favorite;
use Illuminate\Http\Request;

class FavoriteController extends Controller
{
    public function index(Request $request)
    {
        return FavoriteResource::collection($request->user()->favorites()->with(['menu.vendor', 'menu.nutrition'])->latest()->paginate());
    }

    public function store(FavoriteRequest $request)
    {
        return new FavoriteResource($request->user()->favorites()->firstOrCreate($request->validated()));
    }

    public function destroy(Favorite $favorite)
    {
        $favorite->delete();

        return response()->noContent();
    }
}
