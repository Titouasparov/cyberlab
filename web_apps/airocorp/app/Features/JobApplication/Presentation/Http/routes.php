<?php

use App\Features\JobApplication\Presentation\Http\Controllers\ApplicationController;
use Illuminate\Support\Facades\Route;

Route::middleware('auth')->group(function () {
    Route::get('/applications', [ApplicationController::class, 'index'])->name('applications');
    Route::get('/jobs/{jobOffer}/apply', [ApplicationController::class, 'create'])->middleware('not.admin')->name('apply.form');
    Route::post('/jobs/{jobOffer}/apply', [ApplicationController::class, 'store'])
        ->middleware('not.admin')
        ->name('apply');
});
