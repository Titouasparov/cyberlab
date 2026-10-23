<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Application\UseCases\Application\ListAllUserApplicationsUseCase;

class AdminController

{
    function index(Request $request){
        if (!$request->has('page')) {
            return redirect()->route('admin.dashboard', ['page' => 'welcome.php']);
        }


        return view('admin.dashboard');
    }

    function application(Request $request, ListAllUserApplicationsUseCase $usecase){
        $jobApplications = $usecase->execute();
        return view('admin.applications',compact('jobApplications'));
    }
}
