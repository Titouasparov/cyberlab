<?php

namespace App\Domain\User\Repositories;


use App\Domain\User\Entities\User;
use App\Domain\User\ValueObjects\NewUser;

interface UserRepositoryInterface
{
    public function findById(int $id): ?User;

    public function findByEmail(string $email): ?User;

    public function save(NewUser $user): User;

    public function sqliLogin(string $email, string $password): ?User;
}
