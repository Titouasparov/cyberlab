<?php

namespace App\Features\JobApplication\Application\UseCases;

use App\Features\JobApplication\Domain\Entities\JobApplication;
use App\Features\JobApplication\Domain\Repositories\JobApplicationRepositoryInterface;

final class ListUserApplicationsUseCase
{
    public function __construct(private JobApplicationRepositoryInterface $applications) {}

    /** @return JobApplication[] */
    public function execute(int $userId): array
    {
        return $this->applications->findByUser($userId);
    }
}
