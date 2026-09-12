<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\HealthProfileRequest;
use App\Http\Resources\HealthProfileResource;
use App\Models\Allergen;
use App\Models\Disease;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class HealthProfileController extends Controller
{
    public function show(Request $request)
    {
        $profile = $request->user()->healthProfile;
        if (! $profile) {
            return response()->json(null, 404);
        }

        return new HealthProfileResource($profile);
    }

    public function store(HealthProfileRequest $request)
    {
        $data = $request->validated();
        if (isset($data['weight']) && isset($data['height']) && $data['height'] > 0) {
            $data['bmi'] = round($data['weight'] / (($data['height'] / 100) ** 2), 2);
        }
        $profile = $request->user()->healthProfile()->updateOrCreate(
            ['user_id' => $request->user()->id],
            $data
        );

        if ($request->has('diseases')) {
            $request->user()->diseases()->sync($request->input('diseases'));
        }
        if ($request->has('allergens')) {
            $request->user()->allergens()->sync($request->input('allergens'));
        }

        return new HealthProfileResource($profile);
    }

    public function update(HealthProfileRequest $request)
    {
        return $this->store($request);
    }

    public function diseases()
    {
        return response()->json(Disease::query()->orderBy('name')->get());
    }

    public function storeDisease(Request $request)
    {
        $name = $this->validatedReferenceName($request);
        $existing = Disease::query()
            ->whereRaw('LOWER(name) = ?', [mb_strtolower($name)])
            ->first();

        if ($existing) {
            return response()->json($existing);
        }

        $disease = Disease::query()->create([
            'name' => $name,
            'slug' => $this->uniqueReferenceSlug(Disease::class, $name),
            'description' => 'รายการโรคประจำตัวที่ผู้ใช้เพิ่ม',
        ]);

        return response()->json($disease, 201);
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
        return response()->json(Allergen::query()->orderBy('name')->get());
    }

    public function storeAllergen(Request $request)
    {
        $name = $this->validatedReferenceName($request);
        $existing = Allergen::query()
            ->whereRaw('LOWER(name) = ?', [mb_strtolower($name)])
            ->first();

        if ($existing) {
            return response()->json($existing);
        }

        $allergen = Allergen::query()->create([
            'name' => $name,
            'slug' => $this->uniqueReferenceSlug(Allergen::class, $name),
            'description' => 'รายการแพ้อาหารที่ผู้ใช้เพิ่ม',
        ]);

        return response()->json($allergen, 201);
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

    private function validatedReferenceName(Request $request): string
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:150'],
        ]);
        $name = preg_replace('/\s+/u', ' ', trim($validated['name'])) ?? '';

        abort_if($name === '', 422, 'Name is required.');

        return $name;
    }

    /** @param class-string<Disease|Allergen> $modelClass */
    private function uniqueReferenceSlug(string $modelClass, string $name): string
    {
        $base = Str::slug($name);
        if ($base === '') {
            $base = 'custom-'.substr(hash('sha256', mb_strtolower($name)), 0, 16);
        }

        $slug = $base;
        $suffix = 2;
        while ($modelClass::query()->where('slug', $slug)->exists()) {
            $slug = $base.'-'.$suffix++;
        }

        return $slug;
    }
}
