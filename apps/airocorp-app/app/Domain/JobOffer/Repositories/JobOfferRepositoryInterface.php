<?php

namespace App\Domain\JobOffer\Repositories;

use App\Domain\JobOffer\Entities\JobOffer;

interface JobOfferRepositoryInterface
{
    /** @return JobOffer[] */
    public function all(): array;

    public function findById(int $id): ?JobOffer;
}
