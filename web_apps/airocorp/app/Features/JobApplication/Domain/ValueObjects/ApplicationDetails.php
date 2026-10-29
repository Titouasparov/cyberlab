<?php

namespace App\Features\JobApplication\Domain\ValueObjects;

use App\Features\JobApplication\Domain\Enums\ApplicationState;

final class ApplicationDetails
{
    public function __construct(
        public readonly ApplicationState $state,
        public readonly string $resumePath,
        public readonly string $motivationLetter,
    ) {}
}
