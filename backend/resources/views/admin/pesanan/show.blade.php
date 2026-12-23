@extends('admin.layouts.app')

@php
    $labelAksi = [
        'menunggu_konfirmasi' => 'Verifikasi Menunggu Konfirmasi',
        'diproses' => 'Mulai Kemas',
        'selesai' => 'Tandai Selesai',
        'dibatalkan' => 'Batalkan Pesanan',
    ];
@endphp

@section('konten')
    <div class="admin-page-head">
        <div>
            <p class="admin-crumb"><a href="{{ route('admin.pesanan.index') }}">Pesanan Masuk</a> / Rincian</p>
            <h1>{{ $pesanan->nomor_pesanan }}</h1>
            <p>Dibuat {{ $pesanan->created_at->format('d F Y, H:i') }} WIB</p>
        </div>
        <div>@include('admin.partials.badge-status', ['status' => $pesanan->status])</div>
    </div>

    @if ($errors->any())
        <div class="admin-alert" style="background: rgba(229, 72, 77, 0.12); border-color: rgba(229, 72, 77, 0.35); color: #ff8d90;">
            {{ $errors->first() }}
        </div>
    @endif

    <section class="admin-detail-grid">
        <div class="admin-stack">
            <div class="admin-table-wrap">
                <div class="admin-table-head">
                    <h2>Item Pesanan</h2>
                    <span class="admin-muted" style="font-size: 11.5px;">{{ $pesanan->detail->sum('jumlah') }} unit</span>
                </div>

                <table class="admin-table">
                    <thead>
                        <tr>
                            <th>Produk</th>
                            <th style="text-align: center;">Qty</th>
                            <th style="text-align: right;">Harga</th>
                            <th>Nomor Seri</th>
                        </tr>
                    </thead>
                    <tbody>
                        @foreach ($pesanan->detail as $detail)
                            <tr>
                                <td><strong>{{ $detail->nama_produk }}</strong></td>
                                <td style="text-align: center;">{{ $detail->jumlah }}</td>
                                <td style="text-align: right;">Rp {{ number_format($detail->harga_satuan, 0, ',', '.') }}</td>
                                <td>
                                    @forelse ($detail->unit as $unit)
                                        <span class="admin-chip">{{ $unit->nomor_seri }}</span>
                                    @empty
                                        <span class="admin-muted" style="font-size: 11px;">Belum dialokasikan</span>
                                    @endforelse
                                </td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>

            <div class="admin-table-wrap">
                <div class="admin-table-head">
                    <h2>Riwayat Status</h2>
                </div>

                @if ($pesanan->riwayatStatus->isEmpty())
                    <div class="admin-empty">Belum ada riwayat tercatat untuk pesanan ini.</div>
                @else
                    <table class="admin-table">
                        <thead>
                            <tr>
                                <th>Waktu</th>
                                <th>Dari</th>
                                <th>Ke</th>
                                <th>Oleh</th>
                                <th>Catatan</th>
                            </tr>
                        </thead>
                        <tbody>
                            @foreach ($pesanan->riwayatStatus as $riwayat)
                                <tr>
                                    <td>{{ $riwayat->created_at->format('d M Y, H:i') }}</td>
                                    <td>
                                        @if ($riwayat->status_dari)
                                            @include('admin.partials.badge-status', ['status' => $riwayat->status_dari])
                                        @else
                                            <span class="admin-muted">-</span>
                                        @endif
                                    </td>
                                    <td>@include('admin.partials.badge-status', ['status' => $riwayat->status_ke])</td>
                                    <td>{{ ucfirst($riwayat->oleh) }}</td>
                                    <td>{{ $riwayat->catatan ?? '-' }}</td>
                                </tr>
                            @endforeach
                        </tbody>
                    </table>
                @endif
            </div>

            <div class="admin-card">
                <h2>Informasi Pengiriman</h2>
                <dl class="admin-detail-list">
                    <div>
                        <dt>Nama Penerima</dt>
                        <dd>{{ $pesanan->nama_penerima }}</dd>
                    </div>
                    <div>
                        <dt>Alamat</dt>
                        <dd>{{ $pesanan->alamat_penerima }}</dd>
                    </div>
                    <div>
                        <dt>Kota Tujuan</dt>
                        <dd>{{ $pesanan->kota_tujuan ?? '-' }}@if ($pesanan->zona_tujuan) ({{ ['kota' => 'Dalam kota', 'jawa' => 'Luar kota', 'nusantara' => 'Luar pulau'][$pesanan->zona_tujuan] ?? $pesanan->zona_tujuan }})@endif</dd>
                    </div>
                    <div>
                        <dt>Kurir</dt>
                        <dd>{{ $pesanan->kurir?->nama }} ({{ $pesanan->kurir?->wilayah }})</dd>
                    </div>
                    <div>
                        <dt>Metode Pembayaran</dt>
                        <dd>{{ $pesanan->metodePembayaran?->nama }}</dd>
                    </div>
                    <div>
                        <dt>Berat Tertagih</dt>
                        <dd>{{ $pesanan->berat_kg_tertagih }} kg ({{ $pesanan->total_berat_gram }} gram)</dd>
                    </div>
                    <div>
                        <dt>Nomor Resi</dt>
                        <dd>{{ $pesanan->nomor_resi ?? 'Belum diinput' }}</dd>
                    </div>
                </dl>
            </div>

            @if ($lacak && $lacak['tersedia'])
                @include('admin.pesanan.peta-simulasi', ['lacak' => $lacak])
            @endif
        </div>

        <div class="admin-stack">
            <div class="admin-card">
                <h2>Ringkasan Biaya</h2>
                <dl class="admin-detail-list">
                    <div>
                        <dt>Subtotal</dt>
                        <dd>Rp {{ number_format($pesanan->subtotal, 0, ',', '.') }}</dd>
                    </div>
                    <div>
                        <dt>Ongkir</dt>
                        <dd>Rp {{ number_format($pesanan->ongkir, 0, ',', '.') }}</dd>
                    </div>
                    <div class="is-total">
                        <dt>Total</dt>
                        <dd>Rp {{ number_format($pesanan->total, 0, ',', '.') }}</dd>
                    </div>
                </dl>
            </div>

            <div class="admin-card">
                <h2>Pembayaran</h2>
                @if ($pesanan->pembayaran)
                    <dl class="admin-detail-list">
                        <div>
                            <dt>Order ID Gateway</dt>
                            <dd>{{ $pesanan->pembayaran->order_id }}</dd>
                        </div>
                        <div>
                            <dt>Status Gateway</dt>
                            <dd>{{ $pesanan->pembayaran->status }}</dd>
                        </div>
                        <div>
                            <dt>Jenis Pembayaran</dt>
                            <dd>{{ $pesanan->pembayaran->jenis_pembayaran ?? '-' }}</dd>
                        </div>
                        <div>
                            <dt>Dibayar Pada</dt>
                            <dd>{{ $pesanan->pembayaran->dibayar_pada?->format('d F Y, H:i') ?? '-' }}</dd>
                        </div>
                    </dl>
                @else
                    <div class="admin-placeholder">Pembeli belum memulai pembayaran.</div>
                @endif
                <p class="admin-muted" style="font-size: 11.5px; margin-top: 8px;">
                    Status dibayar hanya berubah lewat notifikasi terverifikasi dari payment gateway.
                </p>
            </div>

            <div class="admin-card">
                <h2>Aksi Fulfillment</h2>
                <p style="margin-bottom: 14px;">Status mengikuti alur pesanan yang sah.</p>

                @if (empty($statusBerikutnya))
                    <div class="admin-placeholder">Pesanan ini sudah final dan tidak dapat diubah lagi.</div>
                @else
                    <div class="admin-action-stack">
                        @foreach ($statusBerikutnya as $status)
                            @if ($status->value === 'dikirim')
                                <form method="POST" action="{{ route('admin.pesanan.resi', $pesanan) }}" class="admin-inline-form">
                                    @csrf
                                    <div class="admin-field" style="margin-bottom: 0;">
                                        <label for="nomor_resi">Nomor Resi {{ $pesanan->kurir?->nama }}</label>
                                        <input
                                            id="nomor_resi"
                                            type="text"
                                            name="nomor_resi"
                                            value="{{ old('nomor_resi', $pesanan->nomor_resi) }}"
                                            class="admin-input @error('nomor_resi') is-invalid @enderror"
                                            placeholder="Contoh: JNE1234567890"
                                            required
                                        >
                                    </div>
                                    <button type="submit" class="admin-btn admin-btn-primary admin-btn-block">Simpan Resi &amp; Kirim</button>
                                </form>
                            @else
                                <form method="POST" action="{{ route('admin.pesanan.status', $pesanan) }}"
                                      @if ($status->value === 'dibatalkan') onsubmit="return confirm('Batalkan pesanan ini? Unit akan otomatis dikembalikan ke stok tersedia.')" @endif>
                                    @csrf
                                    <input type="hidden" name="status" value="{{ $status->value }}">
                                    <button type="submit" class="admin-btn admin-btn-block {{ $status->value === 'dibatalkan' ? 'admin-btn-danger' : 'admin-btn-primary' }}">
                                        {{ $labelAksi[$status->value] ?? $status->value }}
                                    </button>
                                </form>
                            @endif
                        @endforeach
                    </div>

                    @if ($pesanan->status === 'dikirim')
                        <form method="POST" action="{{ route('admin.pesanan.resi', $pesanan) }}" class="admin-inline-form" style="margin-top: 14px;">
                            @csrf
                            <div class="admin-field" style="margin-bottom: 0;">
                                <label for="nomor_resi">Perbarui Nomor Resi</label>
                                <input id="nomor_resi" type="text" name="nomor_resi" value="{{ $pesanan->nomor_resi }}" class="admin-input" required>
                            </div>
                            <button type="submit" class="admin-btn admin-btn-ghost admin-btn-block">Perbarui Resi</button>
                        </form>

                        <form method="POST" action="{{ route('admin.pesanan.posisi', $pesanan) }}" class="admin-inline-form" style="margin-top: 14px;">
                            @csrf
                            <div class="admin-field" style="margin-bottom: 0;">
                                <label for="catatan">Update Posisi Paket</label>
                                <input
                                    id="catatan"
                                    type="text"
                                    name="catatan"
                                    value="{{ old('catatan') }}"
                                    maxlength="150"
                                    class="admin-input @error('catatan') is-invalid @enderror"
                                    placeholder="Contoh: Paket tiba di hub Surabaya"
                                    required
                                >
                            </div>
                            <button type="submit" class="admin-btn admin-btn-primary admin-btn-block">Tambah ke Linimasa</button>
                        </form>

                        <form method="POST" action="{{ route('admin.pesanan.foto-bukti', $pesanan) }}" enctype="multipart/form-data" class="admin-inline-form" style="margin-top: 14px;">
                            @csrf
                            <div class="admin-field" style="margin-bottom: 0;">
                                <label for="foto">{{ $pesanan->foto_bukti_sampai ? 'Ganti Foto Bukti Sampai' : 'Foto Bukti Paket Sampai' }}</label>
                                <input
                                    id="foto"
                                    type="file"
                                    name="foto"
                                    accept="image/jpeg,image/png,image/webp"
                                    class="admin-input @error('foto') is-invalid @enderror"
                                    required
                                >
                            </div>
                            <button type="submit" class="admin-btn admin-btn-ghost admin-btn-block">Unggah Foto Bukti</button>
                        </form>
                    @endif

                @endif

                @if ($pesanan->foto_bukti_url)
                    <div style="margin-top: 14px;">
                        <p class="admin-muted" style="font-size: 12px; margin-bottom: 6px;">Foto bukti paket sampai</p>
                        <a href="{{ $pesanan->foto_bukti_url }}" target="_blank" rel="noopener">
                            <img src="{{ $pesanan->foto_bukti_url }}" alt="Foto bukti paket sampai" style="width: 100%; border-radius: 8px;">
                        </a>
                    </div>
                @endif
            </div>
        </div>
    </section>
@endsection
