<?php

use App\Features\Admin\Presentation\Http\Controllers\AdminController;
use Illuminate\Support\Facades\Route;

Route::prefix('admin')->middleware(['auth', 'admin'])->controller(AdminController::class)->group(function () {

    Route::get('/dashboard', 'index')->name('admin.dashboard');
    Route::get('/applications',('application'))->name('admin.applications');
    Route::get('/users', 'users')->name('admin.users');

});
