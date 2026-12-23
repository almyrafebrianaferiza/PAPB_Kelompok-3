@php
    $diLainnya = request()->routeIs('admin.log-notifikasi.*') || request()->routeIs('admin.pelanggan.*');
@endphp

{{-- Menu bawah: hanya tampil di layar HP/tablet kecil (lihat admin.css). --}}
<div class="admin-bottom" id="admin-bottom">
    <div class="admin-more-sheet" id="admin-more-sheet" role="menu" aria-label="Menu lainnya">
        <a href="{{ route('admin.log-notifikasi.index') }}" role="menuitem"
           class="admin-more-item {{ request()->routeIs('admin.log-notifikasi.*') ? 'is-active' : '' }}">
            <span class="admin-more-icon">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                    <path d="M18 8a6 6 0 0 0-12 0c0 7-3 9-3 9h18s-3-2-3-9"></path>
                    <path d="M13.7 21a2 2 0 0 1-3.4 0"></path>
                </svg>
            </span>
            <span>
                <strong>Log Pembayaran</strong>
                <small>Notifikasi dari Midtrans</small>
            </span>
        </a>

        <a href="{{ route('admin.pelanggan.index') }}" role="menuitem"
           class="admin-more-item {{ request()->routeIs('admin.pelanggan.*') ? 'is-active' : '' }}">
            <span class="admin-more-icon">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                    <path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"></path>
                    <circle cx="9" cy="7" r="4"></circle>
                    <path d="M22 21v-2a4 4 0 0 0-3-3.87"></path>
                    <path d="M16 3.13a4 4 0 0 1 0 7.75"></path>
                </svg>
            </span>
            <span>
                <strong>Pelanggan</strong>
                <small>Akun pembeli dan reset sandi</small>
            </span>
        </a>
    </div>

    <nav class="admin-bottom-nav" aria-label="Navigasi admin (HP)">
        <a href="{{ route('admin.dashboard') }}"
           class="admin-bottom-item {{ request()->routeIs('admin.dashboard') ? 'is-active' : '' }}">
            <span class="admin-bottom-icon">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                    <rect x="3" y="3" width="7" height="7" rx="1.5"></rect>
                    <rect x="14" y="3" width="7" height="7" rx="1.5"></rect>
                    <rect x="3" y="14" width="7" height="7" rx="1.5"></rect>
                    <rect x="14" y="14" width="7" height="7" rx="1.5"></rect>
                </svg>
            </span>
            <span class="admin-bottom-label">Beranda</span>
        </a>

        <a href="{{ route('admin.pesanan.index') }}"
           class="admin-bottom-item {{ request()->routeIs('admin.pesanan.*') ? 'is-active' : '' }}">
            <span class="admin-bottom-icon">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                    <path d="M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"></path>
                    <path d="M3 6h18"></path>
                    <path d="M16 10a4 4 0 0 1-8 0"></path>
                </svg>
            </span>
            <span class="admin-bottom-label">Pesanan</span>
        </a>

        <a href="{{ route('admin.produk.index') }}"
           class="admin-bottom-item {{ request()->routeIs('admin.produk.*') ? 'is-active' : '' }}">
            <span class="admin-bottom-icon">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                    <path d="M21 8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"></path>
                    <path d="m3.3 7 8.7 5 8.7-5"></path>
                    <path d="M12 22V12"></path>
                </svg>
            </span>
            <span class="admin-bottom-label">Produk</span>
        </a>

        <a href="{{ route('admin.unit.index') }}"
           class="admin-bottom-item {{ request()->routeIs('admin.unit.*') ? 'is-active' : '' }}">
            <span class="admin-bottom-icon">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                    <rect x="3" y="3" width="18" height="18" rx="2"></rect>
                    <path d="M7 7h4v4H7z"></path>
                    <path d="M7 17h2"></path>
                    <path d="M15 17h2"></path>
                    <path d="M15 13h2"></path>
                </svg>
            </span>
            <span class="admin-bottom-label">Unit</span>
        </a>

        <button type="button" id="admin-more-toggle"
                class="admin-bottom-item {{ $diLainnya ? 'is-active' : '' }}"
                aria-controls="admin-more-sheet" aria-expanded="false">
            <span class="admin-bottom-icon">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                    <rect x="3" y="3" width="7" height="7" rx="3.5"></rect>
                    <rect x="14" y="3" width="7" height="7" rx="3.5"></rect>
                    <rect x="3" y="14" width="7" height="7" rx="3.5"></rect>
                    <rect x="14" y="14" width="7" height="7" rx="3.5"></rect>
                </svg>
            </span>
            <span class="admin-bottom-label">Lainnya</span>
        </button>
    </nav>
</div>
