<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Default Filesystem Disk
    |--------------------------------------------------------------------------
    |
    | Here you may specify the default filesystem disk that should be used
    | by the framework. The "local" disk, as well as a variety of cloud
    | based disks are available to your application for file storage.
    |
    */

    'default' => env('FILESYSTEM_DISK', 'local'),

    /*
    |--------------------------------------------------------------------------
    | Filesystem Disks
    |--------------------------------------------------------------------------
    |
    | Below you may configure as many filesystem disks as necessary, and you
    | may even configure multiple disks for the same driver. Examples for
    | most supported storage drivers are configured here for reference.
    |
    | Supported drivers: "local", "ftp", "sftp", "s3"
    |
    */

    'disks' => [

        'local' => [
            'driver' => 'local',
            'root' => storage_path('app/private'),
            'serve' => true,
            'throw' => false,
            'report' => false,
        ],

        'public' => [
            'driver' => 'local',
            'root' => storage_path('app/public'),
            'url' => rtrim(env('APP_URL', 'http://localhost'), '/').'/storage',
            'visibility' => 'public',
            'throw' => false,
            'report' => false,
        ],

        's3' => [
            'driver' => 's3',
            'key' => env('AWS_ACCESS_KEY_ID'),
            'secret' => env('AWS_SECRET_ACCESS_KEY'),
            'region' => env('AWS_DEFAULT_REGION'),
            'bucket' => env('AWS_BUCKET'),
            'url' => env('AWS_URL'),
            'endpoint' => env('AWS_ENDPOINT'),
            'use_path_style_endpoint' => env('AWS_USE_PATH_STYLE_ENDPOINT', false),
            'throw' => false,
            'report' => false,
        ],

        // У обоих бакетов ниже заданы таймауты: без них зависшее хранилище держит
        // воркер Octane бессрочно. 20 секунд хватает на файл 5 МБ даже при 2 Мбит/с,
        // retries — одна повторная попытка вместо трёх по умолчанию в SDK.
        //
        // Фото заказов, портфолио и чата (Railway Bucket). Бакет закрытый,
        // поэтому ссылка ведёт на GET /media/{ключ} (MediaController), а он
        // перенаправляет на временную подписанную ссылку.
        'public_media' => [
            'driver' => 's3',
            'key' => env('MEDIA_ACCESS_KEY_ID'),
            'secret' => env('MEDIA_SECRET_ACCESS_KEY'),
            'region' => env('STORAGE_REGION', 'auto'),
            'bucket' => env('MEDIA_BUCKET', ''),
            'url' => rtrim(env('APP_URL', 'http://localhost'), '/').'/media',
            'endpoint' => env('STORAGE_ENDPOINT'),
            'use_path_style_endpoint' => env('STORAGE_PATH_STYLE', false),
            'visibility' => 'private',
            'http' => ['connect_timeout' => 3, 'timeout' => 20],
            'retries' => 1,
            'throw' => false,
            'report' => false,
        ],

        // KYC: паспорта и селфи. Приватный бакет, доступ только через
        // temporaryUrl($path, now()->addMinutes(5)) из админки.
        'private_kyc' => [
            'driver' => 's3',
            'key' => env('KYC_ACCESS_KEY_ID'),
            'secret' => env('KYC_SECRET_ACCESS_KEY'),
            'region' => env('STORAGE_REGION', 'auto'),
            'bucket' => env('KYC_BUCKET', ''),
            'endpoint' => env('STORAGE_ENDPOINT'),
            'use_path_style_endpoint' => env('STORAGE_PATH_STYLE', false),
            'visibility' => 'private',
            'http' => ['connect_timeout' => 3, 'timeout' => 20],
            'retries' => 1,
            'throw' => false,
            'report' => false,
        ],

    ],

    /*
    |--------------------------------------------------------------------------
    | Symbolic Links
    |--------------------------------------------------------------------------
    |
    | Here you may configure the symbolic links that will be created when the
    | `storage:link` Artisan command is executed. The array keys should be
    | the locations of the links and the values should be their targets.
    |
    */

    'links' => [
        public_path('storage') => storage_path('app/public'),
    ],

];
