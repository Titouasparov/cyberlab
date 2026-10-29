@extends('shared::layouts.app')

@section('title', 'Create an account')

@section('content')
<div class="mx-auto my-14 w-[min(520px,92vw)] rounded-[10px] border border-line bg-white p-8">
    <h2>Create your account</h2>
    <p class="text-muted">One account lets you apply to any open position.</p>

    <form method="POST" action="{{ route('register') }}" enctype="multipart/form-data" novalidate>
        @csrf
        <div class="mb-5">
            <label for="name">Full name</label>
            <input class="input" id="name" name="name" type="text" value="{{ old('name') }}" autocomplete="name" required autofocus>
            @error('name')<p class="mt-1 text-[.92rem] text-bad">{{ $message }}</p>@enderror
        </div>
        <div class="mb-5">
            <label for="email">Email</label>
            <input class="input" id="email" name="email" type="email" value="{{ old('email') }}" autocomplete="email" required>
            @error('email')<p class="mt-1 text-[.92rem] text-bad">{{ $message }}</p>@enderror
        </div>
        <div class="mb-5">
            <label for="password">Password</label>
            <input class="input" id="password" name="password" type="password" autocomplete="new-password" required>
            <p class="mt-1 mb-0 text-[.9rem] text-muted">At least 8 characters.</p>
            @error('password')<p class="mt-1 text-[.92rem] text-bad">{{ $message }}</p>@enderror
        </div>
        <div class="mb-5">
            <label for="password_confirmation">Confirm password</label>
            <input class="input" id="password_confirmation" name="password_confirmation" type="password" autocomplete="new-password" required>
        </div>
        <div class="mb-5">
            <label for="profile_picture">Profile picture (optional)</label>
            <input class="input" id="profile_picture" name="profile_picture" type="file" accept="image/*">
            <p class="mt-1 mb-0 text-[.9rem] text-muted">JPG or PNG, 2 MB maximum.</p>
            @error('profile_picture')<p class="mt-1 text-[.92rem] text-bad">{{ $message }}</p>@enderror
        </div>
        <button class="btn btn-dark" type="submit">Create account</button>
    </form>

    <p class="mt-6 mb-0">Already registered? <a href="{{ route('login') }}">Sign in</a></p>
</div>
@endsection