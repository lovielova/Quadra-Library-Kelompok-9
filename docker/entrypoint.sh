#!/bin/sh
set -e
cd /var/www/html

if [ -z "$APP_KEY" ]; then
  echo "ERROR: APP_KEY kosong. Isi APP_KEY di file .env (lihat panduan)." >&2
  exit 1
fi

mkdir -p storage/framework/cache/data storage/framework/sessions storage/framework/views storage/logs storage/app/public bootstrap/cache
chown -R www-data:www-data storage bootstrap/cache

# Tunggu MySQL siap menerima koneksi (maks ~2 menit)
php -r '
$h = getenv("DB_HOST"); $p = getenv("DB_PORT") ?: "3306";
$d = getenv("DB_DATABASE"); $u = getenv("DB_USERNAME"); $w = getenv("DB_PASSWORD");
for ($i = 0; $i < 60; $i++) {
    try { new PDO("mysql:host=$h;port=$p;dbname=$d", $u, $w); exit(0); }
    catch (Throwable $e) { fwrite(STDERR, "Menunggu database...\n"); sleep(2); }
}
exit(1);
'

php artisan package:discover --ansi

if [ "${RUN_MIGRATIONS:-true}" = "true" ]; then
  php artisan migrate --force
fi

rm -rf public/storage
php artisan storage:link

php artisan config:cache
php artisan view:cache

exec "$@"
