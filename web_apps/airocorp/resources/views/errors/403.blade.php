@extends('shared::layouts.app')

@section('title', 'Access denied')

@section('content')
<x-error-page
    code="403"
    title="You are not cleared for this area."
    message="You do not have the permissions required to view this page. If you think this is a mistake, please contact the HR team."
>
    @guest
        <x-slot:actions>
            <a class="btn btn-ghost" href="{{ route('login') }}">Sign in</a>
        </x-slot:actions>
    @endguest

    <x-slot:icon>
        <g transform="translate(440 90)">
            <circle r="16" fill="#a93d36"/>
            <path d="M-6 -2h12v9h-12z M-4 -2v-3a4 4 0 0 1 8 0v3" stroke="#fff" stroke-width="2" fill="none"/>
        </g>
    </x-slot:icon>
</x-error-page>
@endsection