#!/bin/sh
# Railway сервис api-core: CMD образа (Dockerfile).
set -e

php artisan migrate --force
php artisan config:cache
php artisan route:cache

exec php artisan octane:frankenphp \
    --host=0.0.0.0 \
    --port="${PORT:-8000}" \
    --workers="${OCTANE_WORKERS:-4}" \
    --max-requests=500