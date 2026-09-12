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
        $paginated = $this->recommendationService->getGeneral($request->user());

        return RecommendationResource::collection($paginated)->additional([
            'success' => true,
            'message' => 'Recommendations loaded successfully',
        ]);
    }

    public function home(Request $request)
    {
        $grouped = $this->recommendationService->getHomeGroups($request->user());

        return response()->json([
            'success' => true,
            'message' => 'Home recommendations loaded successfully',
            'data' => [
                'meals' => RecommendationResource::collection($grouped['meals']),
                'drinks_desserts_snacks' => RecommendationResource::collection($grouped['drinks_desserts_snacks']),
                'other' => RecommendationResource::collection($grouped['other']),
            ],
            'meta' => $grouped['meta'],
        ]);
    }

    public function health(Request $request)
    {
        $paginated = $this->recommendationService->getHealth($request->user());

        return RecommendationResource::collection($paginated)->additional([
            'success' => true,
            'message' => 'Recommendations loaded successfully',
        ]);
    }

    public function bmi(Request $request)
    {
        $paginated = $this->recommendationService->getBMI($request->user());

        return RecommendationResource::collection($paginated)->additional([
            'success' => true,
            'message' => 'Recommendations loaded successfully',
        ]);
    }

    public function disease(Request $request)
    {
        $paginated = $this->recommendationService->getDisease($request->user());

        return RecommendationResource::collection($paginated)->additional([
            'success' => true,
            'message' => 'Recommendations loaded successfully',
        ]);
    }
}
