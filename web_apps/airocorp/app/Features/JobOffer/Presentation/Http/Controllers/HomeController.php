<?php

namespace App\Features\JobOffer\Presentation\Http\Controllers;

use App\Features\JobOffer\Application\UseCases\ListJobOffersUseCase;
use App\Features\JobApplication\Application\UseCases\ListUserApplicationsUseCase;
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

        return view('job-offer::home', [
            'offers' => $useCase->execute(), 
            'appliedOfferIds' => $appliedOfferIds
        ]);
    }
}
