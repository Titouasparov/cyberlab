<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>@yield('title', 'Airocorp') | Airocorp</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:wght@600;700&family=Public+Sans:wght@400;500;600;700&display=swap" rel="stylesheet">
    @vite(['resources/css/app.css', 'resources/js/app.js'])
</head>
<body class="flex min-h-screen flex-col bg-cloud font-sans leading-relaxed text-ink">
<header class="bg-night text-white">
    <div class="mx-auto flex w-[min(1120px,92vw)] flex-wrap items-center justify-between gap-4 py-3.5">
        <a class="flex items-center gap-2.5 font-head text-[1.35rem] font-bold text-white no-underline" href="{{ route('home') }}">
            <svg class="size-7 text-brand" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M21 16v-2l-8-5V3.5a1.5 1.5 0 0 0-3 0V9l-8 5v2l8-2.5V19l-2 1.5V22l3.5-1 3.5 1v-1.5L13 19v-5.5z"/></svg>
            Airocorp
        </a>
        <nav class="flex flex-wrap items-center gap-5" aria-label="Main">
            @php $link = 'font-medium text-[#cfdceb] no-underline hover:text-white aria-[current=page]:text-white'; @endphp

            <a class="{{ $link }}" href="{{ route('home') }}" @if(request()->routeIs('home')) aria-current="page" @endif>Careers</a>
            <a class="{{ $link }}" href="{{ route('about') }}" @if(request()->routeIs('about')) aria-current="page" @endif>About us</a>
            @auth
                <a class="{{ $link }}" href="{{ route('applications') }}" @if(request()->routeIs('applications')) aria-current="page" @endif>My applications</a>
                <span class="flex items-center gap-2 text-white">
                    @if(auth()->user()->profile_picture)
                        <img class="size-[34px] rounded-full object-cover" src="{{ asset('storage/' . auth()->user()->profile_picture) }}" alt="">
                    @else
                        <span class="inline-grid size-[34px] place-items-center rounded-full bg-brand text-sm font-bold text-night" aria-hidden="true">{{ strtoupper(mb_substr(auth()->user()->name, 0, 1)) }}</span>
                    @endif
                    {{ auth()->user()->name }}
                </span>
                <form method="POST" action="{{ route('logout') }}">
                    @csrf
                    <button class="cursor-pointer font-medium text-[#cfdceb] hover:text-white" type="submit">Sign out</button>
                </form>
            @else
                <a class="{{ $link }}" href="{{ route('login') }}">Sign in</a>
                <a class="btn" href="{{ route('register') }}">Create an account</a>
            @endauth
        </nav>
    </div>
</header>

@include('shared::partials.flash')

<main class="flex-1">
    @yield('content')
</main>

@include('shared::partials.footer')
</body>
</html>