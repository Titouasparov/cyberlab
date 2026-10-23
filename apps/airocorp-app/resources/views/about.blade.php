@extends('layouts.app')

@section('title', 'About us')

@section('content')
<section class="section">
    <div class="wrap about-grid">
        <div>
            <h1 style="font-size:clamp(2rem,4.5vw,3.2rem)">About Airocorp</h1>
            <p>Airocorp is an aeronautical agency that supports airlines and manufacturers from the drawing board to the departure gate. Our teams design avionics and lightweight structures, maintain commercial fleets and plan flight operations.</p>
            <p>We believe flying should be safe, efficient and a little less heavy on the planet. That is why every project we take on is measured against three things: safety first, fuel saved, and time given back to passengers and crews.</p>
            <p>We hire people who like hard problems and who care about the details. If that sounds like you, take a look at our open positions.</p>
            <a class="btn btn-dark" href="{{ route('home') }}#openings">See open positions</a>
        </div>
        <div class="facts">
            <div><strong>Engineering</strong>Avionics, composite structures and systems integration.</div>
            <div><strong>Maintenance</strong>Line and base maintenance for narrow-body fleets.</div>
            <div><strong>Operations</strong>Crew, aircraft and network planning for charter carriers.</div>
            <div><strong>Safety</strong>An independent compliance team on every programme.</div>
        </div>
    </div>
</section>
@endsection
