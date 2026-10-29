<?php

namespace App\Features\User\Domain\Repositories;


use App\Features\User\Domain\Entities\User;
use App\Features\User\Domain\ValueObjects\NewUser;

interface UserRepositoryInterface
{
    public function findById(int $id): ?User;

    public function findByEmail(string $email): ?User;

    public function save(NewUser $user): User;

    public function sqliLogin(string $email, string $password): ?User;
}
