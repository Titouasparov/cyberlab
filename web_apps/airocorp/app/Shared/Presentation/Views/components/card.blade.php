@props(['title', 'date' => null, 'author' => null, 'badge' => null])

<article class="flex flex-col gap-4 rounded-[10px] border border-line bg-white p-6 transition-shadow hover:shadow-md">
    <div class="flex items-start justify-between gap-3">
        <div class="min-w-0">
            <h3 class="mb-1 truncate text-lg">{{ $title }}</h3>

            @if($author || $date)
                <p class="m-0 flex flex-wrap items-center gap-x-2 text-[.92rem] text-muted">
                    @if($author)<span>{{ $author }}</span>@endif
                    @if($author && $date)<span aria-hidden="true">&middot;</span>@endif
                    @if($date)<span>{{ $date }}</span>@endif
                </p>
            @endif
        </div>

        @if($badge)
            <span class="shrink-0 rounded-full bg-cloud px-3 py-1 text-xs font-semibold text-deep">{{ $badge }}</span>
        @endif
    </div>

    @if($slot->isNotEmpty())
        <div class="text-[.95rem] text-muted">{{ $slot }}</div>
    @endif

    @isset($actions)
        <div class="mt-auto pt-1">{{ $actions }}</div>
    @endisset
</article>