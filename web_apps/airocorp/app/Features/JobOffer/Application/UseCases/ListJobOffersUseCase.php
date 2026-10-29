<?php

namespace App\Features\JobOffer\Application\UseCases;

use App\Features\JobOffer\Domain\Entities\JobOffer;
use App\Features\JobOffer\Domain\Repositories\JobOfferRepositoryInterface;

final class ListJobOffersUseCase
{
    public function __construct(private JobOfferRepositoryInterface $offers) {}

    /** @return JobOffer[] */
    public function execute(): array
    {
        return $this->offers->all();
    }
}
