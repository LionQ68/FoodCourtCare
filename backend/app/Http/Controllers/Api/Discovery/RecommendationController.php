<?php

namespace App\Http\Controllers\Api\Discovery;

use App\Http\Controllers\Controller;
use App\Http\Resources\MenuResource;
use App\Services\RecommendationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class RecommendationController extends Controller
{
    private RecommendationService $recommendationService;

    public function __construct(RecommendationService $recommendationService)
    {
        $this->recommendationService = $recommendationService;
    }

    public function index(Request $request): JsonResponse
    {
        return response()->json(MenuResource::collection($this->recommendationService->getByHealth($request->user())));
    }

    public function byHealth(Request $request): JsonResponse
    {
        return $this->index($request);
    }
}
