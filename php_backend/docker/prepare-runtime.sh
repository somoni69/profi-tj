#!/bin/sh
# Подключать через `. docker/prepare-runtime.sh` из каталога /app,
# чтобы export FCM_CREDENTIALS остался в процессе старта.
set -e

if [ -n "${FCM_CREDENTIALS_BASE64:-}" ]; then
  # JSON сервисного аккаунта не лежит в git и не на Volume.
  # В переменной — обычный base64 одной строкой, без префикса data:.
  php docker/install-fcm-credentials.php
  export FCM_CREDENTIALS=/tmp/fcm-credentials.json
fi

php docker/wait-for-backends.php
