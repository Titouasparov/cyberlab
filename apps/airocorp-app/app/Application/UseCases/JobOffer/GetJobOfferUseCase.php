<?php

namespace App\Application\UseCases\JobOffer;

use App\Domain\JobOffer\Entities\JobOffer;
use App\Domain\JobOffer\Exceptions\JobOfferNotFoundException;
use App\Domain\JobOffer\Repositories\JobOfferRepositoryInterface;

final class GetJobOfferUseCase
{
    public function __construct(private JobOfferRepositoryInterface $offers) {}

    public function execute(int $id): JobOffer
    {
        return $this->offers->findById($id) ?? throw new JobOfferNotFoundException();
    }
}
