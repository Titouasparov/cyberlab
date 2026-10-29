<?php

namespace App\Features\JobOffer\Infrastructure\Repositories;

use App\Features\JobOffer\Domain\Entities\JobOffer;
use App\Features\JobOffer\Domain\Repositories\JobOfferRepositoryInterface;
use App\Features\JobOffer\Infrastructure\Models\JobOffer as Model;

final class EloquentJobOfferRepository implements JobOfferRepositoryInterface
{
    public function all(): array
    {
        return Model::orderBy('title')->get()
            ->map(fn (Model $m) => $this->toEntity($m))
            ->all();
    }

    public function findById(int $id): ?JobOffer
    {
        $m = Model::find($id);

        return $m ? $this->toEntity($m) : null;
    }

    private function toEntity(Model $m): JobOffer
    {
        return new JobOffer($m->id, $m->title, $m->description);
    }
}
