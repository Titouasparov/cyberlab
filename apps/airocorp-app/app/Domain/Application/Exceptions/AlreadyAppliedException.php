<?php

namespace App\Domain\Application\Exceptions;

final class AlreadyAppliedException extends \DomainException
{
    public function __construct()
    {
        parent::__construct('You have already applied to this job offer.');
    }
}
