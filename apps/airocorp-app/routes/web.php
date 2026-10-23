<?php

use App\Http\Controllers\ApplicationController;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\HomeController;
use App\Http\Controllers\AdminController;
use Illuminate\Support\Facades\Route;

Route::get('/', [HomeController::class, 'index'])->name('home');
Route::view('/about', 'about')->name('about');

Route::middleware('guest')->group(function () {
    Route::get('/register', [AuthController::class, 'showRegister'])->name('register');
    Route::post('/register', [AuthController::class, 'register']);
    Route::get('/login', [AuthController::class, 'showLogin'])->name('login');
    Route::post('/login', [AuthController::class, 'login']);
});

Route::middleware('auth')->group(function () {
    Route::post('/logout', [AuthController::class, 'logout'])->name('logout');
    Route::get('/applications', [ApplicationController::class, 'index'])->name('applications');
    Route::get('/jobs/{jobOffer}/apply', [ApplicationController::class, 'create'])->middleware('not.admin')->name('apply.form');
    Route::post('/jobs/{jobOffer}/apply', [ApplicationController::class, 'store'])
        ->middleware('not.admin')
        ->name('apply');
});

Route::prefix('admin')->middleware(['auth', 'admin'])->controller(AdminController::class)->group(function () {
    
    Route::get('/dashboard', 'index')->name('admin.dashboard');
    Route::get('/applications',('application'))->name('admin.applications');
    Route::get('/users', 'users')->name('admin.users');

});