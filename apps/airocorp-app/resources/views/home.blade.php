@php
    $layout =  auth()->user()->is_admin ? 'layouts.admin' : 'layouts.admin';
@endphp

@extends($layout)

@section('title', 'Careers')

@section('content')
<section class="hero">
    <div class="wrap">
        <div>
            <h1>Build the aircraft that connect the world.</h1>
            <p>Airocorp is an aeronautical agency designing, maintaining and operating aircraft for airlines across Europe. Join the engineers, technicians and planners who keep them flying.</p>
            <div class="hero-actions">
                <a class="btn" href="#openings">See open positions</a>
                @guest
                    <a class="btn btn-ghost" href="{{ route('register') }}">Create an account</a>
                @else
                    <a class="btn btn-ghost" href="{{ route('applications') }}">Track my applications</a>
                @endguest
            </div>
        </div>
        <svg class="route" viewBox="0 0 480 300" role="img" aria-label="A flight route from the hangar to the runway to the sky">
            <path class="path" d="M40 250 C 120 60, 300 40, 440 90"/>
            <circle class="stop" cx="40" cy="250" r="9"/>
            <circle class="stop" cx="215" cy="90" r="9"/>
            <circle class="stop" cx="440" cy="90" r="9"/>
            <text x="22" y="284">Hangar</text>
            <text x="180" y="66">Runway</text>
            <text x="400" y="122">Sky</text>
        </svg>
    </div>
</section>

<section class="section" id="openings">
    <div class="wrap">
        <div class="section-head">
            <div>
                <h2>Open positions</h2>
                <p>{{ count($offers) }} {{ \Illuminate\Support\Str::plural('role', count($offers)) }} currently open.</p>
            </div>
        </div>

        <div class="board">
            @forelse ($offers as $offer)
                <article class="board-row">
                    <div>
                        <h3>{{ $offer->title }}</h3>
                        <p>{{ \Illuminate\Support\Str::limit($offer->description, 190) }}</p>
                    </div>
                    @if(auth()->user() && auth()->user()->isAdmin)
                        <span class="btn-disabled" style="display: inline-block; padding: 0.5rem 1rem; border-radius: 0.25rem; text-decoration: none;">
                            Apply (not available for admins)
                        </span>
                    @else
                        <a class="btn" href="{{ route('apply.form', $offer->id) }}">Apply</a>
                    @endif
                </article>
            @empty
                <p class="board-empty">No positions are open right now. Check back soon.</p>
            @endforelse
        </div>
    </div>
</section>

<section class="section" style="padding-top:0">
    <div class="wrap">
        <h2>How to apply</h2>
        <ol class="steps">
            <li><h3>Create your account</h3><p>It takes a minute: your name, an email and a password.</p></li>
            <li><h3>Send your application</h3><p>Pick a role, upload your resume and tell us why you want to join.</p></li>
            <li><h3>Follow its progress</h3><p>Your applications page shows where each one stands, from received to decision.</p></li>
        </ol>
    </div>
</section>
@endsection
