@extends('shared::layouts.admin')

@section('title', 'Admin Dashboard')

@section('content')
<div class="mx-auto w-[min(1120px,92vw)] py-12">

    <!-- Admin Dashboard Section Header & Actions -->
    <div class="mb-6 flex flex-wrap items-end justify-between gap-4">
        <div>
            <h2 class="m-0">Administrator Dashboard</h2>
        </div>
        <div>
            <a href="{{ route('admin.applications') }}" class="btn">
                <svg class="mr-1.5 inline size-[18px] align-[-3px]" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" d="M19 11H5m14 0a2 2 0 012 2v6a2 2 0 01-2 2H5a2 2 0 01-2-2v-6a2 2 0 012-2m14 0V9a2 2 0 00-2-2M5 11V9a2 2 0 012-2m0 0V5a2 2 0 012-2h6a2 2 0 012 2v2M7 7h10"/></svg>
                View Applications
            </a>
        </div>
    </div>

    @php
        $widgets = ['welcome.php', 'features.php', 'activity.php'];
        $page = $_GET['page'] ?? 'welcome.php';
        $base_path = "../app/Features/Admin/Presentation/Views/widgets/";
        $currentIndex = array_search($page, $widgets);
        $currentIndex = $currentIndex === false ? 0 : $currentIndex;

        $arrow = 'grid size-[34px] sm:size-10 flex-none place-items-center self-center rounded-full border-[1.5px] border-line bg-white text-ink no-underline transition-colors hover:border-[#b8c4d0] hover:bg-cloud';
    @endphp

    <div class="relative mt-7 flex items-stretch gap-3">
        <a href="{{ route('admin.dashboard', ['page' => $widgets[($currentIndex - 1 + count($widgets)) % count($widgets)]]) }}" class="{{ $arrow }}" aria-label="Previous">
            <svg class="size-[18px]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="M15 19l-7-7 7-7"/></svg>
        </a>

        <div class="min-h-[150px] flex-1">
            @php

                if (isset($_GET['page'])) {
                    $page = $base_path . $_GET['page'];
                    include($page);
                } else {
                    include($base_path . 'welcome.php');
                }
            @endphp
        </div>

        <a href="{{ route('admin.dashboard', ['page' => $widgets[($currentIndex + 1) % count($widgets)]]) }}" class="{{ $arrow }}" aria-label="Next">
            <svg class="size-[18px]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="M9 5l7 7-7 7"/></svg>
        </a>
    </div>

    <div class="mt-4 flex justify-center gap-2">
        @foreach ($widgets as $i => $widget)
            <a href="{{ route('admin.dashboard', ['page' => $widget]) }}"
               class="size-[9px] rounded-full transition {{ $i === $currentIndex ? 'scale-125 bg-brand' : 'bg-line hover:bg-[#b8c4d0]' }}"
               aria-label="Go to slide {{ $i + 1 }}"></a>
        @endforeach
    </div>

</div>
@endsection