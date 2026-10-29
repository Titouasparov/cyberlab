@props(['code', 'title', 'message'])

<section class="flex min-h-[70vh] items-center overflow-hidden bg-gradient-to-b from-night to-deep text-white">
    <div class="mx-auto grid w-[min(1120px,92vw)] items-center gap-10 py-16 md:grid-cols-[1.1fr_.9fr]">

        <div>
            <span class="mb-4 inline-block rounded-full bg-brand/15 px-3 py-1 text-xs font-bold uppercase tracking-wider text-brand">
                Error {{ $code }}
            </span>

            <h1 class="text-[clamp(2rem,4.5vw,3.2rem)]">{{ $title }}</h1>
            <p class="text-[1.05rem] text-[#cfdceb]">{{ $message }}</p>

            <div class="mt-6 flex flex-wrap gap-3">
                <a class="btn" href="{{ route('home') }}">Back to home</a>
                <button type="button" class="btn btn-ghost" onclick="history.back()">Go back</button>
                {{ $actions ?? '' }}
            </div>
        </div>

        {{-- Illustration : trajet interrompu + gros code d'erreur --}}
        <div class="relative" aria-hidden="true">
            <p class="m-0 select-none text-center font-head text-[clamp(6rem,16vw,11rem)] font-bold leading-none text-white/10">
                {{ $code }}
            </p>
            <svg class="route absolute inset-0 h-full w-full" viewBox="0 0 480 300" fill="none">
                <path class="path" d="M40 250 C 120 60, 300 40, 440 90"/>
                <circle class="stop" cx="40" cy="250" r="9"/>
                <circle class="stop" cx="215" cy="90" r="9"/>
                {{ $icon ?? '' }}
            </svg>
        </div>
    </div>
</section>