<?php

namespace App\Features\User\Domain\Services;

interface PasswordHasherInterface
{
    public function hash(string $plainPassword): string;
}
