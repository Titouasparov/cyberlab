@extends('shared::layouts.admin')

@section('title', 'Application Management')

@section('content')
<div class="mx-auto w-[min(1120px,92vw)] py-12" x-data="{ openModal: false, currentApp: {} }">
    <div class="mb-6 flex flex-wrap items-end justify-between gap-4">
        <div>
            <h2 class="mb-1">Applications</h2>
            <p class="m-0 text-muted">
                {{ count($jobApplications) }} {{ Str::plural('application', count($jobApplications)) }} received.
            </p>
        </div>
        <a href="{{ route('admin.dashboard', ['page' => 'welcome.php']) }}" class="btn btn-dark">Back to dashboard</a>
    </div>

    <div class="grid grid-cols-[repeat(auto-fill,minmax(300px,1fr))] gap-5">
        @forelse ($jobApplications as $jobApplication)
            <x-card
                :title="$jobApplication->jobOffer?->title ?? 'Position no longer listed'"
                :author="$jobApplication->user?->name ?? 'Unknown applicant'"
                :date="$jobApplication->appliedAt?->format('d M Y')"
                :badge="$jobApplication->details->state->label()"
            >
                <x-slot:actions>
                    <button type="button" 
                            @click="openModal = true; currentApp = {
                                id: @js($jobApplication->id),
                                title: @js($jobApplication->jobOffer?->title ?? 'Position no longer listed'),
                                author: @js($jobApplication->user?->name ?? 'Unknown applicant'),
                                email: @js($jobApplication->user?->email ?? ''),
                                date: @js($jobApplication->appliedAt?->format('d M Y')),
                                state: @js($jobApplication->details->state->label()),
                                motivationLetter: @js($jobApplication->details->motivationLetter),
                                resumeUrl: @js(asset('storage/' . $jobApplication->details->resumePath))
                            }" 
                            class="btn">
                        View details
                    </button>
                </x-slot:actions>
            </x-card>
        @empty
            <div class="col-span-full flex flex-col items-center rounded-[10px] border border-dashed border-line bg-white px-6 py-16 text-center">
                <p class="m-0 text-muted">No applications available yet.</p>
            </div>
        @endforelse
    </div>

    @include('admin::widgets.application-modale')

</div>

<style>
[x-cloak] { display: none !important; }
</style>
@endsection