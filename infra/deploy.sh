#!/usr/bin/env bash
# Perbarui server aplikasi. S2: PERAN=primary ./infra/deploy.sh   S3: ./infra/deploy.sh
set -euo pipefail

cd "${APP_DIR:-/var/www/zenvora}"
git pull --ff-only

cd backend
composer install --no-dev --optimize-autoloader --no-interaction

# Migrasi hanya di primary; replika menerimanya lewat replikasi
if [ "${PERAN:-}" = "primary" ]; then
    php artisan migrate --force
fi

php artisan config:cache
php artisan route:cache
php artisan view:cache
sudo systemctl reload php8.3-fpm
