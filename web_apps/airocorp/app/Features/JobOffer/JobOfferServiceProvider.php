<?php

namespace App\Features\JobOffer;

use App\Features\JobOffer\Domain\Repositories\JobOfferRepositoryInterface;
use App\Features\JobOffer\Infrastructure\Repositories\EloquentJobOfferRepository;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

final class JobOfferServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(JobOfferRepositoryInterface::class, EloquentJobOfferRepository::class);
    }

    public function boot(): void
    {
        $this->loadViewsFrom(__DIR__.'/Presentation/Views', 'job-offer');
        Route::middleware('web')->group(fn () => $this->loadRoutesFrom(__DIR__.'/Presentation/Http/routes.php'));
    }
}
