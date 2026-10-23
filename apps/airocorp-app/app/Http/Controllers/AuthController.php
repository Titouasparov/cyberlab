<?php

namespace App\Http\Controllers;

use App\Application\UseCases\User\CreateUserUseCase;
use App\Application\UseCases\User\LoginUserUseCase;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;

final class AuthController
{
    public function showRegister()
    {
        return view('auth.register');
    }

    public function register(Request $request, CreateUserUseCase $useCase)
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
            'profile_picture' => ['nullable', 'image', 'max:2048'],
        ]);

        $picture = $request->file('profile_picture')?->store('profile-pictures', 'public');

        try {
            $user = $useCase->execute($data['name'], $data['email'], $data['password'], $picture);
        } catch (\DomainException $e) {
            return back()->withInput($request->except('password', 'password_confirmation'))
                ->withErrors(['email' => $e->getMessage()]);
        }

        Auth::loginUsingId($user->id);
        $request->session()->regenerate();


        return redirect()->route('home')->with('success', 'Welcome aboard, ' . $user->name . '!');
    }

    public function showLogin()
    {
        return view('auth.login');
    }

    public function login(Request $request, LoginUserUseCase $loginUseCase)
    {
        $credentials = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        $user = $loginUseCase->execute($credentials['email'], $credentials['password']);

        if (! $user) {
        return back()->withInput($request->only('email'))
            ->withErrors(['email' => 'These credentials do not match our records.']);
        }

        Auth::loginUsingId($user->id);

#        if (! Auth::attempt($credentials, $request->boolean('remember'))) {
#            return back()->withInput($request->only('email'))
#                ->withErrors(['email' => 'These credentials do not match our records.']);
#        }

        $request->session()->regenerate();
        
        if ($user->isAdmin){
            return redirect()->intended('/admin/dashboard');
        }
        return redirect()->intended(route('home'));
    }

    public function logout(Request $request)
    {
        Auth::logout();
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('home');
    }
}
