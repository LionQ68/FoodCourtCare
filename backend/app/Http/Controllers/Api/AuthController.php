<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\LoginRequest;
use App\Http\Requests\RegisterRequest;
use App\Http\Resources\UserResource;
use App\Http\Resources\VendorResource;
use App\Models\Role;
use App\Models\User;
use App\Models\Vendor;
use App\Services\ApprovalNotificationService;
use App\Services\AuthService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

class AuthController extends Controller
{
    public function __construct(private AuthService $authService) {}

    public function register(RegisterRequest $request)
    {
        $result = $this->authService->register($request->validated());

        return response()->json([
            'success' => true,
            'user' => new UserResource($result['user']),
            'access_token' => $result['token'],
            'token_type' => 'Bearer',
        ], 201);
    }

    public function registerVendor(Request $request)
    {
        $validated = $request->validate([
            // Owner Info
            'name' => 'required|string|max:255',
            'email' => 'required|string|email|max:255|unique:users,email',
            'phone' => 'required|string|max:20',
            'password' => 'required|string|min:8',
            // Vendor Info
            'shop_name' => 'required|string|max:255',
            'category_id' => 'required|exists:categories,id',
            'description' => 'nullable|string',
            'building' => 'required|string|max:255',
            'booth_number' => 'required|string|max:255',
            'opening_time' => 'required|string',
            'closing_time' => 'required|string',
            // Vendor Images
            'logo' => 'required|image|mimes:jpg,jpeg,png,webp|max:5120',
            'cover' => 'required|image|mimes:jpg,jpeg,png,webp|max:5120',
        ]);

        $logoPath = null;
        if ($request->hasFile('logo')) {
            $logoPath = $request->file('logo')->store('vendors', 'public');
        }

        $coverPath = null;
        if ($request->hasFile('cover')) {
            $coverPath = $request->file('cover')->store('vendors', 'public');
        }

        $vendor = DB::transaction(function () use ($validated, $logoPath, $coverPath) {
            $vendorRole = Role::query()->firstOrCreate(
                ['slug' => 'vendor'],
                ['name' => 'Vendor']
            );

            $user = User::create([
                'name' => $validated['name'],
                'email' => $validated['email'],
                'phone' => $validated['phone'],
                'password' => Hash::make($validated['password']),
                'role_id' => $vendorRole->id,
                'is_active' => false,
            ]);

            $vendor = Vendor::create([
                'user_id' => $user->id,
                'name' => $validated['shop_name'],
                'slug' => Str::slug($validated['shop_name']),
                'description' => $validated['description'] ?? null,
                'logo' => $logoPath,
                'cover_image' => $coverPath,
                'phone' => $validated['phone'],
                'building' => $validated['building'],
                'booth_number' => $validated['booth_number'],
                'opens_at' => $validated['opening_time'],
                'closes_at' => $validated['closing_time'],
                'category_id' => $validated['category_id'],
                'status' => 'pending',
                'is_open' => false,
                'is_active' => false,
            ]);

            app(ApprovalNotificationService::class)->notify($vendor, 'pending', true);

            return $vendor;
        });

        return response()->json([
            'success' => true,
            'message' => 'Vendor registration submitted successfully.',
            'status' => 'pending',
            'vendor' => new VendorResource($vendor),
        ], 201);
    }

    public function login(LoginRequest $request)
    {
        $result = $this->authService->login($request->validated());

        return response()->json([
            'success' => true,
            'user' => new UserResource($result['user']),
            'access_token' => $result['token'],
            'token_type' => 'Bearer',
        ]);
    }

    public function me(Request $request)
    {
        return new UserResource($request->user()->load(['role']));
    }

    public function updateProfile(Request $request)
    {
        $user = $request->user();

        $validated = $request->validate([
            'name' => 'sometimes|string|max:255',
            'phone' => 'sometimes|string|max:20',
            'avatar' => 'sometimes|nullable|string|max:255',
            'avatar_file' => 'sometimes|nullable|image|mimes:jpg,jpeg,png,webp|max:5120',
        ]);

        if ($request->hasFile('avatar_file')) {
            $path = $request->file('avatar_file')->store('avatars', 'public');
            // Persist a portable storage path. UserResource is responsible for
            // producing the public URL for the current environment.
            $validated['avatar'] = $path;
        }

        unset($validated['avatar_file']);

        $user->update($validated);

        return new UserResource($user->load(['role']));
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json(['success' => true]);
    }
}
