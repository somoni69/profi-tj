#!/bin/sh
# Railway сервис scheduler: Start Command = sh docker/start-scheduler.sh
# schedule:work сам запускает due-команды каждую минуту (system cron не нужен):
# billing:refund-expired-bids (hourly) — возврат откликов без обмена за 48 ч.
set -e

exec php artisan schedule:work