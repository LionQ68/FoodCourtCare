<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\VendorRequest;
use App\Http\Resources\VendorResource;
use App\Models\Vendor;
use App\Services\ApprovalNotificationService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class VendorController extends Controller
{
    public function defaultPaymentQr()
    {
        $path = public_path('payment-qr/default_vendor_payment_qr.jpg');
        abort_unless(is_file($path), 404);

        return response()->file($path, [
            'Content-Type' => 'image/jpeg',
            'Cache-Control' => 'public, max-age=86400',
            'Access-Control-Allow-Origin' => '*',
            'Cross-Origin-Resource-Policy' => 'cross-origin',
        ]);
    }

    public function index()
    {
        return VendorResource::collection($this->withPublishedReviewStats(
            Vendor::query()->where('is_active', true)
        )->latest()->paginate());
    }

    public function show(Vendor $vendor)
    {
        return new VendorResource($this->loadPublishedReviewStats($vendor->load('menus')));
    }

    public function popular()
    {
        return VendorResource::collection($this->withPublishedReviewStats(
            Vendor::query()
        )->orderByDesc('reviews_avg_rating')->limit(10)->get());
    }

    public function search(Request $request)
    {
        return VendorResource::collection($this->withPublishedReviewStats(
            Vendor::query()->where('name', 'like', '%'.$request->query('q').'%')
        )->paginate());
    }

    public function store(VendorRequest $request)
    {
        $data = $request->validated();
        $data['user_id'] = $request->user()->id;
        $data['slug'] = $this->makeUniqueSlug($data['name']);

        $vendor = DB::transaction(function () use ($data) {
            $vendor = Vendor::query()->create($data)->refresh();
            if ($vendor->status === 'pending') {
                app(ApprovalNotificationService::class)->notify($vendor, 'pending', true);
            }

            return $vendor;
        });

        return new VendorResource($vendor);
    }

    public function update(VendorRequest $request, Vendor $vendor)
    {
        $data = $request->validated();
        if ($data['name'] !== $vendor->name || trim((string) $vendor->slug) === '') {
            $data['slug'] = $this->makeUniqueSlug($data['name'], $vendor->id);
        }

        $vendor->update($data);

        return new VendorResource($this->loadPublishedReviewStats($vendor->refresh()));
    }

    public function destroy(Vendor $vendor)
    {
        $vendor->delete();

        return response()->noContent();
    }

    /**
     * GET /api/vendor/profile
     * Fetch profile of the logged-in vendor.
     */
    public function getProfile(Request $request)
    {
        $vendor = $request->user()->vendors()->first();
        if (! $vendor) {
            return response()->json([
                'success' => false,
                'message' => 'Vendor profile not found.',
            ], 404);
        }

        return response()->json([
            'success' => true,
            'data' => new VendorResource($this->loadPublishedReviewStats($vendor)),
        ]);
    }

    /**
     * PUT /api/vendor/profile
     * Update profile of the logged-in vendor.
     */
    public function updateProfile(Request $request)
    {
        $vendor = $request->user()->vendors()->first();
        if (! $vendor) {
            return response()->json([
                'success' => false,
                'message' => 'Vendor profile not found.',
            ], 404);
        }

        $validated = $request->validate([
            'shop_name' => 'required|string|max:255|unique:vendors,name,'.$vendor->id,
            'description' => 'nullable|string|max:500',
            'phone' => 'nullable|string|max:50|regex:/^[0-9\-\+\s]+$/',
            'building' => 'nullable|string|max:255',
            'booth_number' => 'nullable|string|max:255',
            'opens_at' => 'nullable|string',
            'closes_at' => 'nullable|string',
            'category_id' => 'nullable|exists:categories,id',
            'logo' => $request->hasFile('logo') ? 'image|mimes:jpg,jpeg,png,webp|max:5120' : 'nullable|string',
            'cover_image' => $request->hasFile('cover_image') ? 'image|mimes:jpg,jpeg,png,webp|max:5120' : 'nullable|string',
            'payment_qr' => $request->hasFile('payment_qr') ? 'image|mimes:jpg,jpeg,png,webp|max:5120' : 'nullable|string',
            'payment_account_name' => 'nullable|string|max:255',
            'payment_account_number' => ['nullable', 'string', 'regex:/^[0-9 -]{6,30}$/'],
            'payment_bank_code' => ['nullable', 'string', 'regex:/^[0-9]{3}$/'],
        ]);

        $updateData = [
            'name' => $validated['shop_name'],
            'description' => $validated['description'] ?? null,
            'phone' => $validated['phone'] ?? null,
            'building' => $validated['building'] ?? null,
            'booth_number' => $validated['booth_number'] ?? null,
            'opens_at' => $validated['opens_at'] ?? null,
            'closes_at' => $validated['closes_at'] ?? null,
        ];

        if ($validated['shop_name'] !== $vendor->name || trim((string) $vendor->slug) === '') {
            $updateData['slug'] = $this->makeUniqueSlug(
                $validated['shop_name'],
                $vendor->id,
            );
        }

        if (array_key_exists('category_id', $validated)) {
            $updateData['category_id'] = $validated['category_id'];
        }
        foreach (['payment_account_name', 'payment_account_number', 'payment_bank_code'] as $field) {
            if (array_key_exists($field, $validated)) {
                $updateData[$field] = $validated[$field];
            }
        }

        if ($request->hasFile('logo')) {
            if ($vendor->logo) {
                Storage::disk('public')->delete($vendor->logo);
            }
            $updateData['logo'] = $request->file('logo')->store('vendors', 'public');
        } elseif ($request->has('logo') && ($request->input('logo') === '' || $request->input('logo') === null)) {
            if ($vendor->logo) {
                Storage::disk('public')->delete($vendor->logo);
            }
            $updateData['logo'] = null;
        }

        if ($request->hasFile('cover_image')) {
            if ($vendor->cover_image) {
                Storage::disk('public')->delete($vendor->cover_image);
            }
            $updateData['cover_image'] = $request->file('cover_image')->store('vendors', 'public');
        } elseif ($request->has('cover_image') && ($request->input('cover_image') === '' || $request->input('cover_image') === null)) {
            if ($vendor->cover_image) {
                Storage::disk('public')->delete($vendor->cover_image);
            }
            $updateData['cover_image'] = null;
        }

        if ($request->hasFile('payment_qr')) {
            // Keep immutable QR paths referenced by pending payment snapshots.
            $updateData['payment_qr'] = $request->file('payment_qr')->store('vendors/payment-qr', 'public');
        } elseif ($request->has('payment_qr') && ($request->input('payment_qr') === '' || $request->input('payment_qr') === null)) {
            $updateData['payment_qr'] = 'public/payment-qr/default_vendor_payment_qr.jpg';
        }

        $vendor->update($updateData);

        return response()->json([
            'success' => true,
            'data' => new VendorResource($this->loadPublishedReviewStats($vendor->refresh())),
        ]);
    }

    private function withPublishedReviewStats($query)
    {
        return $query
            ->withCount(['reviews' => fn ($reviewQuery) => $reviewQuery->published()])
            ->withAvg(
                ['reviews as reviews_avg_rating' => fn ($reviewQuery) => $reviewQuery->published()],
                'rating'
            );
    }

    private function loadPublishedReviewStats(Vendor $vendor): Vendor
    {
        return $vendor
            ->loadCount(['reviews' => fn ($query) => $query->published()])
            ->loadAvg(
                ['reviews as reviews_avg_rating' => fn ($query) => $query->published()],
                'rating'
            );
    }

    private function makeUniqueSlug(string $name, ?int $ignoreVendorId = null): string
    {
        $baseSlug = Str::slug($name);
        if ($baseSlug === '') {
            $baseSlug = $ignoreVendorId === null
                ? 'vendor-'.Str::lower(Str::random(8))
                : 'vendor-'.$ignoreVendorId;
        }

        $slug = $baseSlug;
        $suffix = 2;

        while (Vendor::query()
            ->where('slug', $slug)
            ->when(
                $ignoreVendorId !== null,
                fn ($query) => $query->where('id', '!=', $ignoreVendorId),
            )
            ->exists()) {
            $slug = $baseSlug.'-'.$suffix;
            $suffix++;
        }

        return $slug;
    }
}
