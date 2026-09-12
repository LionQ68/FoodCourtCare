<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\UserUpdateRequest;
use App\Http\Requests\VendorRequest;
use App\Http\Resources\UserResource;
use App\Http\Resources\VendorResource;
use App\Models\Order;
use App\Models\User;
use App\Models\Vendor;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class AdminController extends Controller
{
    public function users()
    {
        return UserResource::collection(User::query()->with('role')->latest()->paginate());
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
        return VendorResource::collection(Vendor::query()->with(['owner', 'category'])->latest()->get());
    }

    public function updateVendor(VendorRequest $request, Vendor $vendor)
    {
        $vendor->update($request->validated() + ['slug' => Str::slug($request->validated('name'))]);

        return new VendorResource($vendor->refresh());
    }

    public function changeStatus(Request $request, $id)
    {
        $validated = $request->validate([
            'status' => 'required|in:approved,rejected,pending',
            'rejection_note' => 'nullable|string',
        ]);

        $vendor = Vendor::findOrFail($id);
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

        return new VendorResource($vendor->refresh());
    }

    public function deleteVendor(Vendor $vendor)
    {
        $vendor->delete();

        return response()->noContent();
    }

    public function dashboard()
    {
        return response()->json(['users' => User::count(), 'vendors' => Vendor::count(), 'orders' => Order::count(), 'revenue' => Order::where('status', 'completed')->sum('total')]);
    }
}
