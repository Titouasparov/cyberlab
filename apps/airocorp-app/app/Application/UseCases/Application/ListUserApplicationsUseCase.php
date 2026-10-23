<?php

namespace App\Application\UseCases\Application;

use App\Domain\Application\Entities\JobApplication;
use App\Domain\Application\Repositories\JobApplicationRepositoryInterface;

final class ListUserApplicationsUseCase
{
    public function __construct(private JobApplicationRepositoryInterface $applications) {}

    /** @return JobApplication[] */
    public function execute(int $userId): array
    {
        return $this->applications->findByUser($userId);
    }
}
