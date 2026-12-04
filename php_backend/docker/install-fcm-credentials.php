<?php

declare(strict_types=1);

/**
 * Пишет JSON сервисного аккаунта Firebase из FCM_CREDENTIALS_BASE64 в /tmp.
 * Вызывается только когда переменная непустая. В git и на Volume ключ не кладётся.
 *
 * Ключ приватный: файл создаётся с правами 0600 ДО записи содержимого.
 * file_put_contents с последующим chmod оставлял окно, в котором ключ был
 * читаем всеми (umask 022 → 0644).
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

// Пишем во временный файл и переносим на место: финальный путь появляется
// уже с правами 0600, без промежуточного состояния «файл есть, а ключ читаем».
$tmp = $path . '.tmp';

if (file_exists($tmp) && ! unlink($tmp)) {
    fwrite(STDERR, "cannot remove stale {$tmp}\n");
    exit(1);
}

$handle = @fopen($tmp, 'xb');

if ($handle === false) {
    fwrite(STDERR, "cannot create {$tmp}\n");
    exit(1);
}

// chmod до записи содержимого: ключ не должен ни секунды лежать читаемым.
if (! chmod($tmp, 0600)) {
    fclose($handle);
    @unlink($tmp);
    fwrite(STDERR, "cannot chmod 0600 {$tmp}\n");
    exit(1);
}

// Пишем все байты (fwrite может записать часть при короткой записи).
$length = strlen($decoded);
$written = 0;

while ($written < $length) {
    $chunk = fwrite($handle, substr($decoded, $written));

    if ($chunk === false || $chunk === 0) {
        fclose($handle);
        @unlink($tmp);
        fwrite(STDERR, "cannot write {$tmp}\n");
        exit(1);
    }

    $written += $chunk;
}

fflush($handle);
fclose($handle);

// rename сохраняет права файла (0600) — перенос атомарный.
if (! rename($tmp, $path)) {
    @unlink($tmp);
    fwrite(STDERR, "cannot move credentials to {$path}\n");
    exit(1);
}

// Контрольная проверка: после переноса права должны быть ровно 0600.
// Не сошлись — ключ убираем и роняем старт: читаемый ключ хуже, чем
// контейнер, который не поднялся.
$mode = fileperms($path);

if ($mode === false || ($mode & 0o777) !== 0o600) {
    @chmod($path, 0600);
    $mode = fileperms($path);

    if ($mode === false || ($mode & 0o777) !== 0o600) {
        @unlink($path);
        fwrite(STDERR, "cannot set 0600 on {$path}\n");
        exit(1);
    }
}
