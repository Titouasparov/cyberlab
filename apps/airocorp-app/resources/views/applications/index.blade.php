@extends('layouts.app')

@section('title', 'My applications')

@section('content')
<section class="section">
    <div class="wrap">
        <div class="section-head">
            <h2>My applications</h2>
            <a class="btn btn-dark" href="{{ route('home') }}#openings">Browse open positions</a>
        </div>

        @if (count($applications) === 0)
            <div class="card empty">
                <h3>You have not applied yet</h3>
                <p style="margin-inline:auto">Pick a role from our open positions and send your first application.</p>
                <a class="btn btn-dark" href="{{ route('home') }}#openings">See open positions</a>
            </div>
        @else
            <div class="apps">
                @foreach ($applications as $application)
                    @php
                        $state = $application->details->state;
                        $step = $state->step();
                        $final = $step === 2;
                        $finalClass = $state === \App\Domain\Application\Enums\ApplicationState::Accepted ? 'good' : 'bad';
                        $stops = ['Received', 'In review', $final ? $state->label() : 'Decision'];
                    @endphp
                    <article class="app">
                        <div class="app-top">
                            <div>
                                <h3>{{ $application->jobOffer?->title ?? 'Position no longer listed' }}</h3>
                                <small>Applied on {{ $application->appliedAt?->format('j F Y') }}</small>
                            </div>
                            <strong>{{ $state->label() }}</strong>
                        </div>
                        <ol class="track" aria-label="Application progress">
                            @foreach ($stops as $i => $label)
                                <li class="@if($i <= $step) done @endif @if($i === $step) current {{ $final ? $finalClass : '' }} @endif"
                                    @if($i === $step) aria-current="step" @endif>{{ $label }}</li>
                            @endforeach
                        </ol>
                    </article>
                @endforeach
            </div>
        @endif
    </div>
</section>
@endsection
