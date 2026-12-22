<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Lokasi toko (titik awal setiap pengiriman)
    |--------------------------------------------------------------------------
    | Koordinat Garden Palma Estate, Dinoyo, Lowokwaru, Kota Malang menurut
    | OpenStreetMap (diperiksa 22 Des 2026). Ubah lewat .env bila perlu.
    */
    'toko' => [
        'nama' => env('TOKO_NAMA', 'Zenvora Official Store'),
        'alamat' => env('TOKO_ALAMAT', 'Perumahan Garden Palma, Dinoyo, Lowokwaru, Kota Malang, Jawa Timur'),
        'lat' => (float) env('TOKO_LAT', -7.9367275),
        'lng' => (float) env('TOKO_LNG', 112.6136713),
    ],

    /*
    |--------------------------------------------------------------------------
    | Simulasi kurir
    |--------------------------------------------------------------------------
    | Mode demo: durasi perjalanan dipadatkan per zona (detik), bukan waktu
    | tempuh sungguhan. Kendaraan mengikuti zona.
    */
    'simulasi' => [
        'durasi_detik' => [
            'kota' => (int) env('SIMULASI_DURASI_KOTA', 300),
            'jawa' => (int) env('SIMULASI_DURASI_JAWA', 600),
            'nusantara' => (int) env('SIMULASI_DURASI_NUSANTARA', 900),
        ],
        'kendaraan' => [
            'kota' => 'motor',
            'jawa' => 'mobil_box',
            'nusantara' => 'mobil_box',
        ],
        // Status "hampir sampai" saat progres mencapai persen ini
        // atau sisa jarak tidak lebih dari ambang meter ini.
        'hampir_sampai_persen' => 85,
        'hampir_sampai_meter' => 1000,
        // Fase "kurir mengambil paket" di awal perjalanan (persen)
        'diambil_persen' => 5,
    ],

    /*
    |--------------------------------------------------------------------------
    | Layanan peta (tanpa API key)
    |--------------------------------------------------------------------------
    | Kosongkan URL untuk mematikan panggilan keluar (mis. saat pengujian):
    | rute memakai perkiraan dan pesanan tanpa koordinat tampil tanpa peta.
    */
    'layanan' => [
        'rute_url' => env('PETA_RUTE_URL', 'https://router.project-osrm.org'),
        'geocoding_url' => env('PETA_GEOCODING_URL', 'https://nominatim.openstreetmap.org'),
        'user_agent' => env('PETA_USER_AGENT', 'ZenvoraBackend/1.0 (proyek akademik)'),
        'batas_waktu_detik' => (int) env('PETA_BATAS_WAKTU', 6),
    ],

];
