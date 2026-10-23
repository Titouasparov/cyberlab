<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;

class AdminController
{
    function index(Request $request){
        if (!$request->has('page')) {
            return redirect()->route('admin.dashboard', ['page' => 'welcome.php']);
        }


        return view('admin.dashboard');
    }

    function application(Request $request){
        return view('admin.applications');
    }
}
