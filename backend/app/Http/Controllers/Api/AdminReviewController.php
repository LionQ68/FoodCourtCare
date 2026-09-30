<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ReviewResource;
use App\Models\Review;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AdminReviewController extends Controller
{
    public function index(Request $request)
    {
        $status = $request->query('status', 'all');
        $query = Review::query()->withTrashed()->with([
            'user:id,name,avatar',
            'vendor:id,name',
            'order:id,order_number',
        ]);

        if ($status === 'deleted') {
            $query->onlyTrashed();
        } elseif (in_array($status, ['published', 'hidden'], true)) {
            $query->whereNull('deleted_at')->where('moderation_status', $status);
        } elseif ($status !== 'all') {
            abort(422, 'สถานะตัวกรองไม่ถูกต้อง');
        }

        if ($search = trim((string) $request->query('search'))) {
            $query->where(function ($builder) use ($search) {
                $builder
                    ->where('comment', 'like', "%{$search}%")
                    ->orWhereHas('user', fn ($user) => $user->where('name', 'like', "%{$search}%"))
                    ->orWhereHas('vendor', fn ($vendor) => $vendor->where('name', 'like', "%{$search}%"))
                    ->orWhereHas('order', fn ($order) => $order->where('order_number', 'like', "%{$search}%"));
            });
        }

        $reviews = $query->latest()->get();

        return ReviewResource::collection($reviews)->additional([
            'summary' => [
                'total' => Review::query()->count(),
                'published' => Review::query()->published()->count(),
                'hidden' => Review::query()->where('moderation_status', 'hidden')->count(),
                'deleted' => Review::onlyTrashed()->count(),
                'average' => round((float) (Review::query()->published()->avg('rating') ?? 0), 1),
            ],
        ]);
    }

    public function moderate(Request $request, Review $review)
    {
        $validated = $request->validate([
            'status' => ['required', Rule::in(['published', 'hidden'])],
            'note' => ['nullable', 'string', 'max:1000'],
        ]);
        $review->update([
            'moderation_status' => $validated['status'],
            'moderation_note' => filled($validated['note'] ?? null)
                ? trim($validated['note'])
                : null,
            'moderated_at' => now(),
            'moderated_by' => $request->user()->id,
        ]);

        return new ReviewResource($review->refresh()->load(['user', 'vendor', 'order']));
    }

    public function destroy(Review $review)
    {
        $review->delete();

        return response()->noContent();
    }

    public function restore(int $id)
    {
        $review = Review::onlyTrashed()->findOrFail($id);
        $review->restore();

        return new ReviewResource($review->load(['user', 'vendor', 'order']));
    }
}
