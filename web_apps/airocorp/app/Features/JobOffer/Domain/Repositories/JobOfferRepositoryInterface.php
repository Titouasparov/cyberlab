<?php

namespace App\Features\JobOffer\Domain\Repositories;

use App\Features\JobOffer\Domain\Entities\JobOffer;

interface JobOfferRepositoryInterface
{
    /** @return JobOffer[] */
    public function all(): array;

    public function findById(int $id): ?JobOffer;
}
