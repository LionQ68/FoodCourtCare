<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\ReviewRequest;
use App\Http\Resources\ReviewResource;
use App\Models\Order;
use App\Models\Review;
use App\Models\Vendor;
use App\Services\NotificationService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ReviewController extends Controller
{
    public function store(ReviewRequest $request, Order $order)
    {
        abort_unless((int) $order->user_id === (int) $request->user()->id, 403);
        if ($order->status !== 'completed') {
            throw ValidationException::withMessages([
                'order' => ['ให้คะแนนได้หลังจากรับอาหารสำเร็จแล้วเท่านั้น'],
            ]);
        }

        $existing = Review::withTrashed()
            ->where('user_id', $request->user()->id)
            ->where('vendor_id', $order->vendor_id)
            ->first();
        if ($existing && ! $existing->trashed()) {
            throw ValidationException::withMessages([
                'order' => ['คุณได้รีวิวร้านค้านี้แล้ว กรุณาแก้ไขรีวิวเดิมแทน'],
            ]);
        }

        $review = DB::transaction(function () use ($request, $order, $existing) {
            if ($existing) {
                $existing->restore();
                $existing->update([
                    ...$request->validated(),
                    'order_id' => $order->id,
                    'edited_at' => null,
                    'vendor_reply' => null,
                    'vendor_replied_at' => null,
                    'vendor_replied_by' => null,
                    'moderation_status' => 'published',
                    'moderation_note' => null,
                    'moderated_at' => null,
                    'moderated_by' => null,
                ]);

                return $existing;
            }

            return Review::create([
                ...$request->validated(),
                'user_id' => $request->user()->id,
                'order_id' => $order->id,
                'vendor_id' => $order->vendor_id,
            ]);
        });

        return (new ReviewResource($review->load(['user', 'order'])))
            ->response()
            ->setStatusCode(201);
    }

    public function byVendor(Vendor $vendor)
    {
        $reviews = $vendor->reviews()->published()->with('user')->latest()->paginate();
        $breakdown = $vendor->reviews()->published()
            ->selectRaw('rating, COUNT(*) as total')
            ->groupBy('rating')
            ->pluck('total', 'rating');

        return ReviewResource::collection($reviews)->additional([
            'summary' => [
                'average' => round((float) ($vendor->reviews()->published()->avg('rating') ?? 0), 1),
                'count' => $vendor->reviews()->published()->count(),
                'breakdown' => collect(range(1, 5))->mapWithKeys(
                    fn (int $rating) => [(string) $rating => (int) ($breakdown[$rating] ?? 0)]
                ),
            ],
        ]);
    }

    public function byOrder(Request $request, Order $order)
    {
        abort_unless((int) $order->user_id === (int) $request->user()->id, 403);
        $review = $order->review()->with('user')->first();

        return response()->json([
            'success' => true,
            'data' => $review ? new ReviewResource($review) : null,
        ]);
    }

    public function userIndex(Request $request)
    {
        $reviews = Review::query()
            ->where('user_id', $request->user()->id)
            ->with([
                'vendor:id,name,logo',
                'order:id,order_number,status,created_at',
            ])
            ->latest()
            ->paginate(min(max((int) $request->integer('per_page', 15), 1), 50));

        return ReviewResource::collection($reviews);
    }

    public function vendorIndex(Request $request)
    {
        $vendor = Vendor::query()->where('user_id', $request->user()->id)->firstOrFail();
        $query = $vendor->reviews();
        $reviews = (clone $query)
            ->with(['user', 'order:id,order_number'])
            ->latest()
            ->get();
        $breakdown = (clone $query)
            ->selectRaw('rating, COUNT(*) as total')
            ->groupBy('rating')
            ->pluck('total', 'rating');

        return ReviewResource::collection($reviews)->additional([
            'summary' => [
                'average' => round((float) ((clone $query)->avg('rating') ?? 0), 1),
                'count' => (clone $query)->count(),
                'awaiting_reply' => (clone $query)->whereNull('vendor_reply')->count(),
                'breakdown' => collect(range(1, 5))->mapWithKeys(
                    fn (int $rating) => [(string) $rating => (int) ($breakdown[$rating] ?? 0)]
                ),
            ],
        ]);
    }

    public function respond(Request $request, Review $review)
    {
        $vendor = Vendor::query()->where('user_id', $request->user()->id)->firstOrFail();
        abort_unless((int) $review->vendor_id === (int) $vendor->id, 403);
        $validated = $request->validate([
            'vendor_reply' => ['required', 'string', 'max:1000'],
        ]);
        $isFirstReply = blank($review->vendor_reply);
        $review->update([
            'vendor_reply' => trim($validated['vendor_reply']),
            'vendor_replied_at' => now(),
            'vendor_replied_by' => $request->user()->id,
        ]);

        if ($isFirstReply) {
            app(NotificationService::class)->reviewReplied($review);
        }

        return new ReviewResource($review->refresh()->load(['user', 'order:id,order_number']));
    }

    public function destroyResponse(Request $request, Review $review)
    {
        $vendor = Vendor::query()->where('user_id', $request->user()->id)->firstOrFail();
        abort_unless((int) $review->vendor_id === (int) $vendor->id, 403);
        $review->update([
            'vendor_reply' => null,
            'vendor_replied_at' => null,
            'vendor_replied_by' => null,
        ]);

        return response()->noContent();
    }

    public function update(ReviewRequest $request, Review $review)
    {
        abort_unless((int) $review->user_id === (int) $request->user()->id, 403);
        $review->fill($request->validated());
        if ($review->isDirty(['rating', 'comment'])) {
            $review->edited_at = now();
        }
        $review->save();

        return new ReviewResource($review->refresh()->load(['user', 'vendor', 'order:id,order_number']));
    }

    public function destroy(Request $request, Review $review)
    {
        abort_unless((int) $review->user_id === (int) $request->user()->id, 403);
        $review->delete();

        return response()->noContent();
    }
}
