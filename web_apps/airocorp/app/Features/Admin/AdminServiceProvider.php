<?php

namespace App\Features\Admin;

use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

final class AdminServiceProvider extends ServiceProvider
{
    public function boot(): void
    {
        $this->loadViewsFrom(__DIR__.'/Presentation/Views', 'admin');
        Route::middleware('web')->group(fn () => $this->loadRoutesFrom(__DIR__.'/Presentation/Http/routes.php'));
    }
}
