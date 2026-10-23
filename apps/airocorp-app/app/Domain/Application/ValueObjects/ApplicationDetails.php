<?php

namespace App\Domain\Application\ValueObjects;

use App\Domain\Application\Enums\ApplicationState;

final class ApplicationDetails
{
    public function __construct(
        public readonly ApplicationState $state,
        public readonly string $resumePath,
        public readonly string $motivationLetter,
    ) {}
}
