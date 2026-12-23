<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// Simulasi kurir: memajukan perjalanan yang sedang berjalan.
// Hanya S2 yang menjalankan `schedule:run` lewat cron, jadi tidak ganda.
Schedule::command('simulasi:perbarui')->everyMinute()->withoutOverlapping();
