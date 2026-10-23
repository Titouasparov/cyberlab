<?php

namespace App\Domain\Application\Repositories;

use App\Domain\Application\Entities\JobApplication;

interface JobApplicationRepositoryInterface
{
    public function exists(int $jobOfferId, int $userId): bool;

    public function save(JobApplication $application): JobApplication;

    /** @return JobApplication[] */
    public function findByUser(int $userId): array;

    public function getAll(): array;
}
