<!DOCTYPE html>
<html lang="id">
    <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <meta name="csrf-token" content="{{ csrf_token() }}">

        <title>Masuk Admin — Zenvorā</title>

        <link rel="preconnect" href="https://fonts.googleapis.com">
        <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
        <link href="https://fonts.googleapis.com/css2?family=Poppins:wght@300;400;500;600;700&display=swap" rel="stylesheet">
        <link rel="stylesheet" href="{{ asset('css/admin.css') }}">
    </head>
    <body>
        <main class="admin-login">
            <section class="admin-login-card">
                <div class="admin-login-brand">
                    <span class="admin-brand-mark">Z</span>
                    <h1>Masuk Panel Penjual</h1>
                    <p>Kelola pesanan, katalog, dan stok Zenvorā</p>
                </div>

                @if (session('status'))
                    <div class="admin-alert admin-alert-success">{{ session('status') }}</div>
                @endif

                @if ($errors->any())
                    <div class="admin-alert" style="background: rgba(229, 72, 77, 0.12); border-color: rgba(229, 72, 77, 0.35); color: #ff8d90;">
                        {{ $errors->first() }}
                    </div>
                @endif

                <form method="POST" action="{{ route('admin.masuk.proses') }}" id="form-masuk">
                    @csrf

                    <div class="admin-field">
                        <label for="email">Email Admin</label>
                        <input
                            id="email"
                            type="email"
                            name="email"
                            value="{{ old('email') }}"
                            class="admin-input @error('email') is-invalid @enderror"
                            placeholder="admin@zenvora.test"
                            autocomplete="username"
                            autofocus
                            required
                        >
                    </div>

                    <div class="admin-field">
                        <label for="password">Kata Sandi</label>
                        <div class="admin-password">
                            <input
                                id="password"
                                type="password"
                                name="password"
                                class="admin-input @error('password') is-invalid @enderror"
                                placeholder="••••••••"
                                autocomplete="current-password"
                                required
                            >
                            <button
                                type="button"
                                class="admin-password-toggle"
                                data-toggle-password="password"
                                aria-label="Tampilkan kata sandi"
                                aria-pressed="false"
                                title="Tampilkan kata sandi"
                            >
                                <svg class="ikon-mata" viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                                    <path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z"/>
                                    <circle cx="12" cy="12" r="3"/>
                                </svg>
                                <svg class="ikon-mata-coret" viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" hidden>
                                    <path d="M17.94 17.94A10.07 10.07 0 0 1 12 19c-6.5 0-10-7-10-7a18.5 18.5 0 0 1 5.06-5.94"/>
                                    <path d="M9.9 4.24A9.12 9.12 0 0 1 12 4c6.5 0 10 7 10 7a18.5 18.5 0 0 1-2.16 3.19"/>
                                    <path d="M14.12 14.12a3 3 0 1 1-4.24-4.24"/>
                                    <line x1="2" y1="2" x2="22" y2="22"/>
                                </svg>
                            </button>
                        </div>
                    </div>

                    <button type="submit" class="admin-btn admin-btn-primary admin-btn-block">Masuk ke Panel</button>
                </form>

                @if (config('app.debug'))
                    <p class="admin-login-hint">
                        Mode pengembangan aktif. Kredensial awal:
                        <code>{{ config('admin.email') }}</code> /
                        <code>{{ config('admin.password') }}</code>
                    </p>
                @endif
            </section>
        </main>

        <script>
            // Tandai tab ini sebagai tab admin yang sah; layout panel memeriksa penanda ini.
            try {
                window.sessionStorage.removeItem('zenvora-admin-tab');
            } catch (galat) {}
            document.getElementById('form-masuk').addEventListener('submit', function () {
                try {
                    window.sessionStorage.setItem('zenvora-admin-tab', 'aktif');
                } catch (galat) {}
            });

            // Ikon mata: menampilkan/menyembunyikan kata sandi agar admin bisa memastikan ketikannya benar.
            document.querySelectorAll('[data-toggle-password]').forEach(function (tombol) {
                var input = document.getElementById(tombol.dataset.togglePassword);

                tombol.addEventListener('click', function () {
                    var terlihat = input.type === 'password';
                    var label = terlihat ? 'Sembunyikan kata sandi' : 'Tampilkan kata sandi';

                    input.type = terlihat ? 'text' : 'password';
                    tombol.setAttribute('aria-pressed', String(terlihat));
                    tombol.setAttribute('aria-label', label);
                    tombol.title = label;
                    tombol.querySelector('.ikon-mata').hidden = terlihat;
                    tombol.querySelector('.ikon-mata-coret').hidden = !terlihat;
                    input.focus();
                });
            });
        </script>
    </body>
</html>
