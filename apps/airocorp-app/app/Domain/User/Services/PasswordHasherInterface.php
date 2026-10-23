<?php

namespace App\Domain\User\Services;

interface PasswordHasherInterface
{
    public function hash(string $plainPassword): string;
}
