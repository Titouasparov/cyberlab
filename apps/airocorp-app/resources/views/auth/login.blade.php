@extends('layouts.app')

@section('title', 'Sign in')

@section('content')
<div class="card narrow">
    <h2>Sign in</h2>
    <p style="color:var(--muted)">Sign in to apply and follow your applications.</p>

    <form method="POST" action="{{ route('login') }}" novalidate>
        @csrf
        <div class="field">
            <label for="email">Email</label>
            <input id="email" name="email" type="email" value="{{ old('email') }}" autocomplete="email" required autofocus>
            @error('email')<p class="error">{{ $message }}</p>@enderror
        </div>
        <div class="field">
            <label for="password">Password</label>
            <input id="password" name="password" type="password" autocomplete="current-password" required>
            @error('password')<p class="error">{{ $message }}</p>@enderror
        </div>
        <div class="field">
            <label class="check"><input type="checkbox" name="remember" value="1"> Keep me signed in</label>
        </div>
        <button class="btn btn-dark" type="submit">Sign in</button>
    </form>

    <p style="margin:1.4rem 0 0">New to Airocorp? <a href="{{ route('register') }}">Create an account</a></p>
</div>
@endsection
