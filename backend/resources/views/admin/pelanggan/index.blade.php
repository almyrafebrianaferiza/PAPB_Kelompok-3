@extends('admin.layouts.app')

@section('konten')
    <div class="admin-page-head">
        <div>
            <h1>Pelanggan</h1>
            <p>Akun pembeli aplikasi. Reset kata sandi bila pembeli lupa dan menghubungi toko.</p>
        </div>
        <span class="admin-status-pill">
            <span class="admin-status-dot"></span>
            {{ $pelanggan->total() }} akun
        </span>
    </div>

    @if (session('sandi_sementara'))
        @php($reset = session('sandi_sementara'))
        <div class="admin-alert admin-alert-success" role="status">
            Kata sandi sementara untuk <strong>{{ $reset['nama'] }}</strong> ({{ $reset['email'] }}):
            <code style="font-size: 15px; user-select: all;">{{ $reset['sandi'] }}</code><br>
            <span style="font-size: 12px;">Hanya ditampilkan sekali. Sampaikan langsung ke pembeli; kata sandi lama sudah tidak berlaku.</span>
        </div>
    @endif

    <form method="GET" action="{{ route('admin.pelanggan.index') }}" style="display: flex; gap: 8px; margin-bottom: 14px;">
        <input type="search" name="cari" value="{{ $cari }}" class="admin-input" placeholder="Cari nama atau email" aria-label="Cari nama atau email">
        <button type="submit" class="admin-btn admin-btn-ghost">Cari</button>
    </form>

    <div class="admin-table-wrap">
        @if ($pelanggan->isEmpty())
            <div class="admin-empty">Belum ada pelanggan yang cocok.</div>
        @else
            <table class="admin-table">
                <thead>
                    <tr>
                        <th>Nama</th>
                        <th>Email</th>
                        <th>No. HP</th>
                        <th>Pesanan</th>
                        <th>Terdaftar</th>
                        <th>Aksi</th>
                    </tr>
                </thead>
                <tbody>
                    @foreach ($pelanggan as $item)
                        <tr>
                            <td><strong>{{ $item->nama }}</strong></td>
                            <td>{{ $item->email ?? '-' }}</td>
                            <td>{{ $item->no_hp ?? '-' }}</td>
                            <td>{{ $item->pesanan_count }}</td>
                            <td>{{ $item->created_at?->format('d M Y') ?? '-' }}</td>
                            <td>
                                <form method="POST" action="{{ route('admin.pelanggan.reset-sandi', $item) }}"
                                      onsubmit="return confirm({{ \Illuminate\Support\Js::from('Reset kata sandi '.$item->nama.'? Kata sandi lama langsung tidak berlaku.') }})">
                                    @csrf
                                    <button type="submit" class="admin-btn admin-btn-ghost">Reset Kata Sandi</button>
                                </form>
                            </td>
                        </tr>
                    @endforeach
                </tbody>
            </table>
        @endif
    </div>

    @include('admin.partials.pagination', ['paginator' => $pelanggan])
@endsection
