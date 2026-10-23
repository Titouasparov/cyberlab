<?php

namespace App\Application\UseCases\Application;

use App\Domain\Application\Entities\JobApplication;
use App\Domain\Application\Enums\ApplicationState;
use App\Domain\Application\Exceptions\AlreadyAppliedException;
use App\Domain\Application\Repositories\JobApplicationRepositoryInterface;
use App\Domain\Application\ValueObjects\ApplicationDetails;
use App\Domain\JobOffer\Exceptions\JobOfferNotFoundException;
use App\Domain\JobOffer\Repositories\JobOfferRepositoryInterface;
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