<?php

namespace App\Shared;

use Illuminate\Support\Facades\Blade;
use Illuminate\Support\ServiceProvider;
use Illuminate\Support\Facades\Route;

final class SharedServiceProvider extends ServiceProvider
{
    public function boot(): void
    {
        $this->loadViewsFrom(__DIR__.'/Presentation/Views', 'shared');
        // <x-card>, <x-error-page> : composants anonymes partagés
        Blade::anonymousComponentPath(__DIR__.'/Presentation/Views/components');
        Route::view('/about', 'shared::about')->name('about');
    }
}
