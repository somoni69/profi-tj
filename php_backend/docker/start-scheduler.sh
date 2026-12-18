#!/bin/sh
# Railway сервис scheduler: Start Command = sh docker/start-scheduler.sh
# schedule:work сам запускает due-команды каждую минуту (system cron не нужен):
# billing:refund-expired-bids и billing:reconcile-pending-invoices — hourly,
# push-deliveries:prune — daily (чистка реестра доставок push).
#
# Цикл по той же причине, что у воркера: чистый выход с кодом 0 Railway
# On Failure не поднимает, а Always на Free/Trial недоступен.
set -e

# Те же дефолты, что в start-api.sh: без них планировщик поднялся бы с
# APP_ENV=production из конфига, но APP_DEBUG остался бы неявным.
export APP_ENV="${APP_ENV:-production}"
export APP_DEBUG="${APP_DEBUG:-false}"

# shellcheck disable=SC1091
. docker/prepare-runtime.sh

while true; do
  php artisan schedule:work || echo "scheduler exited with status $?" >&2
  sleep 1
done
