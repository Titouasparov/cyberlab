<?php

namespace App\Domain\JobOffer\Exceptions;

final class JobOfferNotFoundException extends \DomainException
{
    public function __construct()
    {
        parent::__construct('This job offer does not exist.');
    }
}
