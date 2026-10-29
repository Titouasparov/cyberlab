<?php

namespace App\Features\JobOffer\Application\UseCases;

use App\Features\JobOffer\Domain\Entities\JobOffer;
use App\Features\JobOffer\Domain\Exceptions\JobOfferNotFoundException;
use App\Features\JobOffer\Domain\Repositories\JobOfferRepositoryInterface;

final class GetJobOfferUseCase
{
    public function __construct(private JobOfferRepositoryInterface $offers) {}

    public function execute(int $id): JobOffer
    {
        return $this->offers->findById($id) ?? throw new JobOfferNotFoundException();
    }
}
