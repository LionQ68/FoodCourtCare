<?php

use App\Http\Controllers\Api\AdminController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\FavoriteController;
use App\Http\Controllers\Api\HealthProfileController;
use App\Http\Controllers\Api\MenuController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\OrderController;
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\QueueController;
use App\Http\Controllers\Api\RecommendationController;
use App\Http\Controllers\Api\ReviewController;
use App\Http\Controllers\Api\VendorController;
use Illuminate\Support\Facades\Route;

Route::prefix('auth')->group(function () {
    Route::post('register', [AuthController::class, 'register']);
    Route::post('login', [AuthController::class, 'login']);
    Route::middleware('auth:sanctum')->group(function () {
        Route::get('me', [AuthController::class, 'me']);
        Route::post('logout', [AuthController::class, 'logout']);
    });
});

Route::get('vendors/popular', [VendorController::class, 'popular']);
Route::get('vendors/search', [VendorController::class, 'search']);
Route::apiResource('vendors', VendorController::class)->only(['index', 'show']);

Route::get('menus/search', [MenuController::class, 'search']);
Route::get('menus/category/{category}', [MenuController::class, 'byCategory']);
Route::get('menus/taste/{tasteTag}', [MenuController::class, 'byTaste']);
Route::get('menus/budget', [MenuController::class, 'byBudget']);
Route::get('menus/cook-time', [MenuController::class, 'byCookTime']);
Route::get('menus/{menu}/nutrition', [MenuController::class, 'nutrition']);
Route::apiResource('menus', MenuController::class)->only(['index', 'show']);
Route::get('vendors/{vendor}/reviews', [ReviewController::class, 'byVendor']);

Route::middleware('auth:sanctum')->group(function () {
    Route::get('health-profile', [HealthProfileController::class, 'show']);
    Route::post('health-profile', [HealthProfileController::class, 'store']);
    Route::put('health-profile', [HealthProfileController::class, 'update']);

    Route::get('diseases', [HealthProfileController::class, 'diseases']);
    Route::post('user-diseases', [HealthProfileController::class, 'addDisease']);
    Route::delete('user-diseases/{disease}', [HealthProfileController::class, 'removeDisease']);

    Route::get('allergens', [HealthProfileController::class, 'allergens']);
    Route::post('user-allergies', [HealthProfileController::class, 'addAllergy']);
    Route::delete('user-allergies/{allergen}', [HealthProfileController::class, 'removeAllergy']);

    Route::post('orders', [OrderController::class, 'store']);
    Route::get('orders', [OrderController::class, 'index']);
    Route::get('orders/history', [OrderController::class, 'history']);
    Route::get('orders/{order}', [OrderController::class, 'show']);
    Route::put('orders/{order}/cancel', [OrderController::class, 'cancel']);

    Route::get('queues/{order}/', [QueueController::class, 'byOrder']);
    Route::get('queues/{queue}/status', [QueueController::class, 'status']);
    Route::get('queues/{queue}/logs', [QueueController::class, 'logs']);
    Route::get('queues/{queue}/estimate', [QueueController::class, 'estimate']);

    Route::post('payments', [PaymentController::class, 'store']);
    Route::get('payments/history', [PaymentController::class, 'history']);
    Route::get('payments/{payment}', [PaymentController::class, 'show']);

    Route::post('favorites', [FavoriteController::class, 'store']);
    Route::get('favorites', [FavoriteController::class, 'index']);
    Route::delete('favorites/{favorite}', [FavoriteController::class, 'destroy']);

    Route::post('reviews', [ReviewController::class, 'store']);
    Route::put('reviews/{review}', [ReviewController::class, 'update']);
    Route::delete('reviews/{review}', [ReviewController::class, 'destroy']);

    Route::get('notifications', [NotificationController::class, 'index']);
    Route::put('notifications/{notification}/read', [NotificationController::class, 'read']);
    Route::get('recommendations', [RecommendationController::class, 'index']);

    Route::prefix('users')->group(function () {
        Route::get('profile', [AuthController::class, 'me']);
        Route::put('profile', [AuthController::class, 'updateProfile']);
    });

    Route::prefix('vendor')->middleware('role:vendor,admin')->group(function () {
        Route::get('menus', [MenuController::class, 'index']);
        Route::post('menus', [MenuController::class, 'store']);
        Route::put('menus/{menu}', [MenuController::class, 'update']);
        Route::delete('menus/{menu}', [MenuController::class, 'destroy']);
        Route::get('orders', [OrderController::class, 'index']);
        Route::put('orders/{order}/status', [OrderController::class, 'status']);
        Route::put('queues/{queue}/status', [QueueController::class, 'updateStatus']);
    });

    Route::prefix('admin')->middleware('role:admin')->group(function () {
        Route::get('users', [AdminController::class, 'users']);
        Route::put('users/{user}', [AdminController::class, 'updateUser']);
        Route::delete('users/{user}', [AdminController::class, 'deleteUser']);
        Route::get('vendors', [AdminController::class, 'vendors']);
        Route::put('vendors/{vendor}', [AdminController::class, 'updateVendor']);
        Route::delete('vendors/{vendor}', [AdminController::class, 'deleteVendor']);
        Route::get('dashboard', [AdminController::class, 'dashboard']);
    });
});