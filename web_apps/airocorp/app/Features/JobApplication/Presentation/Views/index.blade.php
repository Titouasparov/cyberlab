@extends('shared::layouts.app')

@section('title', 'My applications')

@section('content')
<section class="py-16">
    <div class="mx-auto w-[min(1120px,92vw)]">
        
        <div class="mb-6 flex flex-wrap items-end justify-between gap-4">
            <h2 class="m-0">My applications</h2>
            <a class="btn btn-dark" href="{{ route('home') }}#openings">Browse open positions</a>
        </div>

        @if (count($applications) === 0)
            <div class="rounded-[10px] border border-line bg-white px-4 py-12 text-center">
                <h3>You have not applied yet</h3>
                <p class="mx-auto">Pick a role from our open positions and send your first application.</p>
                <a class="btn btn-dark" href="{{ route('home') }}#openings">See open positions</a>
            </div>
        @else
            <div class="grid gap-5">
                @foreach ($applications as $application)
                    @php
                        $state = $application->details->state;
                        $step = $state->step();
                        $final = $step === 2;
                        $finalClass = $state === \App\Features\JobApplication\Domain\Enums\ApplicationState::Accepted ? 'good' : 'bad';
                        $stops = ['Received', 'In review', $final ? $state->label() : 'Decision'];
                    @endphp
                    <article class="rounded-[10px] border border-line bg-white px-7 py-6">
                        <div class="mb-5 flex flex-wrap justify-between gap-4">
                            <div>
                                <h3 class="m-0">{{ $application->jobOffer?->title ?? 'Position no longer listed' }}</h3>
                                <small class="text-muted">Applied on {{ $application->appliedAt?->format('j F Y') }}</small>
                            </div>
                            <strong>{{ $state->label() }}</strong>
                        </div>
                        <ol class="track m-0 grid list-none grid-cols-3 p-0" aria-label="Application progress">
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