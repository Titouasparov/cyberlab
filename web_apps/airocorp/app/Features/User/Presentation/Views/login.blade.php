@extends('shared::layouts.app')

@section('title', 'Sign in')

@section('content')
<div class="mx-auto my-14 w-[min(520px,92vw)] rounded-[10px] border border-line bg-white p-8">
    <h2>Sign in</h2>
    <p class="text-muted">Sign in to apply and follow your applications.</p>

    <form method="POST" action="{{ route('login') }}" novalidate>
        <div class="mb-5">
            <label for="email">Email</label>
            <input class="input" id="email" name="email" type="email" value="{{ old('email') }}" autocomplete="email" required autofocus>
            @error('email')<p class="mt-1 text-[.92rem] text-bad">{{ $message }}</p>@enderror
        </div>
        <div class="mb-5">
            <label for="password">Password</label>
            <input class="input" id="password" name="password" type="password" autocomplete="current-password" required>
            @error('password')<p class="mt-1 text-[.92rem] text-bad">{{ $message }}</p>@enderror
        </div>
        <div class="mb-5">
            <label class="flex items-center gap-2 font-normal"><input type="checkbox" name="remember" value="1"> Keep me signed in</label>
        </div>
        <button class="btn btn-dark" type="submit">Sign in</button>
    </form>

    <p class="mt-6 mb-0">New to Airocorp? <a href="{{ route('register') }}">Create an account</a></p>
</div>
@endsection