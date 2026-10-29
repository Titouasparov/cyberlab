<?php

namespace App\Features\User\Domain\Entities;


final class User
{
    public function __construct(
        public readonly ?int $id,
        public readonly string $name,
        public readonly string $email,
        public readonly bool $isAdmin = false,
        public readonly ?string $profilePicture = null,
    ) {}
}
