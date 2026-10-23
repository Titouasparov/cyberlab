@extends('layouts.app')

@section('title', 'Access Denied')

@section('content')
<!-- Sécurité CDN intégrée pour garantir le style même si npm run dev ne tourne pas -->

<div class="min-h-[75vh] flex flex-col items-center justify-center px-4">
    <div class="max-w-md w-full text-center">
        <!-- Carte principale avec un effet d'ombre subtil -->
        <div class="bg-white p-8 rounded-2xl shadow-xl border border-slate-100">
            <!-- Icône d'alerte / cadenas stylisée -->
            <div class="mx-auto flex items-center justify-center h-16 w-16 rounded-2xl bg-rose-50 text-rose-500 mb-6 shadow-inner">
                <svg class="h-8 w-8" fill="none" viewBox="0 0 24 24" stroke-width="1.8" stroke="currentColor">
                    <path stroke-linecap="round" stroke-linejoin="round" d="M16.5 10.5V6.75a4.5 4.5 0 10-9 0v3.75m-.75 11.25h10.5a2.25 2.25 0 002.25-2.25v-6.75a2.25 2.25 0 00-2.25-2.25H6.75a2.25 2.25 0 00-2.25 2.25v6.75a2.25 2.25 0 002.25 2.25z" />
                </svg>
            </div>

            <!-- Code d'erreur -->
            <span class="inline-flex items-center px-3 py-1 text-xs font-bold tracking-wider text-rose-600 bg-rose-50 rounded-full mb-3 uppercase">
                Erreur 403
            </span>

            <!-- Titre -->
            <h1 class="text-2xl font-bold text-slate-800 tracking-tight mb-2">
                You are not authorized to access this page.
            </h1>

            <!-- Description -->
            <p class="text-slate-500 text-sm leading-relaxed mb-8">
                You do not have the necessary permissions to view this content. Please contact the administrator if you believe this is an error.
            </p>

            <!-- Bouton d'action -->
            <div class="flex flex-col sm:flex-row gap-3 justify-center">
                <a href="{{ route('home') }}" class="inline-flex items-center justify-center px-5 py-2.5 text-sm font-semibold text-white bg-indigo-600 hover:bg-indigo-500 active:bg-indigo-700 rounded-xl shadow-lg shadow-indigo-100 transition-all duration-200">
                    <svg class="w-4 h-4 mr-2" fill="none" viewBox="0 0 24 24" stroke-width="2.2" stroke="currentColor">
                        <path stroke-linecap="round" stroke-linejoin="round" d="M10.5 19.5L3 12m0 0l7.5-7.5M3 12h18" />
                    </svg>
                    Back to home
                </a>
            </div>
        </div>

        <!-- Petit pied de page discret -->
        <p class="text-xs text-slate-400 mt-6">
            If you believe this is an error, please contact the administrator.
        </p>
    </div>
</div>
@endsection