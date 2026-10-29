@extends('shared::layouts.app')

@section('title', 'Apply: ' . $offer->title)

@section('content')
<div class="mx-auto my-12 w-[min(720px,92vw)]">
    <h1 class="text-[clamp(1.9rem,4vw,2.8rem)]">{{ $offer->title }}</h1>
    <p class="text-muted">{{ $offer->description }}</p>

    <div class="mt-6 rounded-[10px] border border-line bg-white p-8">
        <h2>Your application</h2>
        <form method="POST" action="{{ route('apply', $offer->id) }}" enctype="multipart/form-data" novalidate>
            @csrf
            <div class="mb-5">
                <label for="resume">Resume</label>
                <input class="input" id="resume" name="resume" type="file" accept=".pdf,.doc,.docx" required>
                <p class="mt-1 mb-0 text-[.9rem] text-muted">PDF, DOC or DOCX, 4 MB maximum.</p>
                @error('resume')<p class="mt-1 text-[.92rem] text-bad">{{ $message }}</p>@enderror
            </div>
            <div class="mb-5">
                <label for="motivation_letter">Motivation letter</label>
                <textarea class="input min-h-[200px] resize-y" id="motivation_letter" name="motivation_letter" required>{{ old('motivation_letter') }}</textarea>
                <p class="mt-1 mb-0 text-[.9rem] text-muted">Tell us why this role and why Airocorp (Are you lacking motivation ?).</p>
                @error('motivation_letter')<p class="mt-1 text-[.92rem] text-bad">{{ $message }}</p>@enderror
            </div>
            <button class="btn btn-dark" type="submit">Send application</button>
            <a class="ml-4" href="{{ route('home') }}#openings">Cancel</a>
        </form>
    </div>
</div>
@endsection