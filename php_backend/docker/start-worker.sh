#!/bin/sh
# Railway сервис queue-worker: Start Command = sh docker/start-worker.sh
# Очереди redis: матчинг OrderPublished, FCM-пуши, OTP fallback, вебхуки оплаты.
# --max-time=3600: плановый перезапуск воркера раз в час (Railway поднимет заново).
set -e

# --timeout=60 < retry_after=90 (config/queue.php): иначе задача может
# выполниться дважды (аудит M26).
exec php artisan queue:work redis \
    --sleep=3 \
    --tries=3 \
    --timeout=60 \
    --max-time=3600