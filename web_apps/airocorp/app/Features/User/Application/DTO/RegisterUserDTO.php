<?php

namespace App\Features\User\Application\DTO;

final class RegisterUserDTO
{
    public function __construct(
        public readonly string $name,
        public readonly string $email,
        public readonly string $password,
        public readonly ?string $profilePicture = null,
    ) {}
}