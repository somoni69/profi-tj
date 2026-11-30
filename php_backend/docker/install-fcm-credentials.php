<?php

declare(strict_types=1);

/**
 * Пишет JSON сервисного аккаунта Firebase из FCM_CREDENTIALS_BASE64 в /tmp.
 * Вызывается только когда переменная непустая. В git и на Volume ключ не кладётся.
 */

$encoded = getenv('FCM_CREDENTIALS_BASE64');

if (! is_string($encoded) || trim($encoded) === '') {
    fwrite(STDERR, "FCM_CREDENTIALS_BASE64 is empty\n");
    exit(1);
}

$decoded = base64_decode(preg_replace('/\s+/', '', $encoded) ?? '', true);

if ($decoded === false) {
    fwrite(STDERR, "FCM_CREDENTIALS_BASE64 is not valid base64\n");
    exit(1);
}

$json = json_decode($decoded, true);

if (! is_array($json) || empty($json['client_email']) || empty($json['private_key'])) {
    fwrite(STDERR, "FCM json is missing client_email or private_key\n");
    exit(1);
}

$path = '/tmp/fcm-credentials.json';

if (file_put_contents($path, $decoded) === false) {
    fwrite(STDERR, "cannot write {$path}\n");
    exit(1);
}

chmod($path, 0600);
