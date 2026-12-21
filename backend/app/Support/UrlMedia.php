<?php

namespace App\Support;

/**
 * Alamat publik berkas di disk "public", dilayani rute /media/storage/{path}.
 */
class UrlMedia
{
    public static function untuk(?string $path): ?string
    {
        if (! $path) {
            return null;
        }

        $basis = app()->runningInConsole()
            ? rtrim((string) config('app.url'), '/')
            : request()->getSchemeAndHttpHost();

        return $basis.'/media/storage/'.$path;
    }
}
