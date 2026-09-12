<?php

namespace App\Providers;

use App\Events\KitchenTicketCreated;
use App\Events\KitchenTicketDeleted;
use App\Events\KitchenTicketUpdated;
use App\Listeners\NotifyAdminDashboard;
use App\Listeners\NotifyVendor;
use App\Listeners\UpdateEstimatedWaitingTime;
use App\Repositories\Contracts\CartRepositoryInterface;
use App\Repositories\Contracts\HealthProfileRepositoryInterface;
use App\Repositories\Contracts\IngredientCategoryRepositoryInterface;
use App\Repositories\Contracts\IngredientRepositoryInterface;
use App\Repositories\Contracts\InventoryRepositoryInterface;
use App\Repositories\Contracts\KitchenMetricsRepositoryInterface;
use App\Repositories\Contracts\MeasurementUnitRepositoryInterface;
use App\Repositories\Contracts\MenuRepositoryInterface;
use App\Repositories\Contracts\OrderRepositoryInterface;
use App\Repositories\Contracts\PromotionRepositoryInterface;
use App\Repositories\Contracts\PurchaseOrderRepositoryInterface;
use App\Repositories\Contracts\RecipeRepositoryInterface;
use App\Repositories\Contracts\RecommendationRepositoryInterface;
use App\Repositories\Contracts\SupplierRepositoryInterface;
use App\Repositories\Contracts\UserRepositoryInterface;
use App\Repositories\Contracts\VendorMenuOptionRepositoryInterface;
use App\Repositories\Contracts\VendorRepositoryInterface;
use App\Repositories\Contracts\WarehouseRepositoryInterface;
use App\Repositories\CustomerActivityRepository;
use App\Repositories\CustomerProfileRepository;
use App\Repositories\Eloquent\CartRepository;
use App\Repositories\Eloquent\HealthProfileRepository;
use App\Repositories\Eloquent\IngredientCategoryRepository;
use App\Repositories\Eloquent\IngredientRepository;
use App\Repositories\Eloquent\InventoryRepository;
use App\Repositories\Eloquent\KitchenMetricsRepository;
use App\Repositories\Eloquent\MeasurementUnitRepository;
use App\Repositories\Eloquent\MenuRepository;
use App\Repositories\Eloquent\OrderRepository;
use App\Repositories\Eloquent\PromotionRepository;
use App\Repositories\Eloquent\PurchaseOrderRepository;
use App\Repositories\Eloquent\RecipeRepository;
use App\Repositories\Eloquent\RecommendationRepository;
use App\Repositories\Eloquent\SupplierRepository;
use App\Repositories\Eloquent\UserRepository;
use App\Repositories\Eloquent\VendorMenuOptionRepository;
use App\Repositories\Eloquent\VendorRepository;
use App\Repositories\Eloquent\WarehouseRepository;
use App\Repositories\Interfaces\CustomerActivityRepositoryInterface;
use App\Repositories\Interfaces\CustomerProfileRepositoryInterface;
use App\Repositories\Interfaces\RewardRepositoryInterface;
use App\Repositories\RewardRepository;
use App\Services\Payments\DummyProvider;
use App\Services\Payments\EasySlipVerificationProvider;
use App\Services\Payments\PaymentProviderInterface;
use App\Services\Payments\SlipVerificationProviderInterface;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        $this->app->bind(
            UserRepositoryInterface::class,
            UserRepository::class
        );
        $this->app->bind(
            HealthProfileRepositoryInterface::class,
            HealthProfileRepository::class
        );
        $this->app->bind(
            VendorRepositoryInterface::class,
            VendorRepository::class
        );
        $this->app->bind(
            MenuRepositoryInterface::class,
            MenuRepository::class
        );
        $this->app->bind(
            OrderRepositoryInterface::class,
            OrderRepository::class
        );
        $this->app->bind(
            RecommendationRepositoryInterface::class,
            RecommendationRepository::class
        );
        $this->app->bind(
            VendorMenuOptionRepositoryInterface::class,
            VendorMenuOptionRepository::class
        );
        $this->app->bind(
            IngredientRepositoryInterface::class,
            IngredientRepository::class
        );
        $this->app->bind(
            RecipeRepositoryInterface::class,
            RecipeRepository::class
        );
        $this->app->bind(
            MeasurementUnitRepositoryInterface::class,
            MeasurementUnitRepository::class
        );
        $this->app->bind(
            IngredientCategoryRepositoryInterface::class,
            IngredientCategoryRepository::class
        );
        $this->app->bind(
            WarehouseRepositoryInterface::class,
            WarehouseRepository::class
        );
        $this->app->bind(
            SupplierRepositoryInterface::class,
            SupplierRepository::class
        );
        $this->app->bind(
            InventoryRepositoryInterface::class,
            InventoryRepository::class
        );
        $this->app->bind(
            PurchaseOrderRepositoryInterface::class,
            PurchaseOrderRepository::class
        );
        $this->app->bind(
            KitchenMetricsRepositoryInterface::class,
            KitchenMetricsRepository::class
        );
        $this->app->bind(
            CartRepositoryInterface::class,
            CartRepository::class
        );
        $this->app->bind(
            PromotionRepositoryInterface::class,
            PromotionRepository::class
        );
        $this->app->bind(
            CustomerProfileRepositoryInterface::class,
            CustomerProfileRepository::class
        );
        $this->app->bind(
            CustomerActivityRepositoryInterface::class,
            CustomerActivityRepository::class
        );
        $this->app->bind(
            RewardRepositoryInterface::class,
            RewardRepository::class
        );
        $this->app->singleton(
            PaymentProviderInterface::class,
            DummyProvider::class
        );
        // Image-only development verification must never confirm a real payment.
        $this->app->singleton(SlipVerificationProviderInterface::class, EasySlipVerificationProvider::class);
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        Event::listen(
            KitchenTicketCreated::class,
            UpdateEstimatedWaitingTime::class
        );
        Event::listen(
            KitchenTicketCreated::class,
            NotifyVendor::class
        );
        Event::listen(
            KitchenTicketCreated::class,
            NotifyAdminDashboard::class
        );

        Event::listen(
            KitchenTicketUpdated::class,
            UpdateEstimatedWaitingTime::class
        );
        Event::listen(
            KitchenTicketUpdated::class,
            NotifyVendor::class
        );
        Event::listen(
            KitchenTicketUpdated::class,
            NotifyAdminDashboard::class
        );

        Event::listen(
            KitchenTicketDeleted::class,
            UpdateEstimatedWaitingTime::class
        );
        Event::listen(
            KitchenTicketDeleted::class,
            NotifyVendor::class
        );
        Event::listen(
            KitchenTicketDeleted::class,
            NotifyAdminDashboard::class
        );
    }
}
