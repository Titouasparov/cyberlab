<?php

namespace App\Features\JobApplication\Infrastructure\Repositories;

use App\Features\JobApplication\Domain\Entities\JobApplication;
use App\Features\JobApplication\Domain\Enums\ApplicationState;
use App\Features\JobApplication\Domain\Repositories\JobApplicationRepositoryInterface;
use App\Features\JobApplication\Domain\ValueObjects\ApplicationDetails;
use App\Features\JobOffer\Domain\Entities\JobOffer;
use App\Features\User\Domain\Entities\User;

use App\Features\JobApplication\Infrastructure\Models\JobApplication as Model;
use Override;

final class EloquentJobApplicationRepository implements JobApplicationRepositoryInterface
{
    public function exists(int $jobOfferId, int $userId): bool
    {
        return Model::where('job_offer_id', $jobOfferId)
            ->where('user_id', $userId)
            ->exists();
    }

    public function save(JobApplication $a): JobApplication
    {
        $m = Model::create([
            'job_offer_id' => $a->jobOfferId,
            'user_id' => $a->userId,
            'state' => $a->details->state->value,
            'resume_path' => $a->details->resumePath,
            'motivation_letter' => $a->details->motivationLetter,
        ]);

        return $this->toEntity($m);
    }

    public function findByUser(int $userId): array
    {
        return Model::with('jobOffer')
            ->where('user_id', $userId)
            ->latest()
            ->get()
            ->map(fn (Model $m) => $this->toEntity($m))
            ->all();
    }

    private function toEntity(Model $m): JobApplication
    {
        $offer = $m->relationLoaded('jobOffer') && $m->jobOffer
            ? new JobOffer($m->jobOffer->id, $m->jobOffer->title, $m->jobOffer->description)
            : null;
        
        $user = $m->relationLoaded('user') && $m->user
            ? new User(
                id: $m->user->id,
                name: $m->user->name,
                email: $m->user->email,
                isAdmin: (bool) $m->user->isAdmin,
                profilePicture: $m->user->profile_picture,
            )
            : null;

        return new JobApplication(
            $m->id,
            $m->job_offer_id,
            $m->user_id,
            new ApplicationDetails(ApplicationState::from($m->state), $m->resume_path, $m->motivation_letter),
            $offer,
            $m->created_at?->toDateTimeImmutable(),
            $user,
        );
    }

    #[Override]
    public function getAll(): array
    {
        return Model::with(['jobOffer', 'user'])
        ->latest()
        ->get()
        ->map(fn (Model $m) => $this->toEntity($m))
        ->all();
    }
}
