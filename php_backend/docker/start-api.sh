#!/bin/sh
# Railway сервис api-core: CMD образа (Dockerfile).
set -e

export APP_ENV="${APP_ENV:-production}"
export APP_DEBUG="${APP_DEBUG:-false}"

# shellcheck disable=SC1091
. docker/prepare-runtime.sh

# --isolated: миграции выполняет только одна реплика (аудит M19),
# остальные ждут снятия блокировки.
php artisan migrate --force --isolated
php artisan config:cache
# Ускорение первого открытия /admin. Не критично: сбой не должен ронять API.
php artisan view:cache || echo "view:cache failed, continuing" >&2
php artisan filament:optimize || echo "filament:optimize failed, continuing" >&2
# route:cache здесь нельзя: routes/api.php и routes/web.php — замыкания,
# artisan завершится до запуска Octane.

exec php artisan octane:frankenphp \
    --host=0.0.0.0 \
    --port="${PORT:-8000}" \
    --workers="${OCTANE_WORKERS:-4}" \
    --max-requests=500
