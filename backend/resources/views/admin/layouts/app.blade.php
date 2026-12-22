<!DOCTYPE html>
<html lang="id">
    <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
        <meta name="theme-color" content="#171717">
        <meta name="csrf-token" content="{{ csrf_token() }}">

        <script>
            // Sesi admin terikat pada tab: penanda dibuat saat login di tab ini (sessionStorage).
            // Tab baru (atau tab yang dibuka setelah ditutup) tidak punya penanda → keluar otomatis.
            (function () {
                var adaPenanda;
                try {
                    adaPenanda = window.sessionStorage.getItem('zenvora-admin-tab') === 'aktif';
                } catch (galat) {
                    return; // sessionStorage diblokir browser: jangan kunci admin di luar panel.
                }
                if (adaPenanda) {
                    return;
                }
                document.documentElement.style.visibility = 'hidden';
                document.addEventListener('DOMContentLoaded', function () {
                    document.getElementById('form-keluar-tab').submit();
                });
            })();
        </script>

        <title>{{ ($judulHalaman ?? 'Panel Admin').' — Zenvorā Admin' }}</title>

        <link rel="preconnect" href="https://fonts.googleapis.com">
        <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
        <link href="https://fonts.googleapis.com/css2?family=Poppins:wght@300;400;500;600;700&display=swap" rel="stylesheet">
        <link rel="stylesheet" href="{{ asset('css/admin.css') }}">
    </head>
    <body>
        <div class="admin-shell">
            @include('admin.layouts.sidebar')

            <div class="admin-main">
                @include('admin.layouts.topbar')

                <main class="admin-content">
                    @if (session('status'))
                        <div class="admin-alert admin-alert-success">{{ session('status') }}</div>
                    @endif

                    @yield('konten')
                </main>
            </div>
        </div>

        <form id="form-keluar-tab" method="POST" action="{{ route('admin.keluar') }}" hidden>
            @csrf
            <input type="hidden" name="alasan" value="tab-ditutup">
        </form>

        @include('admin.layouts.bottom-nav')

        <script>
            // Panel "Lainnya" pada menu bawah HP: dibuka lewat tombol, tertutup saat klik di luar atau tekan Esc.
            (function () {
                var wadah = document.getElementById('admin-bottom');
                var tombol = document.getElementById('admin-more-toggle');
                if (!wadah || !tombol) {
                    return;
                }
                function atur(terbuka) {
                    wadah.classList.toggle('is-open', terbuka);
                    tombol.setAttribute('aria-expanded', terbuka ? 'true' : 'false');
                }
                tombol.addEventListener('click', function (e) {
                    e.stopPropagation();
                    atur(!wadah.classList.contains('is-open'));
                });
                document.addEventListener('click', function (e) {
                    if (!wadah.contains(e.target)) { atur(false); }
                });
                document.addEventListener('keydown', function (e) {
                    if (e.key === 'Escape') { atur(false); }
                });
            })();
        </script>

        @stack('skrip')
    </body>
</html>
