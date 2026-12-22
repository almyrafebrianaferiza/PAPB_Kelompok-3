<header class="admin-topbar">
    <div class="admin-breadcrumb">
        <a href="{{ route('admin.dashboard') }}" class="admin-topbar-brand" aria-label="Zenvorā — Dashboard">Z</a>
        <span class="admin-breadcrumb-root">Seller Panel</span>
        <span class="admin-breadcrumb-root">/</span>
        <strong>{{ $judulHalaman ?? 'Dashboard' }}</strong>
    </div>

    <div class="admin-topbar-actions">
        <span class="admin-status-pill admin-topbar-status">
            <span class="admin-status-dot"></span>
            Backend Online
        </span>

        <div class="admin-user">
            <span class="admin-user-avatar">A</span>
            <span class="admin-user-meta">
                <strong>{{ config('admin.nama') }}</strong>
                <span>{{ session('admin_email', config('admin.email')) }}</span>
            </span>
        </div>

        <form method="POST" action="{{ route('admin.keluar') }}">
            @csrf
            <button type="submit" class="admin-btn admin-btn-ghost admin-btn-logout">Keluar</button>
        </form>
    </div>
</header>
