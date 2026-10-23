@extends('layouts.admin')

@section('title', 'Admin Dashboard')

@section('content')
<div class="wrap" style="padding-block: 3rem;">

    <!-- Admin Dashboard Section Header & Actions -->
    <div class="section-head">
        <div>
            <h2>Administrator Dashboard</h2>
        </div>
        <div>
            <a href="{{ route('admin.applications') }}" class="btn">
                <svg style="width:18px;height:18px;margin-right:0.4rem;vertical-align:-3px;" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" d="M19 11H5m14 0a2 2 0 012 2v6a2 2 0 01-2 2H5a2 2 0 01-2-2v-6a2 2 0 012-2m14 0V9a2 2 0 00-2-2M5 11V9a2 2 0 012-2m0 0V5a2 2 0 012-2h6a2 2 0 012 2v2M7 7h10"/></svg>
                View Applications
            </a>
        </div>
    </div>

    @php
        $widgets = ['welcome.php', 'features.php', 'activity.php'];
        $page = $_GET['page'] ?? 'welcome.php';
        $base_path = "../resources/views/admin/widgets/";
        $currentIndex = array_search($page, $widgets);
        $currentIndex = $currentIndex === false ? 0 : $currentIndex;
    @endphp

    <div class="carousel">
        <a href="{{ route('admin.dashboard', ['page' => $widgets[($currentIndex - 1 + count($widgets)) % count($widgets)]]) }}" class="carousel-arrow carousel-prev" aria-label="Previous">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="M15 19l-7-7 7-7"/></svg>
        </a>

        <div class="carousel-track">
            @php
                
                if (isset($_GET['page'])) {
                    $page = $base_path . $_GET['page'];
                    include($page);
                } else {
                    include($base_path . 'welcome.php');
                }
            @endphp
        </div>

        <a href="{{ route('admin.dashboard', ['page' => $widgets[($currentIndex + 1) % count($widgets)]]) }}" class="carousel-arrow carousel-next" aria-label="Next">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="M9 5l7 7-7 7"/></svg>
        </a>
    </div>

    <div class="carousel-dots">
        @foreach ($widgets as $i => $widget)
            <a href="{{ route('admin.dashboard', ['page' => $widget]) }}"
               class="dot {{ $i === $currentIndex ? 'active' : '' }}"
               aria-label="Go to slide {{ $i + 1 }}"></a>
        @endforeach
    </div>

</div>
@endsection

<style>
    .carousel{
      position:relative;display:flex;align-items:stretch;gap:.8rem;margin-top:1.8rem;
    }
    .carousel-track{flex:1;min-height:150px}
    .carousel-arrow{
      flex:none;align-self:center;display:grid;place-items:center;
      width:40px;height:40px;border-radius:50%;
      background:var(--paper);border:1.5px solid var(--line);color:var(--ink);
      text-decoration:none;transition:background .15s,border-color .15s;
    }
    .carousel-arrow:hover{background:var(--cloud);border-color:#b8c4d0}
    .carousel-arrow svg{width:18px;height:18px}

    .carousel-dots{display:flex;justify-content:center;gap:.5rem;margin-top:1.1rem}
    .dot{
      width:9px;height:9px;border-radius:50%;
      background:var(--line);transition:background .15s,transform .15s;
    }
    .dot:hover{background:#b8c4d0}
    .dot.active{background:var(--amber);transform:scale(1.25)}

    /* Widget commun : même carte quel que soit le contenu inclus */
    .widget{
      display:flex;align-items:center;gap:1.1rem;height:100%;
      padding:1.4rem 1.7rem;
      background:linear-gradient(135deg,var(--night) 0%,var(--deep) 100%);
      color:#fff;border-radius:10px;border-left:5px solid var(--amber);
    }
    .widget-icon{
      flex:none;display:grid;place-items:center;
      width:44px;height:44px;border-radius:50%;
      background:rgba(242,169,0,.15);color:var(--amber);
    }
    .widget-icon svg{width:22px;height:22px}
    .widget h2{margin:0 0 .2rem;font-size:1.3rem;color:#fff}
    .widget p{margin:0;color:#cfdceb;font-size:.95rem;max-width:60ch}
    .widget ul{margin:.2rem 0 0;padding-left:1.1rem;color:#cfdceb;font-size:.95rem}
    .widget ul li{margin-bottom:.3rem}
    .widget ul li::marker{color:var(--amber)}

    @media (max-width:760px){
      .widget{padding:1.1rem 1.2rem;align-items:flex-start}
      .carousel-arrow{width:34px;height:34px}
    }
</style>