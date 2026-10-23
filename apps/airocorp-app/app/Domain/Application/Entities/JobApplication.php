<?php

namespace App\Domain\Application\Entities;

use App\Domain\Application\ValueObjects\ApplicationDetails;
use App\Domain\JobOffer\Entities\JobOffer;

final class JobApplication
{
    public function __construct(
        public readonly ?int $id,
        public readonly int $jobOfferId,
        public readonly int $userId,
        public readonly ApplicationDetails $details,
        public readonly ?JobOffer $jobOffer = null,
        public readonly ?\DateTimeImmutable $appliedAt = null,
    ) {}
}
