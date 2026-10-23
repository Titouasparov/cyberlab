<?php

namespace App\Http\Controllers;

use App\Application\UseCases\Application\ApplyToJobOfferUseCase;
use App\Application\UseCases\Application\ListUserApplicationsUseCase;
use App\Application\UseCases\JobOffer\GetJobOfferUseCase;
use App\Domain\Application\Exceptions\AlreadyAppliedException;
use App\Domain\JobOffer\Exceptions\JobOfferNotFoundException;
use Illuminate\Http\Request;

final class ApplicationController
{
    public function index(Request $request, ListUserApplicationsUseCase $useCase)
    {
        return view('applications.index', [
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

        return view('applications.create', ['offer' => $offer]);
    }

    public function store(Request $request, int $jobOffer, ApplyToJobOfferUseCase $useCase)
    {
        $data = $request->validate([
            'resume' => ['required', 'file', 'mimes:pdf,doc,docx', 'max:4096'],
            'motivation_letter' => ['required', 'string', 'min:1', 'max:5000'],
        ]);

        try {
            $userId = request()->user()->id;
            $originalName = $request->file('resume')->getClientOriginalName();
            $path = $request->file('resume')->storeAs('resumes/' . $userId, $originalName, 'local');
            $useCase->execute($request->user()->id, $jobOffer, $path, $data['motivation_letter']);
        } catch (AlreadyAppliedException $e) {
            return redirect()->route('applications')->withErrors(['apply' => $e->getMessage()]);
        } catch (JobOfferNotFoundException) {
            abort(404);
        }

        return redirect()->route('applications')->with('success', 'Application submitted. Good luck!');
    }
}
