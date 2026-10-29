@if (session('success'))
    <div class="mx-auto my-5 w-[min(1120px,92vw)] rounded-lg border border-[#b5dec9] bg-[#e1f3ea] px-5 py-3.5 text-[#145c3d]" role="status">{{ session('success') }}</div>
@endif

@if (session('error'))
    <div class="mx-auto my-5 w-[min(1120px,92vw)] rounded-lg border border-[#efbdb9] bg-[#fbe6e4] px-5 py-3.5 text-[#7e2a25]" role="alert">{{ session('error') }}</div>
@endif

@if (isset($errors) && $errors->has('apply'))
    <div class="mx-auto my-5 w-[min(1120px,92vw)] rounded-lg border border-[#efbdb9] bg-[#fbe6e4] px-5 py-3.5 text-[#7e2a25]" role="alert">{{ $errors->first('apply') }}</div>
@endif