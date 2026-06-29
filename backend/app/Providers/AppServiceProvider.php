<?php

namespace App\Providers;

use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        $this->app->bind(
            \App\Repositories\Contracts\UserRepositoryInterface::class,
            \App\Repositories\Eloquent\UserRepository::class
        );
        $this->app->bind(
            \App\Repositories\Contracts\HealthProfileRepositoryInterface::class,
            \App\Repositories\Eloquent\HealthProfileRepository::class
        );
        $this->app->bind(
            \App\Repositories\Contracts\VendorRepositoryInterface::class,
            \App\Repositories\Eloquent\VendorRepository::class
        );
        $this->app->bind(
            \App\Repositories\Contracts\MenuRepositoryInterface::class,
            \App\Repositories\Eloquent\MenuRepository::class
        );
        $this->app->bind(
            \App\Repositories\Contracts\OrderRepositoryInterface::class,
            \App\Repositories\Eloquent\OrderRepository::class
        );
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        //
    }
}
