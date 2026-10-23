<?php

namespace App\Http\Controllers;

use App\Application\UseCases\JobOffer\ListJobOffersUseCase;
use App\Application\UseCases\Application\ListUserApplicationsUseCase;
use Illuminate\Http\Request;



final class HomeController
{
    public function index(
        Request $request, 
        ListJobOffersUseCase $useCase, 
        ListUserApplicationsUseCase $appliedJobOffersUseCase
        ){ 
        $appliedOfferIds = [];

        if ($user = $request->user()) {
            $applications = $appliedJobOffersUseCase->execute($user->id);
            $appliedOfferIds = array_map(fn($app) => $app->jobOfferId, $applications);
        }

        return view('home', [
            'offers' => $useCase->execute(), 
            'appliedOfferIds' => $appliedOfferIds
        ]);
    }
}
