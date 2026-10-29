<?php

namespace App\Features\JobOffer\Domain\Exceptions;

final class JobOfferNotFoundException extends \DomainException
{
    public function __construct()
    {
        parent::__construct('This job offer does not exist.');
    }
}
