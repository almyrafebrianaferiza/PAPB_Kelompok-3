<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Kategori Produk Resmi
    |--------------------------------------------------------------------------
    | Nilai persis kontrak api-contract (Bagian 2.1). Digunakan oleh aturan
    | validasi produk di web admin.
    */

    'kategori' => ['gadget', 'laptop', 'tv', 'monitor', 'tablet'],

    /*
    |--------------------------------------------------------------------------
    | Flag Demo Galat
    |--------------------------------------------------------------------------
    | Dibaca MiddlewareDemo untuk perekaman video demo E5.
    */

    'paksa_galat' => filter_var(env('ZENVORA_PAKSA_GALAT', false), FILTER_VALIDATE_BOOLEAN),

    'lambat_detik' => (int) env('ZENVORA_LAMBAT_DETIK', 0),

    /*
    |--------------------------------------------------------------------------
    | Rekening Tujuan Transfer Manual
    |--------------------------------------------------------------------------
    | Ditampilkan di aplikasi sebagai instruksi transfer untuk pesanan dengan
    | metode transfer_manual. Nilai bawaan adalah rekening simulasi.
    */

    'rekening' => [
        'bank' => env('ZENVORA_REKENING_BANK', 'BCA'),
        'nomor' => env('ZENVORA_REKENING_NOMOR', '8720 1234 56'),
        'atas_nama' => env('ZENVORA_REKENING_ATAS_NAMA', 'PT Zenvora Digital Indonesia'),
    ],

];
