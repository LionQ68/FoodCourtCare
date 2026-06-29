<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\FavoriteRequest;
use App\Http\Requests\HealthProfileRequest;
use App\Http\Requests\LoginRequest;
use App\Http\Requests\MenuRequest;
use App\Http\Requests\OrderRequest;
use App\Http\Requests\OrderStatusRequest;
use App\Http\Requests\PaymentRequest;
use App\Http\Requests\QueueStatusRequest;
use App\Http\Requests\RegisterRequest;
use App\Http\Requests\ReviewRequest;
use App\Http\Requests\UserUpdateRequest;
use App\Http\Requests\VendorRequest;
use App\Http\Resources\FavoriteResource;
use App\Http\Resources\HealthProfileResource;
use App\Http\Resources\MenuResource;
use App\Http\Resources\NotificationResource;
use App\Http\Resources\OrderResource;
use App\Http\Resources\PaymentResource;
use App\Http\Resources\QueueResource;
use App\Http\Resources\RecommendationResource;
use App\Http\Resources\ReviewResource;
use App\Http\Resources\UserResource;
use App\Http\Resources\VendorResource;
use App\Models\Category;
use App\Models\Favorite;
use App\Models\Menu;
use App\Models\Order;
use App\Models\Payment;
use App\Models\Queue;
use App\Models\Review;
use App\Models\TasteTag;
use App\Models\User;
use App\Models\Vendor;
use App\Services\AuthService;
use App\Services\MenuService;
use App\Services\OrderService;
use App\Services\QueueService;
use App\Services\RecommendationService;
use Illuminate\Http\Request;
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
        return new UserResource($request->user()->load('role'));
    }

    public function updateProfile(Request $request)
    {
        $user = $request->user();
        
        $validated = $request->validate([
            'name' => 'sometimes|string|max:255',
            'phone' => 'sometimes|string|max:20',
            'avatar' => 'sometimes|string|max:255',
        ]);

        $user->update($validated);

        return new UserResource($user->load('role'));
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json(['success' => true]);
    }
}