@extends('layouts.app')

@section('title', 'Create an account')

@section('content')
<div class="card narrow">
    <h2>Create your account</h2>
    <p style="color:var(--muted)">One account lets you apply to any open position.</p>

    <form method="POST" action="{{ route('register') }}" enctype="multipart/form-data" novalidate>
        @csrf
        <div class="field">
            <label for="name">Full name</label>
            <input id="name" name="name" type="text" value="{{ old('name') }}" autocomplete="name" required autofocus>
            @error('name')<p class="error">{{ $message }}</p>@enderror
        </div>
        <div class="field">
            <label for="email">Email</label>
            <input id="email" name="email" type="email" value="{{ old('email') }}" autocomplete="email" required>
            @error('email')<p class="error">{{ $message }}</p>@enderror
        </div>
        <div class="field">
            <label for="password">Password</label>
            <input id="password" name="password" type="password" autocomplete="new-password" required>
            <p class="hint">At least 8 characters.</p>
            @error('password')<p class="error">{{ $message }}</p>@enderror
        </div>
        <div class="field">
            <label for="password_confirmation">Confirm password</label>
            <input id="password_confirmation" name="password_confirmation" type="password" autocomplete="new-password" required>
        </div>
        <div class="field">
            <label for="profile_picture">Profile picture (optional)</label>
            <input id="profile_picture" name="profile_picture" type="file" accept="image/*">
            <p class="hint">JPG or PNG, 2 MB maximum.</p>
            @error('profile_picture')<p class="error">{{ $message }}</p>@enderror
        </div>
        <button class="btn btn-dark" type="submit">Create account</button>
    </form>

    <p style="margin:1.4rem 0 0">Already registered? <a href="{{ route('login') }}">Sign in</a></p>
</div>
@endsection
