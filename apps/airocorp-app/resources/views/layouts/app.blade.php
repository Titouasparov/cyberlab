<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>@yield('title', 'Airocorp') | Airocorp</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:wght@600;700&family=Public+Sans:wght@400;500;600;700&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="{{ asset('css/airocorp.css') }}">
</head>
<body>
<header class="site-header">
    <div class="wrap">
        <a class="logo" href="{{ route('home') }}">
            <svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M21 16v-2l-8-5V3.5a1.5 1.5 0 0 0-3 0V9l-8 5v2l8-2.5V19l-2 1.5V22l3.5-1 3.5 1v-1.5L13 19v-5.5z"/></svg>
            Airocorp
        </a>
        <nav class="nav" aria-label="Main">
            <a href="{{ route('home') }}" @if(request()->routeIs('home')) aria-current="page" @endif>Careers</a>
            <a href="{{ route('about') }}" @if(request()->routeIs('about')) aria-current="page" @endif>About us</a>
            @auth
                <a href="{{ route('applications') }}" @if(request()->routeIs('applications')) aria-current="page" @endif>My applications</a>
                <span class="who">
                    @if(auth()->user()->profile_picture)
                        <img class="avatar" src="{{ asset('storage/' . auth()->user()->profile_picture) }}" alt="">
                    @else
                        <span class="avatar" aria-hidden="true">{{ strtoupper(mb_substr(auth()->user()->name, 0, 1)) }}</span>
                    @endif
                    {{ auth()->user()->name }}
                </span>
                <form method="POST" action="{{ route('logout') }}">
                    @csrf
                    <button class="btn-link" type="submit">Sign out</button>
                </form>
            @else
                <a href="{{ route('login') }}">Sign in</a>
                <a class="btn" href="{{ route('register') }}">Create an account</a>
            @endauth
        </nav>
    </div>
</header>

@include('partials.flash')

<main>
    @yield('content')
</main>

@include('partials.footer')
</body>
</html>