<?php

namespace App\Infrastructure\Database\Repositories;

use App\Domain\JobOffer\Entities\JobOffer;
use App\Domain\JobOffer\Repositories\JobOfferRepositoryInterface;
use App\Models\JobOffer as Model;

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
