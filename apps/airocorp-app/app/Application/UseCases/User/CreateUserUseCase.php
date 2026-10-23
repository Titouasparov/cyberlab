<?php

namespace App\Application\UseCases\User;

use App\Domain\User\Entities\User;
use App\Domain\User\Repositories\UserRepositoryInterface;

final class CreateUserUseCase
{
    public function __construct(
        private UserRepositoryInterface $users,
    ) {}

    public function execute(string $name, string $email, string $plainPassword, ?string $profilePicture = null): User
    {
        if ($this->users->findByEmail($email) !== null) {
            throw new \DomainException('This email is already registered.');
        }

        return $this->users->save(new User(
            id: null,
            name: $name,
            email: $email,
            password: $plainPassword,
            isAdmin: false,
            profilePicture: $profilePicture,
        ));
    }
}
