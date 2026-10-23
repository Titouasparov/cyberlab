<?php

namespace App\Infrastructure\Providers;

use App\Domain\Application\Repositories\JobApplicationRepositoryInterface;
use App\Domain\JobOffer\Repositories\JobOfferRepositoryInterface;
use App\Domain\User\Repositories\UserRepositoryInterface;
use App\Infrastructure\Database\Repositories\EloquentJobApplicationRepository;
use App\Infrastructure\Database\Repositories\EloquentJobOfferRepository;
use App\Infrastructure\Database\Repositories\EloquentUserRepository;
use Illuminate\Support\ServiceProvider;

class DomainServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(UserRepositoryInterface::class, EloquentUserRepository::class);
        $this->app->bind(JobOfferRepositoryInterface::class, EloquentJobOfferRepository::class);
        $this->app->bind(JobApplicationRepositoryInterface::class, EloquentJobApplicationRepository::class);
    }
}
