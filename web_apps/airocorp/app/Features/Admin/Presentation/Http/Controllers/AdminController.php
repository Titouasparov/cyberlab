<?php

namespace App\Features\Admin\Presentation\Http\Controllers;

use Illuminate\Http\Request;
use App\Features\JobApplication\Application\UseCases\ListAllUserApplicationsUseCase;

class AdminController

{
    function index(Request $request){
        if (!$request->has('page')) {
            return redirect()->route('admin.dashboard', ['page' => 'welcome.php']);
        }


        return view('admin::dashboard');
    }

    function application(Request $request, ListAllUserApplicationsUseCase $usecase){
        $jobApplications = $usecase->execute();
        return view('admin::applications',compact('jobApplications'));
    }
}
