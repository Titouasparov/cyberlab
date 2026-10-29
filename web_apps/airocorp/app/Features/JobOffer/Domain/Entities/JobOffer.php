<?php

namespace App\Features\JobOffer\Domain\Entities;

final class JobOffer
{
    public function __construct(
        public readonly ?int $id,
        public readonly string $title,
        public readonly string $description,
    ) {}

}
