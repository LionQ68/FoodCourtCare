<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\UserUpdateRequest;
use App\Http\Requests\VendorRequest;
use App\Http\Resources\UserResource;
use App\Http\Resources\VendorResource;
use App\Models\Menu;
use App\Models\Order;
use App\Models\Review;
use App\Models\User;
use App\Models\Vendor;
use App\Services\ApprovalNotificationService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class AdminController extends Controller
{
    public function users()
    {
        return UserResource::collection(User::query()->with('role')->orderByDesc('id')->paginate());
    }

    public function updateUser(UserUpdateRequest $request, User $user)
    {
        $user->update($request->validated());

        return new UserResource($user->refresh()->load('role'));
    }

    public function deleteUser(User $user)
    {
        $user->delete();

        return response()->noContent();
    }

    public function vendors()
    {
        return VendorResource::collection(
            Vendor::query()
                ->with(['owner', 'category'])
                ->withCount(['reviews' => fn ($query) => $query->published()])
                ->withAvg(
                    ['reviews as reviews_avg_rating' => fn ($query) => $query->published()],
                    'rating'
                )
                ->latest()
                ->get()
        );
    }

    public function trashedVendors()
    {
        return VendorResource::collection(
            Vendor::onlyTrashed()
                ->with(['owner', 'category'])
                ->withCount(['reviews' => fn ($query) => $query->published()])
                ->withAvg(
                    ['reviews as reviews_avg_rating' => fn ($query) => $query->published()],
                    'rating'
                )
                ->latest('deleted_at')
                ->get()
        );
    }

    public function updateVendor(VendorRequest $request, Vendor $vendor)
    {
        $data = $request->validated();
        if (array_key_exists('name', $data)) {
            $data['slug'] = Str::slug($data['name']);
        }
        $vendor->update($data);

        return new VendorResource($this->loadPublishedReviewStats($vendor->refresh()));
    }

    public function changeStatus(Request $request, $id)
    {
        $validated = $request->validate([
            'status' => 'required|in:approved,rejected,pending',
            'rejection_note' => 'nullable|string',
        ]);

        $vendor = DB::transaction(function () use ($id, $validated) {
            $vendor = Vendor::lockForUpdate()->findOrFail($id);
            $previous = $vendor->status;
            $vendor->update([
                'status' => $validated['status'],
                'rejection_note' => $validated['rejection_note'] ?? null,
                'is_active' => $validated['status'] === 'approved',
            ]);

            if ($vendor->owner) {
                $vendor->owner->update([
                    'is_active' => $validated['status'] === 'approved',
                ]);
            }

            if ($previous !== $validated['status']) {
                app(ApprovalNotificationService::class)->notify($vendor, $validated['status']);
            }

            return $vendor;
        });

        return new VendorResource($this->loadPublishedReviewStats($vendor->refresh()));
    }

    public function deleteVendor(Vendor $vendor)
    {
        DB::transaction(function () use ($vendor) {
            $vendor->delete();
            $vendor->owner?->tokens()->delete();
        });

        return response()->noContent();
    }

    public function restoreVendor(int $id)
    {
        $vendor = DB::transaction(function () use ($id) {
            $vendor = Vendor::onlyTrashed()->lockForUpdate()->findOrFail($id);
            $vendor->restore();

            return $vendor;
        });

        return new VendorResource($this->loadPublishedReviewStats($vendor->refresh()));
    }

    public function dashboard(Request $request)
    {
        $pagination = $request->validate([
            'approval_type' => 'sometimes|in:all,vendor,menu',
            'approval_page' => 'sometimes|integer|min:1',
            'approval_per_page' => 'sometimes|integer|min:1|max:50',
        ]);
        $approvalType = $pagination['approval_type'] ?? 'all';
        $approvalPage = (int) ($pagination['approval_page'] ?? 1);
        $approvalPerPage = (int) ($pagination['approval_per_page'] ?? 10);

        $membersCount = User::query()
            ->whereHas('role', fn ($query) => $query->where('slug', 'member'))
            ->count();
        $vendorsCount = Vendor::query()->count();
        $pendingVendorsCount = Vendor::query()->where('status', 'pending')->count();
        $menusCount = Menu::query()->count();
        $pendingMenusCount = Menu::query()->where('approval_status', 'pending')->count();
        $reviewsCount = Review::query()->count();
        $publishedReviewsCount = Review::query()->published()->count();
        $hiddenReviewsCount = Review::query()->where('moderation_status', 'hidden')->count();

        $pendingVendors = collect();
        if ($approvalType !== 'menu') {
            $pendingVendors = Vendor::query()
                ->where('status', 'pending')
                ->with('owner:id,name')
                ->oldest()
                ->get()
                ->map(fn (Vendor $vendor) => [
                    'type' => 'vendor',
                    'id' => $vendor->id,
                    'name' => $vendor->name,
                    'submitted_by' => $vendor->owner?->name ?? 'ไม่ระบุเจ้าของร้าน',
                    'submitted_at' => $vendor->created_at?->toISOString(),
                    'waiting_hours' => (int) ($vendor->created_at?->diffInHours(now()) ?? 0),
                    'is_complete' => filled($vendor->name)
                        && filled($vendor->phone)
                        && $vendor->owner !== null,
                    '_sort_at' => $vendor->created_at?->getTimestamp() ?? 0,
                ]);
        }

        $pendingMenus = collect();
        if ($approvalType !== 'vendor') {
            $pendingMenus = Menu::query()
                ->where('approval_status', 'pending')
                ->with(['vendor:id,name', 'food:id,name'])
                ->oldest()
                ->get()
                ->map(fn (Menu $menu) => [
                    'type' => 'menu',
                    'id' => $menu->id,
                    'name' => $menu->food?->name ?? 'เมนูอาหาร',
                    'submitted_by' => $menu->vendor?->name ?? 'ไม่ระบุร้านค้า',
                    'submitted_at' => $menu->created_at?->toISOString(),
                    'waiting_hours' => (int) ($menu->created_at?->diffInHours(now()) ?? 0),
                    'is_complete' => $menu->food !== null
                        && $menu->vendor !== null
                        && (float) $menu->price > 0
                        && (int) $menu->cook_time_minutes > 0,
                    '_sort_at' => $menu->created_at?->getTimestamp() ?? 0,
                ]);
        }

        $allApprovalItems = $pendingVendors
            ->concat($pendingMenus)
            ->sortBy('_sort_at')
            ->values();
        $approvalTotal = $allApprovalItems->count();
        $approvalLastPage = max(1, (int) ceil($approvalTotal / $approvalPerPage));
        $approvalPage = min($approvalPage, $approvalLastPage);
        $approvalQueue = $allApprovalItems
            ->slice(($approvalPage - 1) * $approvalPerPage, $approvalPerPage)
            ->map(fn (array $item) => collect($item)->except('_sort_at')->all())
            ->values();

        return response()->json([
            'summary' => [
                'members_count' => $membersCount,
                'vendors_count' => $vendorsCount,
                'pending_vendors_count' => $pendingVendorsCount,
                'pending_menus_count' => $pendingMenusCount,
                'menus_count' => $menusCount,
                'reviews_count' => $reviewsCount,
                'published_reviews_count' => $publishedReviewsCount,
                'hidden_reviews_count' => $hiddenReviewsCount,
            ],
            'approval_queue' => [
                'data' => $approvalQueue,
                'meta' => [
                    'current_page' => $approvalPage,
                    'per_page' => $approvalPerPage,
                    'total' => $approvalTotal,
                    'last_page' => $approvalLastPage,
                    'from' => $approvalTotal === 0
                        ? null
                        : (($approvalPage - 1) * $approvalPerPage) + 1,
                    'to' => $approvalTotal === 0
                        ? null
                        : min($approvalPage * $approvalPerPage, $approvalTotal),
                    'has_more' => $approvalPage < $approvalLastPage,
                    'type' => $approvalType,
                ],
            ],
            // Backward-compatible values for any older dashboard clients.
            'users' => $membersCount,
            'vendors' => $vendorsCount,
            'orders' => Order::query()->count(),
            'revenue' => Order::query()->where('status', 'completed')->sum('total'),
        ]);
    }

    private function loadPublishedReviewStats(Vendor $vendor): Vendor
    {
        return $vendor
            ->load(['owner', 'category'])
            ->loadCount(['reviews' => fn ($query) => $query->published()])
            ->loadAvg(
                ['reviews as reviews_avg_rating' => fn ($query) => $query->published()],
                'rating'
            );
    }
}
