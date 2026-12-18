<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Resend, Postmark, AWS, and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    // Firebase Cloud Messaging: jalur file JSON akun layanan (jangan di-commit)
    'fcm' => [
        'kredensial' => env('FCM_KREDENSIAL'),
    ],

    'midtrans' => [
        'server_key' => env('MIDTRANS_SERVER_KEY'),
        'client_key' => env('MIDTRANS_CLIENT_KEY'),
        // Dashboard > Settings > Access Keys. Kosong = sama dengan server key (akun lama).
        'signature_key' => env('MIDTRANS_SIGNATURE_KEY'),
        'is_production' => (bool) env('MIDTRANS_IS_PRODUCTION', false),
        // Sebelum menandai dibayar, status transaksi dikonfirmasi ulang ke API Midtrans.
        'konfirmasi_status' => (bool) env('MIDTRANS_KONFIRMASI_STATUS', true),
    ],

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

];
