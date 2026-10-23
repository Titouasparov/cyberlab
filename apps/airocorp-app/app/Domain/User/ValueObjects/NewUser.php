<?php
// app/Domain/User/ValueObjects/NewUser.php  (entrée du repository)
namespace App\Domain\User\ValueObjects;

final class NewUser
{
    public function __construct(
        public readonly string $name,
        public readonly string $email,
        public readonly string $hashedPassword,
        public readonly ?string $profilePicture = null,
    ) {}
}