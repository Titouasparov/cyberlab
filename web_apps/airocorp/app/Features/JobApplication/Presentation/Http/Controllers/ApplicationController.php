<?php

namespace App\Features\JobApplication\Presentation\Http\Controllers;

use App\Features\JobApplication\Application\UseCases\ApplyToJobOfferUseCase;
use App\Features\JobApplication\Application\UseCases\ListUserApplicationsUseCase;
use App\Features\JobOffer\Application\UseCases\GetJobOfferUseCase;
use App\Features\JobApplication\Domain\Exceptions\AlreadyAppliedException;
use App\Features\JobOffer\Domain\Exceptions\JobOfferNotFoundException;
use Illuminate\Http\Request;

final class ApplicationController
{
    public function index(Request $request, ListUserApplicationsUseCase $useCase)
    {
        return view('job-application::index', [
            'applications' => $useCase->execute($request->user()->id),
        ]);
    }

    public function create(int $jobOffer, GetJobOfferUseCase $useCase)
    {
        try {
            $offer = $useCase->execute($jobOffer);
        } catch (JobOfferNotFoundException) {
            abort(404);
        }

        return view('job-application::create', ['offer' => $offer]);
    }

    public function store(Request $request, int $jobOffer, ApplyToJobOfferUseCase $useCase)
    {
        $data = $request->validate([
            'resume' => ['required', 'file', 'mimes:pdf,doc,docx', 'max:4096'],
            'motivation_letter' => ['required', 'string', 'min:1', 'max:5000'],
        ]);

        try {
            $userId = $request->user()->id;


            $useCase->execute(
                userId: $userId,
                jobOfferId: $jobOffer,
                resumeFile: $request->file('resume'),
                motivationLetter: $data['motivation_letter']
            );

        } catch (AlreadyAppliedException $e) {
            return redirect()->route('applications')->withErrors(['apply' => $e->getMessage()]);
        } catch (JobOfferNotFoundException) {
            abort(404);
        }

        return redirect()->route('applications')->with('success', 'Application submitted. Good luck!');
    }
}
