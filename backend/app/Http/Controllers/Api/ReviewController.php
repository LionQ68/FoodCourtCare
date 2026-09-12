<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\ReviewRequest;
use App\Http\Resources\ReviewResource;
use App\Models\Review;
use App\Models\Vendor;

class ReviewController extends Controller
{
    public function store(ReviewRequest $request)
    {
        return new ReviewResource($request->user()->reviews()->create($request->validated()));
    }

    public function byVendor(Vendor $vendor)
    {
        return ReviewResource::collection($vendor->reviews()->with('user')->latest()->paginate());
    }

    public function update(ReviewRequest $request, Review $review)
    {
        $review->update($request->validated());

        return new ReviewResource($review->refresh());
    }

    public function destroy(Review $review)
    {
        $review->delete();

        return response()->noContent();
    }
}
