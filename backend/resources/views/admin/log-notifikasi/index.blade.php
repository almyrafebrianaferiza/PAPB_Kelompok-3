@extends('admin.layouts.app')

@section('konten')
    <div class="admin-page-head">
        <div>
            <h1>Log Notifikasi Pembayaran</h1>
            <p>Setiap notifikasi dari payment gateway, termasuk yang ditolak dan ganda.</p>
        </div>
        <span class="admin-status-pill">
            <span class="admin-status-dot"></span>
            {{ $log->total() }} notifikasi
        </span>
    </div>

    <nav class="admin-tabs" aria-label="Filter notifikasi">
        @foreach (['' => 'Semua', 'tidak_valid' => 'Signature Tidak Valid', 'ganda' => 'Ganda'] as $nilai => $label)
            <a href="{{ route('admin.log-notifikasi.index', array_filter(['filter' => $nilai, 'cari' => $cari])) }}"
               class="admin-tab {{ (string) $filter === $nilai ? 'is-active' : '' }}">
                {{ $label }}
            </a>
        @endforeach
    </nav>

    <form method="GET" action="{{ route('admin.log-notifikasi.index') }}" style="display: flex; gap: 8px; margin-bottom: 14px;">
        @if ($filter)
            <input type="hidden" name="filter" value="{{ $filter }}">
        @endif
        <input type="search" name="cari" value="{{ $cari }}" class="admin-input" placeholder="Cari order ID" aria-label="Cari order ID">
        <button type="submit" class="admin-btn admin-btn-ghost">Cari</button>
    </form>

    <div class="admin-table-wrap">
        @if ($log->isEmpty())
            <div class="admin-empty">Belum ada notifikasi pada filter ini.</div>
        @else
            <table class="admin-table">
                <thead>
                    <tr>
                        <th>Waktu</th>
                        <th>Order ID</th>
                        <th>Status Transaksi</th>
                        <th>Signature</th>
                        <th>Hasil</th>
                        <th>Server</th>
                    </tr>
                </thead>
                <tbody>
                    @foreach ($log as $item)
                        <tr>
                            <td>{{ $item->created_at->format('d M Y, H:i:s') }}</td>
                            <td><strong>{{ $item->order_id ?? '-' }}</strong></td>
                            <td>{{ $item->transaction_status ?? '-' }}</td>
                            <td>
                                <span class="admin-badge {{ $item->signature_valid ? 'admin-badge-success' : 'admin-badge-danger' }}">
                                    {{ $item->signature_valid ? 'Valid' : 'Tidak valid' }}
                                </span>
                            </td>
                            <td>
                                @if ($item->diproses)
                                    <span class="admin-badge admin-badge-success">Diproses</span>
                                @else
                                    <span class="admin-badge {{ $item->alasan === 'ganda' ? 'admin-badge-warning' : 'admin-badge-muted' }}">
                                        {{ str_replace('_', ' ', $item->alasan ?? 'tidak diproses') }}
                                    </span>
                                @endif
                            </td>
                            <td>{{ $item->server ?? '-' }}</td>
                        </tr>
                    @endforeach
                </tbody>
            </table>
        @endif
    </div>

    @include('admin.partials.pagination', ['paginator' => $log])
@endsection
