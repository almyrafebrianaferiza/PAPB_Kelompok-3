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

];
