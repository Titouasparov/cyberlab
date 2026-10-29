<?php

namespace App\Features\User\Presentation\Http\Controllers;

use App\Features\User\Presentation\Http\Requests\LoginRequest;
use App\Features\User\Application\UseCases\CreateUserUseCase;
use App\Features\User\Application\UseCases\LoginUserUseCase;
use App\Features\User\Application\DTO\RegisterUserDTO;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;

final class AuthController
{
    public function showRegister()
    {
        return view('user::register');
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
            $userDTO = new RegisterUserDTO(
                name: $data['name'],
                email: $data['email'],
                password: $data['password'],
                profilePicture: $picture,
            );
            $user = $useCase->execute($userDTO);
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
        return view('user::login');
    }

    public function login(LoginRequest $request, LoginUserUseCase $loginUseCase)
    {
        $credentials = $request->validated();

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
