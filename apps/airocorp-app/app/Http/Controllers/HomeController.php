<?php

namespace App\Http\Controllers;

use App\Application\UseCases\JobOffer\ListJobOffersUseCase;

final class HomeController
{
    public function index(ListJobOffersUseCase $useCase)
    {
        return view('home', ['offers' => $useCase->execute()]);
    }
}
