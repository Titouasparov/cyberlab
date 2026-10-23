<?php

namespace App\View\Components;

use App\Models\JobApplication;
use Closure;
use Illuminate\Contracts\View\View;
use Illuminate\View\Component;

class Card extends Component
{
    public function __construct(
        public string $title,
        public ?string $author = null,
        public ?string $date = null,
    ) {
    }

    public function render(): View|Closure|string
    {
        return view('components.card');
    }
}