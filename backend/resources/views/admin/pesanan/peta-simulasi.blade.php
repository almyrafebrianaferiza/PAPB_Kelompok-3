{{-- Peta simulasi pengiriman (Leaflet + OpenStreetMap, tanpa API key). --}}
@php
    $perjalanan = $lacak['perjalanan'];
    $kurir = $lacak['kurir'];
    $adaPeta = $lacak['tujuan'] !== null && count($perjalanan['rute'] ?? []) >= 2;
    $dataPeta = [
        'toko' => $lacak['toko'],
        'tujuan' => $lacak['tujuan'],
        'rute' => $perjalanan['rute'],
        'posisi' => $perjalanan['posisi'],
        'motor' => $kurir['kendaraan'] === 'motor',
    ];
@endphp

<div class="admin-card">
    <div style="display: flex; align-items: center; justify-content: space-between; gap: 10px; flex-wrap: wrap;">
        <h2 style="margin: 0;">Lacak Kurir</h2>
        <span style="background: #FFB020; color: #171717; font-size: 11px; font-weight: 700; padding: 3px 10px; border-radius: 999px;">
            {{ $lacak['label'] }}
        </span>
    </div>

    <dl class="admin-detail-list" style="margin-top: 12px;">
        <div>
            <dt>Kurir Simulasi</dt>
            <dd>{{ $kurir['nama'] }} &middot; {{ $kurir['kode'] }} &middot; {{ $kurir['kendaraan_label'] }} ({{ $kurir['plat_nomor'] }})</dd>
        </div>
        <div>
            <dt>Status</dt>
            <dd>{{ $perjalanan['status_label'] }} &middot; {{ $perjalanan['progres'] }}%</dd>
        </div>
        <div>
            <dt>Estimasi Tiba</dt>
            <dd>{{ \Illuminate\Support\Carbon::parse($perjalanan['eta'])->timezone(config('app.timezone'))->format('d M Y, H:i') }}</dd>
        </div>
        <div>
            <dt>Jarak Rute</dt>
            <dd>{{ number_format($perjalanan['jarak_meter'] / 1000, 1, ',', '.') }} km{{ $perjalanan['sumber_rute'] === 'perkiraan' ? ' (rute perkiraan)' : '' }}</dd>
        </div>
    </dl>

    @if ($adaPeta)
        <div id="peta-simulasi" style="height: 320px; border-radius: 12px; margin-top: 14px; overflow: hidden; z-index: 0;"></div>
        <p class="admin-muted" style="font-size: 11.5px; margin-top: 6px;">
            Posisi saat halaman dibuka. Muat ulang halaman untuk posisi terbaru. Data peta &copy; OpenStreetMap.
        </p>
    @else
        <p class="admin-muted" style="font-size: 12.5px; margin-top: 12px;">
            Titik alamat penerima tidak ditemukan, jadi peta tidak ditampilkan. Status perjalanan tetap berjalan.
        </p>
    @endif
</div>

@if ($adaPeta)
    @push('skrip')
        <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css"
              integrity="sha256-p4NxAoJBhIIN+hmNHrzRCf9tD/miZyoHS5obTRR9BMY=" crossorigin="">
        <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"
                integrity="sha256-20nQCchB9co0qIjJZRGuk2/Z9VM+kNiyxNV1lvTlZBo=" crossorigin=""></script>
        <script>
            (function () {
                if (!window.L) { return; }
                const data = @json($dataPeta);
                const peta = L.map('peta-simulasi', { scrollWheelZoom: false });
                L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
                    maxZoom: 19,
                    attribution: '&copy; OpenStreetMap',
                }).addTo(peta);

                const ikon = (warna, teks) => L.divIcon({
                    className: '',
                    html: '<div style="background:' + warna + ';color:#fff;border:2px solid #fff;border-radius:999px;'
                        + 'width:30px;height:30px;display:flex;align-items:center;justify-content:center;'
                        + 'font:700 13px Poppins,sans-serif;box-shadow:0 2px 6px rgba(0,0,0,.35)">' + teks + '</div>',
                    iconSize: [30, 30],
                    iconAnchor: [15, 15],
                });

                const garis = L.polyline(data.rute, { color: '#F45A1E', weight: 5, opacity: 0.85 }).addTo(peta);
                L.marker([data.toko.lat, data.toko.lng], { icon: ikon('#171717', 'Z') })
                    .bindPopup('<b>' + @json($lacak['toko']['nama']) + '</b><br>' + @json($lacak['toko']['alamat']))
                    .addTo(peta);
                L.marker([data.tujuan.lat, data.tujuan.lng], { icon: ikon('#F45A1E', '&#8962;') })
                    .bindPopup('<b>Penerima</b><br>' + @json($pesanan->alamat_penerima))
                    .addTo(peta);
                if (data.posisi) {
                    L.marker([data.posisi.lat, data.posisi.lng], {
                        icon: ikon('#FFB020', data.motor ? '&#127949;' : '&#128666;'),
                        zIndexOffset: 1000,
                    }).bindPopup('Kurir simulasi').addTo(peta);
                }
                peta.fitBounds(garis.getBounds(), { padding: [24, 24] });
            })();
        </script>
    @endpush
@endif
