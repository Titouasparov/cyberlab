@extends('shared::layouts.app')

@section('title', 'About us')

@section('content')
<section class="py-16">
    <div class="mx-auto grid w-[min(1120px,92vw)] items-start gap-12 md:grid-cols-2">
        <div>
            <h1 class="text-[clamp(2rem,4.5vw,3.2rem)]">About Airocorp</h1>
            <p>Airocorp is an aeronautical agency that supports airlines and manufacturers from the drawing board to the departure gate. Our teams design avionics and lightweight structures, maintain commercial fleets and plan flight operations.</p>
            <p>We believe flying should be safe, efficient and a little less heavy on the planet. That is why every project we take on is measured against three things: safety first, fuel saved, and time given back to passengers and crews.</p>
            <p>We hire people who like hard problems and who care about the details. If that sounds like you, take a look at our open positions.</p>
            <a class="btn btn-dark" href="{{ route('home') }}#openings">See open positions</a>
        </div>
        <div class="grid gap-5">
            @foreach ([
                ['Engineering', 'Avionics, composite structures and systems integration.'],
                ['Maintenance', 'Line and base maintenance for narrow-body fleets.'],
                ['Operations', 'Crew, aircraft and network planning for charter carriers.'],
                ['Safety', 'An independent compliance team on every programme.'],
            ] as [$title, $text])
                <div class="border-l-5 border-brand pl-4">
                    <strong class="block font-head text-[1.4rem]">{{ $title }}</strong>{{ $text }}
                </div>
            @endforeach
        </div>
    </div>
</section>
@endsection