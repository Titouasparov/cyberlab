<?php

namespace App\Features\JobApplication\Application\UseCases;

use App\Features\JobApplication\Domain\Entities\JobApplication;
use App\Features\JobApplication\Domain\Enums\ApplicationState;
use App\Features\JobApplication\Domain\Exceptions\AlreadyAppliedException;
use App\Features\JobApplication\Domain\Repositories\JobApplicationRepositoryInterface;
use App\Features\JobApplication\Domain\ValueObjects\ApplicationDetails;
use App\Features\JobOffer\Domain\Exceptions\JobOfferNotFoundException;
use App\Features\JobOffer\Domain\Repositories\JobOfferRepositoryInterface;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;

final class ApplyToJobOfferUseCase
{
    public function __construct(
        private JobApplicationRepositoryInterface $applications,
        private JobOfferRepositoryInterface $offers,
    ) {}

    public function execute(int $userId, int $jobOfferId, string $motivationLetter, UploadedFile $resumeFile): JobApplication
    {
        // 1. Validation des règles métiers
        if ($this->offers->findById($jobOfferId) === null) {
            throw new JobOfferNotFoundException();
        }

        if ($this->applications->exists($jobOfferId, $userId)) {
            throw new AlreadyAppliedException();
        }

        $originalName = time() . '_' . $resumeFile->getClientOriginalName();
        $resumePath = $resumeFile->storeAs('resumes/' . $userId, $originalName, 'public');

        return $this->applications->save(new JobApplication(
            null,
            $jobOfferId,
            $userId,
            new ApplicationDetails(ApplicationState::Pending, $resumePath, $motivationLetter),
        ));
    }
}