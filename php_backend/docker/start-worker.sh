#!/bin/sh
# Railway сервис queue-worker: Start Command = sh docker/start-worker.sh
# Очереди redis: матчинг OrderPublished, FCM-пуши, OTP fallback, вебхуки оплаты.
#
# --max-time=3600 завершает queue:work с кодом 0. Политика Railway On Failure
# (она же единственная на Free и Trial; Always там нет) такой выход не
# перезапускает. Без цикла через час встают SMS, пуши и зачисления.
set -e

# Те же дефолты, что в start-api.sh: без них воркер поднялся бы с
# APP_ENV=production из конфига, но APP_DEBUG остался бы неявным.
export APP_ENV="${APP_ENV:-production}"
export APP_DEBUG="${APP_DEBUG:-false}"

# shellcheck disable=SC1091
. docker/prepare-runtime.sh

while true; do
  # --timeout=60 < retry_after=90 (config/queue.php): иначе задача может
  # выполниться дважды (аудит M26).
  php artisan queue:work redis \
    --sleep=3 \
    --tries=3 \
    --timeout=60 \
    --max-time=3600 || echo "queue-worker exited with status $?" >&2
  sleep 1
done
