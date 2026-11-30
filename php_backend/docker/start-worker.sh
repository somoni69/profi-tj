#!/bin/sh
# Railway сервис queue-worker: Start Command = sh docker/start-worker.sh
# Очереди redis: матчинг OrderPublished, FCM-пуши, OTP fallback, вебхуки оплаты.
#
# --max-time=3600 завершает queue:work с кодом 0. Политика Railway On Failure
# (она же единственная на Free и Trial; Always там нет) такой выход не
# перезапускает. Без цикла через час встают SMS, пуши и зачисления.
set -e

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
