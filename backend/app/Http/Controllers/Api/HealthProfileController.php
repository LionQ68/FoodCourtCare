<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\HealthProfileRequest;
use App\Http\Resources\HealthProfileResource;
use App\Models\Allergen;
use App\Models\Disease;
use Illuminate\Http\Request;

class HealthProfileController extends Controller
{
    public function show(Request $request)
    {
        return new HealthProfileResource($request->user()->healthProfile);
    }

    public function store(HealthProfileRequest $request)
    {
        $profile = $request->user()->healthProfile()->updateOrCreate(['user_id' => $request->user()->id], $request->validated());

        return new HealthProfileResource($profile);
    }

    public function update(HealthProfileRequest $request)
    {
        return $this->store($request);
    }

    public function diseases()
    {
        return response()->json(Disease::all());
    }

    public function addDisease(Request $request)
    {
        $request->validate(['disease_id' => 'required|exists:diseases,id']);
        $request->user()->diseases()->syncWithoutDetaching([$request->disease_id]);
        return response()->json(['message' => 'Disease added successfully']);
    }

    public function removeDisease(Request $request, Disease $disease)
    {
        $request->user()->diseases()->detach($disease->id);
        return response()->json(['message' => 'Disease removed successfully']);
    }

    public function allergens()
    {
        return response()->json(Allergen::all());
    }

    public function addAllergy(Request $request)
    {
        $request->validate(['allergen_id' => 'required|exists:allergens,id']);
        $request->user()->allergens()->syncWithoutDetaching([$request->allergen_id]);
        return response()->json(['message' => 'Allergy added successfully']);
    }

    public function removeAllergy(Request $request, Allergen $allergen)
    {
        $request->user()->allergens()->detach($allergen->id);
        return response()->json(['message' => 'Allergy removed successfully']);
    }
}