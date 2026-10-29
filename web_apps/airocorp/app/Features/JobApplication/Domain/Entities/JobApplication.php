<?php

namespace App\Features\JobApplication\Domain\Entities;

use App\Features\JobApplication\Domain\ValueObjects\ApplicationDetails;
use App\Features\JobOffer\Domain\Entities\JobOffer;
use App\Features\User\Domain\Entities\User;

final class JobApplication
{
    public function __construct(
        public readonly ?int $id,
        public readonly int $jobOfferId,
        public readonly int $userId,
        public readonly ApplicationDetails $details,
        public readonly ?JobOffer $jobOffer = null,
        public readonly ?\DateTimeImmutable $appliedAt = null,
        public readonly ?User $user = null
    ) {}
}
