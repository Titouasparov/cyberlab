<?php

namespace App\Application\UseCases\JobOffer;

use App\Domain\JobOffer\Entities\JobOffer;
use App\Domain\JobOffer\Repositories\JobOfferRepositoryInterface;

final class ListJobOffersUseCase
{
    public function __construct(private JobOfferRepositoryInterface $offers) {}

    /** @return JobOffer[] */
    public function execute(): array
    {
        return $this->offers->all();
    }
}
