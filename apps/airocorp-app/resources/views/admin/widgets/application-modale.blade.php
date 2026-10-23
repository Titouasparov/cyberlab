<!-- resources/views/admin/partials/application-modal.blade.php -->
<div x-cloak 
     x-show="openModal" 
     class="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4 backdrop-blur-sm"
     x-transition:enter="transition ease-out duration-300"
     x-transition:enter-start="opacity-0"
     x-transition:enter-end="opacity-100"
     x-transition:leave="transition ease-in duration-200"
     x-transition:leave-start="opacity-100"
     x-transition:leave-end="opacity-0">
    
    <div class="w-full max-w-2xl max-h-[90vh] overflow-y-auto rounded-xl bg-white p-6 shadow-2xl"
         @click.away="openModal = false"
         x-transition:enter="transition ease-out duration-300"
         x-transition:enter-start="opacity-0 scale-95"
         x-transition:enter-end="opacity-100 scale-100">
        
        <!-- Modal Header -->
        <div class="flex items-start justify-between border-b pb-4">
            <div>
                <span class="inline-block rounded-full bg-gray-100 px-3 py-1 text-xs font-semibold text-gray-700" x-text="currentApp.state"></span>
                <h3 class="mt-2 text-xl font-bold text-gray-900" x-text="currentApp.title"></h3>
            </div>
            <button @click="openModal = false" class="text-gray-400 hover:text-gray-600">
                <svg class="size-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"></path>
                </svg>
            </button>
        </div>

        <!-- Modal Body -->
        <div class="py-4 space-y-4 text-sm text-gray-600">
            <div class="grid grid-cols-2 gap-4 bg-gray-50 p-3 rounded-lg">
                <p><strong>Applicant:</strong> <span class="text-gray-900" x-text="currentApp.author"></span></p>
                <p><strong>Email:</strong> <span class="text-gray-900" x-text="currentApp.email"></span></p>
                <p class="col-span-2"><strong>Applied Date:</strong> <span class="text-gray-900" x-text="currentApp.date"></span></p>
            </div>

            <!-- Motivation Letter -->
            <div>
                <h4 class="font-semibold text-gray-900 mb-1">Motivation Letter</h4>
                <div class="p-3 bg-gray-50 rounded-lg border border-gray-200 whitespace-pre-line text-gray-700 max-h-40 overflow-y-auto" x-text="currentApp.motivationLetter"></div>
            </div>

            <!-- Resume (PDF) -->
            <div>
                <h4 class="font-semibold text-gray-900 mb-1">Resume (PDF)</h4>
                <template x-if="currentApp.resumeUrl">
                    <a :href="currentApp.resumeUrl" target="_blank" class="inline-flex items-center gap-2 text-indigo-600 hover:text-indigo-800 font-medium">
                        <svg class="size-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 10v6m0 0l-3-3m3 3l3-3m2 8H7a2 2 0 01-2-2V5a2 2 0 012-2h5.586a1 1 0 01.707.293l5.414 5.414a1 1 0 01.293.707V19a2 2 0 01-2 2z"/>
                        </svg>
                        View / Download PDF Resume
                    </a>
                </template>
            </div>
        </div>

        <!-- Modal Footer -->
        <div class="mt-6 flex justify-end gap-3 border-t pt-4">
            <button @click="openModal = false" class="btn btn-secondary">Close</button>
            <a :href="`{{ url('admin/applications') }}/${currentApp.id}`" class="btn btn-dark">View full page</a>
        </div>
    </div>
</div>