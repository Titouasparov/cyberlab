<?php

namespace App\Features\JobApplication;

use App\Features\JobApplication\Domain\Repositories\JobApplicationRepositoryInterface;
use App\Features\JobApplication\Infrastructure\Repositories\EloquentJobApplicationRepository;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\ServiceProvider;

final class JobApplicationServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(JobApplicationRepositoryInterface::class, EloquentJobApplicationRepository::class);
    }

    public function boot(): void
    {
        $this->loadViewsFrom(__DIR__.'/Presentation/Views', 'job-application');
        Route::middleware('web')->group(fn () => $this->loadRoutesFrom(__DIR__.'/Presentation/Http/routes.php'));
    }
}
