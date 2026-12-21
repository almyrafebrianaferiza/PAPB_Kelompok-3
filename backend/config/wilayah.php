<?php

/*
|--------------------------------------------------------------------------
| Wilayah Pengiriman
|--------------------------------------------------------------------------
|
| Toko berada di Malang. Zona tujuan tidak ditulis per kota, tetapi dihitung
| oleh ServisWilayah:
|   - kota      : kota/kabupaten yang tercantum di "kota_asal" (Malang Raya)
|   - jawa      : provinsi yang tercantum di "provinsi_jawa"
|   - nusantara : selain itu (luar Pulau Jawa)
|
| ID kota bersifat tetap karena disimpan di antrean checkout aplikasi.
| Tambahkan kota baru dengan ID baru; jangan mengubah ID yang sudah ada.
|
*/

return [

    'kota_asal' => [1, 2, 3],

    'provinsi_jawa' => [
        'Jawa Timur',
        'Jawa Tengah',
        'DI Yogyakarta',
        'Jawa Barat',
        'DKI Jakarta',
        'Banten',
    ],

    'kota' => [
        ['id' => 1, 'nama' => 'Kota Malang', 'provinsi' => 'Jawa Timur'],
        ['id' => 2, 'nama' => 'Kabupaten Malang', 'provinsi' => 'Jawa Timur'],
        ['id' => 3, 'nama' => 'Kota Batu', 'provinsi' => 'Jawa Timur'],

        ['id' => 4, 'nama' => 'Kota Surabaya', 'provinsi' => 'Jawa Timur'],
        ['id' => 5, 'nama' => 'Kabupaten Sidoarjo', 'provinsi' => 'Jawa Timur'],
        ['id' => 6, 'nama' => 'Kota Pasuruan', 'provinsi' => 'Jawa Timur'],
        ['id' => 7, 'nama' => 'Kota Kediri', 'provinsi' => 'Jawa Timur'],
        ['id' => 8, 'nama' => 'Kota Blitar', 'provinsi' => 'Jawa Timur'],
        ['id' => 9, 'nama' => 'Kota Madiun', 'provinsi' => 'Jawa Timur'],
        ['id' => 10, 'nama' => 'Kabupaten Jember', 'provinsi' => 'Jawa Timur'],
        ['id' => 11, 'nama' => 'Kabupaten Banyuwangi', 'provinsi' => 'Jawa Timur'],
        ['id' => 12, 'nama' => 'Kabupaten Gresik', 'provinsi' => 'Jawa Timur'],
        ['id' => 13, 'nama' => 'Kota Mojokerto', 'provinsi' => 'Jawa Timur'],

        ['id' => 14, 'nama' => 'Kota Semarang', 'provinsi' => 'Jawa Tengah'],
        ['id' => 15, 'nama' => 'Kota Surakarta', 'provinsi' => 'Jawa Tengah'],
        ['id' => 16, 'nama' => 'Kota Yogyakarta', 'provinsi' => 'DI Yogyakarta'],
        ['id' => 17, 'nama' => 'Kabupaten Sleman', 'provinsi' => 'DI Yogyakarta'],
        ['id' => 18, 'nama' => 'Kota Bandung', 'provinsi' => 'Jawa Barat'],
        ['id' => 19, 'nama' => 'Kota Bekasi', 'provinsi' => 'Jawa Barat'],
        ['id' => 20, 'nama' => 'Kota Bogor', 'provinsi' => 'Jawa Barat'],
        ['id' => 21, 'nama' => 'Kota Jakarta Pusat', 'provinsi' => 'DKI Jakarta'],
        ['id' => 22, 'nama' => 'Kota Jakarta Selatan', 'provinsi' => 'DKI Jakarta'],
        ['id' => 23, 'nama' => 'Kota Tangerang', 'provinsi' => 'Banten'],
        ['id' => 24, 'nama' => 'Kota Serang', 'provinsi' => 'Banten'],

        ['id' => 25, 'nama' => 'Kota Denpasar', 'provinsi' => 'Bali'],
        ['id' => 26, 'nama' => 'Kota Mataram', 'provinsi' => 'Nusa Tenggara Barat'],
        ['id' => 27, 'nama' => 'Kota Kupang', 'provinsi' => 'Nusa Tenggara Timur'],
        ['id' => 28, 'nama' => 'Kota Medan', 'provinsi' => 'Sumatera Utara'],
        ['id' => 29, 'nama' => 'Kota Padang', 'provinsi' => 'Sumatera Barat'],
        ['id' => 30, 'nama' => 'Kota Pekanbaru', 'provinsi' => 'Riau'],
        ['id' => 31, 'nama' => 'Kota Batam', 'provinsi' => 'Kepulauan Riau'],
        ['id' => 32, 'nama' => 'Kota Palembang', 'provinsi' => 'Sumatera Selatan'],
        ['id' => 33, 'nama' => 'Kota Bandar Lampung', 'provinsi' => 'Lampung'],
        ['id' => 34, 'nama' => 'Kota Pontianak', 'provinsi' => 'Kalimantan Barat'],
        ['id' => 35, 'nama' => 'Kota Banjarmasin', 'provinsi' => 'Kalimantan Selatan'],
        ['id' => 36, 'nama' => 'Kota Samarinda', 'provinsi' => 'Kalimantan Timur'],
        ['id' => 37, 'nama' => 'Kota Balikpapan', 'provinsi' => 'Kalimantan Timur'],
        ['id' => 38, 'nama' => 'Kota Makassar', 'provinsi' => 'Sulawesi Selatan'],
        ['id' => 39, 'nama' => 'Kota Manado', 'provinsi' => 'Sulawesi Utara'],
        ['id' => 40, 'nama' => 'Kota Ambon', 'provinsi' => 'Maluku'],
        ['id' => 41, 'nama' => 'Kota Jayapura', 'provinsi' => 'Papua'],
    ],

];
