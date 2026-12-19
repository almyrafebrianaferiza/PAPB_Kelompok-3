# Infrastruktur dua server

| Server | Peran |
|---|---|
| S1 | Nginx load balancer (round robin) |
| S2 | Laravel + MySQL primary |
| S3 | Laravel + MySQL replika |

## Berkas unggahan dipakai bersama

Gambar produk disimpan di `backend/storage/app/public`. Unggahan lewat admin hanya tertulis di server yang melayani request itu, jadi folder tersebut di S2 diekspor lewat NFS dan dipasang di S3 pada jalur yang sama.

Gambar bawaan di folder itu ikut dilacak git. Di S3 folder tersebut adalah mount NFS milik S2, jadi perbarui S2 lebih dahulu, baru S3.

## Session, cache, dan antrean

Ketiganya memakai koneksi `mysql_primary` (lihat `backend/.env.example`), sehingga login admin tidak terlempar saat request berpindah server dan tidak terpengaruh jeda replikasi.

## Deploy

```bash
PERAN=primary ./infra/deploy.sh   # S2 (menjalankan migrasi)
./infra/deploy.sh                 # S3
```

Skrip dijalankan user deploy (mis. `zenvora`), sedangkan PHP-FPM berjalan sebagai `www-data`. Agar keduanya bisa menulis cache, atur sekali di S2 dan S3:

```bash
cd /var/www/zenvora/backend
sudo chown -R zenvora:www-data storage bootstrap/cache
sudo chmod -R ug+rwX storage bootstrap/cache
sudo find storage bootstrap/cache -type d -exec chmod g+s {} +
```

Di belakang proxy, isi `TRUSTED_PROXIES` pada `.env` dengan IP S1.
