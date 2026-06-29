<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\RecommendationResource;
use App\Services\RecommendationService;
use Illuminate\Http\Request;

class RecommendationController extends Controller
{
    public function __construct(private RecommendationService $recommendationService) {}

    public function index(Request $request)
    {
        $this->recommendationService->refreshFor($request->user());

        return RecommendationResource::collection($request->user()->recommendations()->with('menu')->orderByDesc('score')->paginate());
    }
}