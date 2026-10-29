<?php

namespace App\Features\JobApplication\Application\UseCases;

use App\Features\JobApplication\Domain\Entities\JobApplication;
use App\Features\JobApplication\Domain\Repositories\JobApplicationRepositoryInterface;

final class ListAllUserApplicationsUseCase
{
    public function __construct(private JobApplicationRepositoryInterface $applications) {}

    /** @return JobApplication[] */
    public function execute(): array
    {
        return $this->applications->getAll();
    }
}
