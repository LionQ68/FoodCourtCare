<?php

namespace App\Http\Controllers\Api\User;

use App\Http\Controllers\Controller;
use App\Http\Requests\User\HealthProfileRequest;
use App\Http\Resources\HealthProfileResource;
use App\Models\Allergen;
use App\Models\Disease;
use App\Services\HealthService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class HealthController extends Controller
{
    private HealthService $healthService;

    public function __construct(HealthService $healthService)
    {
        $this->healthService = $healthService;
    }

    public function show(Request $request): JsonResponse
    {
        $profile = $this->healthService->getProfile($request->user());

        return response()->json($profile ? new HealthProfileResource($profile) : null);
    }

    public function store(HealthProfileRequest $request): JsonResponse
    {
        $profile = $this->healthService->updateOrCreateProfile($request->user(), $request->validated());

        return response()->json(new HealthProfileResource($profile), 201);
    }

    public function update(HealthProfileRequest $request): JsonResponse
    {
        $profile = $this->healthService->updateOrCreateProfile($request->user(), $request->validated());

        return response()->json(new HealthProfileResource($profile));
    }

    public function diseases(): JsonResponse
    {
        return response()->json(Disease::all());
    }

    public function addDisease(Request $request): JsonResponse
    {
        $this->healthService->addDisease($request->user(), $request->disease_id);

        return response()->json(['message' => 'Disease added successfully']);
    }

    public function removeDisease(Request $request, int $id): JsonResponse
    {
        $this->healthService->removeDisease($request->user(), $id);

        return response()->json(['message' => 'Disease removed successfully']);
    }

    public function allergens(): JsonResponse
    {
        return response()->json(Allergen::all());
    }

    public function addAllergy(Request $request): JsonResponse
    {
        $this->healthService->addAllergy($request->user(), $request->allergen_id);

        return response()->json(['message' => 'Allergy added successfully']);
    }

    public function removeAllergy(Request $request, int $id): JsonResponse
    {
        $this->healthService->removeAllergy($request->user(), $id);

        return response()->json(['message' => 'Allergy removed successfully']);
    }
}
