<?php

namespace App\Features\User;

use App\Features\User\Domain\Repositories\UserRepositoryInterface;
use App\Features\User\Infrastructure\Repositories\EloquentUserRepository;
use Illuminate\Support\ServiceProvider;
use Illuminate\Support\Facades\Route;

final class UserServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(UserRepositoryInterface::class, EloquentUserRepository::class);
    }

    public function boot(): void
    {
        $this->loadViewsFrom(__DIR__.'/Presentation/Views', 'user');
        Route::middleware('web')->group(fn () => $this->loadRoutesFrom(__DIR__.'/Presentation/Http/routes.php'));
    }
}
