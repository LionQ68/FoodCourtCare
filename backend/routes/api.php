<?php

use App\Http\Controllers\Api\AdminAnnouncementController;
use App\Http\Controllers\Api\AdminController;
use App\Http\Controllers\Api\AdminKitchenController;
use App\Http\Controllers\Api\AdminMenuController;
use App\Http\Controllers\Api\AdminReviewController;
use App\Http\Controllers\Api\AnalyticsController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CartController;
use App\Http\Controllers\Api\CategoryController;
use App\Http\Controllers\Api\CheckoutController;
use App\Http\Controllers\Api\FavoriteController;
use App\Http\Controllers\Api\FavoriteVendorController;
use App\Http\Controllers\Api\HealthProfileController;
use App\Http\Controllers\Api\IngredientController;
use App\Http\Controllers\Api\InventoryController;
use App\Http\Controllers\Api\KitchenAnalyticsController;
use App\Http\Controllers\Api\ManualMealController;
use App\Http\Controllers\Api\MenuController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\NutritionDashboardController;
use App\Http\Controllers\Api\OrderController;
use App\Http\Controllers\Api\OrderFulfillmentController;
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\PublicMediaController;
use App\Http\Controllers\Api\PurchaseOrderController;
use App\Http\Controllers\Api\QueueController;
use App\Http\Controllers\Api\RecipeController;
use App\Http\Controllers\Api\RecipeSuggestionAdminController;
use App\Http\Controllers\Api\RecommendationController;
use App\Http\Controllers\Api\ReviewController;
use App\Http\Controllers\Api\SupplierController;
use App\Http\Controllers\Api\VendorController;
use App\Http\Controllers\Api\VendorKitchenController;
use App\Http\Controllers\Api\VendorMenuOptionController;
use App\Http\Controllers\Api\VendorPaymentReviewController;
use App\Http\Controllers\Api\WarehouseController;
use App\Http\Controllers\Api\WebPushController;
use Illuminate\Support\Facades\Route;

Route::prefix('auth')->group(function () {
    Route::post('register', [AuthController::class, 'register']);
    Route::post('login', [AuthController::class, 'login']);
    Route::middleware('auth:sanctum')->group(function () {
        Route::get('me', [AuthController::class, 'me']);
        Route::post('logout', [AuthController::class, 'logout']);
    });
});

// Public: Food Categories
Route::post('vendor/register', [AuthController::class, 'registerVendor']);
Route::get('categories', [CategoryController::class, 'index']);
Route::get('payment-qr/default', [VendorController::class, 'defaultPaymentQr']);
Route::get('media/{path}', [PublicMediaController::class, 'show'])->where('path', '.*');

Route::get('vendors/popular', [VendorController::class, 'popular']);
Route::get('vendors/search', [VendorController::class, 'search']);
Route::apiResource('vendors', VendorController::class)->only(['index', 'show']);

Route::get('menus/search', [MenuController::class, 'search']);
Route::get('menus/category/{category}', [MenuController::class, 'byCategory']);
Route::get('menus/taste/{tasteTag}', [MenuController::class, 'byTaste']);
Route::get('menus/budget', [MenuController::class, 'byBudget']);
Route::get('menus/cook-time', [MenuController::class, 'byCookTime']);
Route::get('menus/{menu}/ingredients-nutrition', [MenuController::class, 'ingredientNutrition']);
Route::get('menus/{menu}/nutrition', [MenuController::class, 'nutrition']);
Route::apiResource('menus', MenuController::class)->only(['index', 'show']);
Route::get('vendor-menus/{id}/options', [VendorMenuOptionController::class, 'getOptions']);
Route::get('vendors/{vendor}/reviews', [ReviewController::class, 'byVendor']);

Route::middleware('auth:sanctum')->group(function () {
    Route::get('health-profile', [HealthProfileController::class, 'show']);
    Route::post('health-profile', [HealthProfileController::class, 'store']);
    Route::put('health-profile', [HealthProfileController::class, 'update']);

    Route::get('diseases', [HealthProfileController::class, 'diseases']);
    Route::post('diseases', [HealthProfileController::class, 'storeDisease']);
    Route::post('user-diseases', [HealthProfileController::class, 'addDisease']);
    Route::delete('user-diseases/{disease}', [HealthProfileController::class, 'removeDisease']);

    Route::get('allergens', [HealthProfileController::class, 'allergens']);
    Route::post('allergens', [HealthProfileController::class, 'storeAllergen']);
    Route::post('user-allergies', [HealthProfileController::class, 'addAllergy']);
    Route::delete('user-allergies/{allergen}', [HealthProfileController::class, 'removeAllergy']);

    Route::post('menus/{menu}/nutrition-impact', [MenuController::class, 'nutritionImpact']);

    Route::post('orders', [OrderController::class, 'store']);
    Route::get('orders', [OrderFulfillmentController::class, 'indexCustomer']);
    Route::get('orders/history', [OrderFulfillmentController::class, 'indexCustomer']);
    Route::get('orders/{id}', [OrderFulfillmentController::class, 'showCustomer']);
    Route::get('orders/{id}/timeline', [OrderFulfillmentController::class, 'timeline']);
    Route::get('orders/{id}/status', [OrderFulfillmentController::class, 'status']);
    Route::post('orders/{id}/cancel', [OrderFulfillmentController::class, 'cancelCustomer']);
    Route::post('orders/{id}/reorder', [OrderFulfillmentController::class, 'reorder']);

    Route::get('queues/{order}/', [QueueController::class, 'byOrder']);
    Route::get('queues/{queue}/status', [QueueController::class, 'status']);
    Route::get('queues/{queue}/logs', [QueueController::class, 'logs']);
    Route::get('queues/{queue}/estimate', [QueueController::class, 'estimate']);

    Route::post('favorites', [FavoriteController::class, 'store']);
    Route::get('favorites', [FavoriteController::class, 'index']);
    Route::delete('favorites/{favorite}', [FavoriteController::class, 'destroy']);

    Route::post('favorite-vendors', [FavoriteVendorController::class, 'store']);
    Route::get('favorite-vendors', [FavoriteVendorController::class, 'index']);
    Route::delete('favorite-vendors/{id}', [FavoriteVendorController::class, 'destroy']);

    Route::get('orders/{order}/review', [ReviewController::class, 'byOrder']);
    Route::post('orders/{order}/review', [ReviewController::class, 'store']);
    Route::get('reviews', [ReviewController::class, 'userIndex']);
    Route::put('reviews/{review}', [ReviewController::class, 'update']);
    Route::delete('reviews/{review}', [ReviewController::class, 'destroy']);

    Route::get('notifications', [NotificationController::class, 'index']);
    Route::get('notifications/push/config', [WebPushController::class, 'config']);
    Route::post('notifications/push', [WebPushController::class, 'store'])->middleware('throttle:20,1');
    Route::delete('notifications/push', [WebPushController::class, 'destroy']);
    Route::get('notifications/unread-count', [NotificationController::class, 'unreadCount']);
    Route::put('notifications/read-all', [NotificationController::class, 'readAll']);
    Route::put('notifications/{notification}/read', [NotificationController::class, 'read']);
    Route::get('recommendations', [RecommendationController::class, 'index']);
    Route::get('recommendations/home', [RecommendationController::class, 'home']);
    Route::get('recommendations/health', [RecommendationController::class, 'health']);
    Route::get('recommendations/bmi', [RecommendationController::class, 'bmi']);
    Route::get('recommendations/disease', [RecommendationController::class, 'disease']);

    // Nutrition Dashboard Routes
    Route::get('dashboard/nutrition', [NutritionDashboardController::class, 'index']);
    Route::get('dashboard/manual-meals/menus', [ManualMealController::class, 'search']);
    Route::get('dashboard/manual-meals', [ManualMealController::class, 'index']);
    Route::post('dashboard/manual-meals', [ManualMealController::class, 'store']);
    Route::put('dashboard/manual-meals/{id}', [ManualMealController::class, 'update']);
    Route::delete('dashboard/manual-meals/{id}', [ManualMealController::class, 'destroy']);
    Route::post('dashboard/nutrition/water', [NutritionDashboardController::class, 'updateWater']);

    // Cart Routes
    Route::get('cart', [CartController::class, 'index']);
    Route::post('cart', [CartController::class, 'store']);
    Route::patch('cart/{id}', [CartController::class, 'update']);
    Route::delete('cart/{id}', [CartController::class, 'destroy']);
    Route::delete('cart', [CartController::class, 'clear']);
    Route::get('cart/summary', [CartController::class, 'summary']);
    Route::post('cart/nutrition-preview', [CartController::class, 'nutritionPreview']);

    // Checkout Routes
    Route::post('checkout', [CheckoutController::class, 'store']);
    Route::get('checkout/{uuid}', [CheckoutController::class, 'show']);
    Route::delete('checkout/{uuid}', [CheckoutController::class, 'destroy']);

    // Payment Routes
    Route::post('payments', [PaymentController::class, 'storeLegacy']);
    Route::post('payments/create', [PaymentController::class, 'store']);
    Route::post('payments/{id}/slip', [PaymentController::class, 'uploadSlip']);
    Route::post('payments/callback', [PaymentController::class, 'callback']);
    Route::get('payments/{id}', [PaymentController::class, 'show']);
    Route::post('payments/{id}/refund', [PaymentController::class, 'refund']);

    Route::prefix('users')->group(function () {
        Route::get('profile', [AuthController::class, 'me']);
        Route::put('profile', [AuthController::class, 'updateProfile']);
    });

    Route::prefix('vendor')->middleware('role:vendor,admin')->group(function () {
        Route::get('payment-reviews', [VendorPaymentReviewController::class, 'index']);
        Route::get('payment-reviews/{id}/slip', [VendorPaymentReviewController::class, 'slip']);
        Route::post('payment-reviews/{id}/decision', [VendorPaymentReviewController::class, 'decide']);
        Route::get('profile', [VendorController::class, 'getProfile']);
        Route::put('profile', [VendorController::class, 'updateProfile']);
        Route::get('reviews', [ReviewController::class, 'vendorIndex']);
        Route::put('reviews/{review}/response', [ReviewController::class, 'respond']);
        Route::delete('reviews/{review}/response', [ReviewController::class, 'destroyResponse']);
        Route::get('menus', [MenuController::class, 'index']);
        Route::get('menus/trash', [MenuController::class, 'trash']);
        Route::post('menus', [MenuController::class, 'store']);
        Route::put('menus/{menu}', [MenuController::class, 'update']);
        Route::delete('menus/{menu}', [MenuController::class, 'destroy']);
        Route::patch('menus/{id}/restore', [MenuController::class, 'restore']);
        Route::get('orders', [OrderFulfillmentController::class, 'indexVendor']);
        Route::get('orders/history', [OrderFulfillmentController::class, 'indexVendorHistory']);
        Route::patch('orders/{id}/accept', [OrderFulfillmentController::class, 'acceptVendor']);
        Route::patch('orders/{id}/preparing', [OrderFulfillmentController::class, 'preparingVendor']);
        Route::patch('orders/{id}/ready', [OrderFulfillmentController::class, 'readyVendor']);
        Route::patch('orders/{id}/complete', [OrderFulfillmentController::class, 'completeVendor']);
        Route::patch('orders/{id}/cancel', [OrderFulfillmentController::class, 'cancelVendor']);
        Route::patch('orders/{id}/approve-payment', [OrderFulfillmentController::class, 'approvePaymentVendor']);
        Route::get('orders/{id}/payment-proof', [OrderFulfillmentController::class, 'paymentProofVendor']);
        Route::get('orders/{id}/payment-slip', [OrderFulfillmentController::class, 'paymentSlipVendor']);
        Route::put('queues/{queue}/status', [QueueController::class, 'updateStatus']);
        // Recipe Builder and Ingredient Routes for Vendors
        Route::get('ingredients/search', [IngredientController::class, 'search']);
        Route::get('ingredients/lookup', [IngredientController::class, 'lookup']);
        Route::get('ingredient-categories', [IngredientController::class, 'categories']);
        Route::post('recipes/preview-nutrition', [RecipeController::class, 'previewNutrition']);
        Route::post('recipes/suggest-ingredients', [RecipeController::class, 'suggestIngredients']);
        Route::post('recipes/suggestion-feedback', [RecipeController::class, 'suggestionFeedback']);
        Route::apiResource('ingredients', IngredientController::class)->only(['index', 'show', 'store', 'update', 'destroy']);
        Route::apiResource('recipes', RecipeController::class)->only(['index', 'show', 'store', 'update', 'destroy']);

        // Customization Options and Groups
        Route::get('option-groups', [VendorMenuOptionController::class, 'indexGroups']);
        Route::post('option-groups', [VendorMenuOptionController::class, 'storeGroup']);
        Route::put('option-groups/{group}', [VendorMenuOptionController::class, 'updateGroup']);
        Route::delete('option-groups/{group}', [VendorMenuOptionController::class, 'destroyGroup']);
        Route::post('options', [VendorMenuOptionController::class, 'storeOption']);
        Route::put('options/{option}', [VendorMenuOptionController::class, 'updateOption']);
        Route::delete('options/{option}', [VendorMenuOptionController::class, 'destroyOption']);

        // Kitchen Production for Vendor
        Route::get('kitchen', [VendorKitchenController::class, 'index']);
        Route::get('kitchen/current', [VendorKitchenController::class, 'current']);
        Route::get('kitchen/history', [VendorKitchenController::class, 'history']);
        Route::get('kitchen/live', [VendorKitchenController::class, 'live']);

        // Kitchen Analytics for Vendor
        Route::get('analytics', [KitchenAnalyticsController::class, 'vendorAnalytics']);

    });

    Route::prefix('admin')->middleware('role:admin')->group(function () {
        Route::get('announcements', [AdminAnnouncementController::class, 'index']);
        Route::post('announcements', [AdminAnnouncementController::class, 'store']);
        Route::put('announcements/{id}', [AdminAnnouncementController::class, 'update']);
        Route::delete('announcements/{id}', [AdminAnnouncementController::class, 'destroy']);
        Route::patch('announcements/{id}/restore', [AdminAnnouncementController::class, 'restore']);
        Route::get('users', [AdminController::class, 'users']);
        Route::put('users/{user}', [AdminController::class, 'updateUser']);
        Route::delete('users/{user}', [AdminController::class, 'deleteUser']);
        Route::get('vendors', [AdminController::class, 'vendors']);
        Route::get('vendors/trash', [AdminController::class, 'trashedVendors']);
        Route::put('vendors/{vendor}', [AdminController::class, 'updateVendor']);
        Route::patch('vendors/{id}/status', [AdminController::class, 'changeStatus']);
        Route::patch('vendors/{id}/restore', [AdminController::class, 'restoreVendor']);
        Route::delete('vendors/{vendor}', [AdminController::class, 'deleteVendor']);
        Route::get('reviews', [AdminReviewController::class, 'index']);
        Route::patch('reviews/{review}/moderation', [AdminReviewController::class, 'moderate']);
        Route::delete('reviews/{review}', [AdminReviewController::class, 'destroy']);
        Route::patch('reviews/{id}/restore', [AdminReviewController::class, 'restore']);
        Route::get('dashboard', [AdminController::class, 'dashboard']);

        // Admin Menu Management Routes
        Route::get('menus', [AdminMenuController::class, 'index']);
        Route::get('menus/{id}', [AdminMenuController::class, 'show']);
        Route::post('menus', [AdminMenuController::class, 'store']);
        Route::put('menus/{id}', [AdminMenuController::class, 'update']);
        Route::delete('menus/{id}', [AdminMenuController::class, 'destroy']);
        Route::patch('menus/{id}/status', [AdminMenuController::class, 'changeStatus']);

        // Ingredients CRUD
        Route::get('ingredients/search', [IngredientController::class, 'search']);
        Route::get('ingredients/lookup', [IngredientController::class, 'lookup']);
        Route::get('ingredient-categories', [IngredientController::class, 'categories']);
        Route::apiResource('ingredients', IngredientController::class);

        Route::get('recipe-suggestions/analytics', [RecipeSuggestionAdminController::class, 'analytics']);
        Route::get('recipe-templates', [RecipeSuggestionAdminController::class, 'templates']);
        Route::post('recipe-templates', [RecipeSuggestionAdminController::class, 'storeTemplate']);
        Route::put('recipe-templates/{template}', [RecipeSuggestionAdminController::class, 'reviseTemplate']);
        Route::patch('recipe-templates/{template}/approve', [RecipeSuggestionAdminController::class, 'approveTemplate']);
        Route::delete('recipe-templates/{template}', [RecipeSuggestionAdminController::class, 'archiveTemplate']);
        Route::get('menu-name-aliases', [RecipeSuggestionAdminController::class, 'aliases']);
        Route::post('menu-name-aliases', [RecipeSuggestionAdminController::class, 'storeAlias']);
        Route::put('menu-name-aliases/{alias}', [RecipeSuggestionAdminController::class, 'reviseAlias']);
        Route::patch('menu-name-aliases/{alias}/approve', [RecipeSuggestionAdminController::class, 'approveAlias']);
        Route::delete('menu-name-aliases/{alias}', [RecipeSuggestionAdminController::class, 'archiveAlias']);

        // Recipes CRUD & Actions
        Route::post('recipes/preview-nutrition', [RecipeController::class, 'previewNutrition']);
        Route::post('recipes/{recipe}/clone', [RecipeController::class, 'clone']);
        Route::get('recipes/{recipe}/ingredients', [RecipeController::class, 'getIngredients']);
        Route::apiResource('recipes', RecipeController::class);

        // Suppliers CRUD
        Route::apiResource('suppliers', SupplierController::class);

        // Warehouses CRUD
        Route::apiResource('warehouses', WarehouseController::class);

        // Inventory
        Route::get('inventory', [InventoryController::class, 'index']);
        Route::post('inventory/adjust', [InventoryController::class, 'adjust']);
        Route::post('inventory/transfer', [InventoryController::class, 'transfer']);
        Route::get('inventory/transactions', [InventoryController::class, 'transactions']);

        // Purchase Orders CRUD
        Route::post('purchase-orders/{purchase_order}/receive', [PurchaseOrderController::class, 'receive']);
        Route::apiResource('purchase-orders', PurchaseOrderController::class);

        // Kitchen Production for Admin
        Route::get('kitchen/dashboard', [AdminKitchenController::class, 'dashboard']);
        Route::get('kitchen/tickets', [AdminKitchenController::class, 'index']);
        Route::get('kitchen/tickets/{id}', [AdminKitchenController::class, 'show']);
        Route::patch('kitchen/tickets/{id}/accept', [AdminKitchenController::class, 'accept']);
        Route::patch('kitchen/tickets/{id}/cooking', [AdminKitchenController::class, 'cooking']);
        Route::patch('kitchen/tickets/{id}/ready', [AdminKitchenController::class, 'ready']);
        Route::patch('kitchen/tickets/{id}/served', [AdminKitchenController::class, 'served']);
        Route::patch('kitchen/tickets/{id}/cancel', [AdminKitchenController::class, 'cancel']);

        // Kitchen Analytics for Admin
        Route::get('analytics/kitchen', [KitchenAnalyticsController::class, 'kitchen']);
        Route::get('analytics/vendors', [KitchenAnalyticsController::class, 'vendors']);
        Route::get('analytics/stations', [KitchenAnalyticsController::class, 'stations']);
        Route::get('analytics/hourly', [KitchenAnalyticsController::class, 'hourly']);
        Route::get('analytics/trends', [KitchenAnalyticsController::class, 'trends']);
        Route::get('analytics/forecast', [KitchenAnalyticsController::class, 'forecast']);
        Route::get('analytics/leaderboards', [KitchenAnalyticsController::class, 'leaderboards']);

        // Admin Order Fulfillment
        Route::get('orders', [OrderFulfillmentController::class, 'indexAdmin']);
        Route::get('orders/{id}', [OrderFulfillmentController::class, 'showAdmin']);
        Route::get('orders/{id}/timeline', [OrderFulfillmentController::class, 'timeline']);
        Route::patch('orders/{id}/status', [OrderFulfillmentController::class, 'statusAdmin']);

    });

    // Business Intelligence (BI) Analytics & Reports routes
    Route::prefix('analytics')->group(function () {
        Route::get('dashboard', [AnalyticsController::class, 'dashboard']);
        Route::get('sales', [AnalyticsController::class, 'sales']);
        Route::get('vendors', [AnalyticsController::class, 'vendors']);
        Route::get('orders', [AnalyticsController::class, 'orders']);
        Route::get('inventory', [AnalyticsController::class, 'inventory']);
        Route::get('reviews', [AnalyticsController::class, 'reviews']);
        Route::get('payments', [AnalyticsController::class, 'payments']);
        Route::get('kitchen', [AnalyticsController::class, 'kitchen']);
        Route::get('recommendations', [AnalyticsController::class, 'recommendations']);
    });

    Route::prefix('reports')->group(function () {
        Route::get('sales', [AnalyticsController::class, 'reportSales']);
        Route::get('vendors', [AnalyticsController::class, 'reportVendors']);
        Route::get('kitchen', [AnalyticsController::class, 'reportKitchen']);
        Route::get('inventory', [AnalyticsController::class, 'reportInventory']);
    });
});
