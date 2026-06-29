<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\VendorRequest;
use App\Http\Resources\VendorResource;
use App\Models\Vendor;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class VendorController extends Controller
{
    public function index() { return VendorResource::collection(Vendor::query()->where('is_active', true)->withCount('reviews')->latest()->paginate()); }
    public function show(Vendor $vendor) { return new VendorResource($vendor->load(['menus', 'reviews'])); }
    public function popular() { return VendorResource::collection(Vendor::query()->orderByDesc('rating')->limit(10)->get()); }
    public function search(Request $request) { return VendorResource::collection(Vendor::query()->where('name', 'like', '%' . $request->query('q') . '%')->paginate()); }
    public function store(VendorRequest $request) { return new VendorResource(Vendor::query()->create($request->validated() + ['user_id' => $request->user()->id, 'slug' => Str::slug($request->validated('name'))])); }
    public function update(VendorRequest $request, Vendor $vendor) { $vendor->update($request->validated() + ['slug' => Str::slug($request->validated('name'))]); return new VendorResource($vendor->refresh()); }
    public function destroy(Vendor $vendor) { $vendor->delete(); return response()->noContent(); }
}