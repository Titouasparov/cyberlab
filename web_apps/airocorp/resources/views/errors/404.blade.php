@extends('shared::layouts.app')

@section('title', 'Page not found')

@section('content')
<x-error-page
    code="404"
    title="This flight plan does not exist."
    message="The page you are looking for has moved, been removed, or never existed. Check the address, or head back to our open positions."
>
    <x-slot:actions>
        <a class="btn btn-ghost" href="{{ route('home') }}#openings">See open positions</a>
    </x-slot:actions>

    <x-slot:icon>
        <g transform="translate(440 90)">
            <circle r="16" fill="#f2a900"/>
            <path d="M-5 -5l10 10M5 -5l-10 10" stroke="#0e2238" stroke-width="2.5" stroke-linecap="round"/>
        </g>
    </x-slot:icon>
</x-error-page>
@endsection