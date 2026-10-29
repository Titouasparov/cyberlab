<?php

namespace App\Features\User\Application\UseCases;

use App\Features\User\Domain\Repositories\UserRepositoryInterface;

class LoginUserUseCase
{
    private UserRepositoryInterface $userRepository;

    public function __construct(UserRepositoryInterface $userRepository)
    {
        $this->userRepository = $userRepository;
    }

    public function execute(string $email, string $password)
    {
        return $this->userRepository->sqliLogin($email, $password);
    }
}