@extends('layouts.app')

@section('title', 'Apply: ' . $offer->title)

@section('content')
<div class="wide">
    <h1 style="font-size:clamp(1.9rem,4vw,2.8rem)">{{ $offer->title }}</h1>
    <p style="color:var(--muted)">{{ $offer->description }}</p>

    <div class="card" style="margin-top:1.5rem">
        <h2>Your application</h2>
        <form method="POST" action="{{ route('apply', $offer->id) }}" enctype="multipart/form-data" novalidate>
            @csrf
            <div class="field">
                <label for="resume">Resume</label>
                <input id="resume" name="resume" type="file" accept=".pdf,.doc,.docx" required>
                <p class="hint">PDF, DOC or DOCX, 4 MB maximum.</p>
                @error('resume')<p class="error">{{ $message }}</p>@enderror
            </div>
            <div class="field">
                <label for="motivation_letter">Motivation letter</label>
                <textarea id="motivation_letter" name="motivation_letter" required>{{ old('motivation_letter') }}</textarea>
                <p class="hint">Tell us why this role and why Airocorp (Are you lacking motivation ?).</p>
                @error('motivation_letter')<p class="error">{{ $message }}</p>@enderror
            </div>
            <button class="btn btn-dark" type="submit">Send application</button>
            <a href="{{ route('home') }}#openings" style="margin-left:1rem">Cancel</a>
        </form>
    </div>
</div>
@endsection
