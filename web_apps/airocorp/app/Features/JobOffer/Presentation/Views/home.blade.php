@php
    $layout = auth()->user() ? (auth()->user()->isAdmin ? 'shared::layouts.admin' : 'shared::layouts.app') : 'shared::layouts.app';
@endphp

@extends($layout)

@section('title', 'Careers')

@section('content')
<section class="overflow-hidden bg-gradient-to-b from-night to-deep text-white">
    <div class="mx-auto grid w-[min(1120px,92vw)] items-center gap-8 py-12 md:grid-cols-[1.05fr_.95fr] md:py-[4.5rem] md:pb-20">
        <div>
            <h1>Build the aircraft that connect the world.</h1>
            <p class="text-[1.15rem] text-[#cfdceb]">Airocorp is an aeronautical agency designing, maintaining and operating aircraft for airlines across Europe. Join the engineers, technicians and planners who keep them flying.</p>
            <div class="mt-6 flex flex-wrap gap-3">
                <a class="btn" href="#openings">See open positions</a>
                @guest
                    <a class="btn btn-ghost" href="{{ route('register') }}">Create an account</a>
                @else
                    <a class="btn btn-ghost" href="{{ route('applications') }}">Track my applications</a>
                @endguest
            </div>
        </div>
        <svg class="route h-auto w-full" viewBox="0 0 480 300" role="img" aria-label="A flight route from the hangar to the runway to the sky">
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

<section class="py-16" id="openings">
    <div class="mx-auto w-[min(1120px,92vw)]">
        <div class="mb-6 flex flex-wrap items-end justify-between gap-4">
            <div>
                <h2>Open positions</h2>
                <p class="m-0 text-muted">{{ count($offers) }} {{ \Illuminate\Support\Str::plural('role', count($offers)) }} currently open.</p>
            </div>
        </div>

        <div class="max-h-[600px] overflow-y-auto overflow-hidden rounded-[10px] bg-night text-white">
            @forelse ($offers as $offer)
                <article class="grid items-center gap-6 border-l-5 border-brand px-6 py-5 not-first:border-t not-first:border-t-[#20405f] md:grid-cols-[1fr_auto]">
                    <div>
                        <h3 class="mb-1 text-white">{{ $offer->title }}</h3>
                        <p class="m-0 text-[.95rem] text-[#b9cbdd]">{{ \Illuminate\Support\Str::limit($offer->description, 190) }}</p>
                    </div>
                    @if(auth()->user() && auth()->user()->isAdmin)
                        <span class="pointer-events-none inline-block cursor-not-allowed rounded bg-gray-200 px-4 py-2 text-gray-400 opacity-75">
                            Apply (not available for admins)
                        </span>
                    @elseif(in_array($offer->id, $appliedOfferIds))
                    <span class="pointer-events-none inline-block cursor-not-allowed rounded bg-[#20405f] px-4 py-2 text-[#cfdceb] opacity-75">
                        Already applied
                    </span>
                    @else
                        <a class="btn" href="{{ route('apply.form', $offer->id) }}">Apply</a>
                    @endif
                </article>
            @empty
                <p class="m-0 p-8 text-[#b9cbdd]">No positions are open right now. Check back soon.</p>
            @endforelse
        </div>
    </div>
</section>

<section class="pb-16">
    <div class="mx-auto w-[min(1120px,92vw)]">
        <h2>How to apply</h2>
        <ol class="steps m-0 grid list-none gap-8 p-0 md:grid-cols-3">
            <li><h3>Create your account</h3><p class="text-muted">It takes a minute: your name, an email and a password.</p></li>
            <li><h3>Send your application</h3><p class="text-muted">Pick a role, upload your resume and tell us why you want to join.</p></li>
            <li><h3>Follow its progress</h3><p class="text-muted">Your applications page shows where each one stands, from received to decision.</p></li>
        </ol>
    </div>
</section>
@endsection