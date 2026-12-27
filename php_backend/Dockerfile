# Profi TJ — Laravel Octane (FrankenPHP) для Railway (ROADMAP §6).
# Локально сервер НЕ поднимается: только код и тесты на SQLite.
#
# Базовые образы зафиксированы по digest: мутабельный тег тянул бы в релиз
# новый frankenphp/composer без правок в репозитории (и ломал воспроизводимость
# сборки). Указан digest мультиплатформенного OCI-индекса — amd64/arm64
# выбираются как раньше. Требуется BuildKit (Railway собирает им).
# Обновить пин:
#   docker buildx imagetools inspect dunglas/frankenphp:1-php8.4-alpine
#   docker buildx imagetools inspect composer:2
FROM dunglas/frankenphp:1-php8.4-alpine@sha256:ea2f9583764127c80e7d1889cacc8ac88a7b112fd237d71cb1270ede51b285c4

# Установка системных зависимостей и расширений PHP для PostgreSQL, Redis, GD/Intl и Octane.
# Версия redis закреплена: без неё PECL иногда отдавал ветку 6.4, и сборка
# падала на «Cannot find php_phpser_api.h».
RUN install-php-extensions \
    pdo_pgsql \
    pgsql \
    redis-6.3.0 \
    intl \
    gd \
    zip \
    pcntl \
    opcache \
    bcmath

# Установка Composer (digest зафиксирован — см. FROM выше)
COPY --from=composer:2@sha256:5b2137f112f939a92788ceb5e55f54859d9dbf467a44037cf7760bdda949f365 /usr/bin/composer /usr/bin/composer

WORKDIR /app

# Кэширование слоев зависимостей
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-scripts --no-autoloader --prefer-dist

# Копирование исходного кода проекта
COPY . .
RUN composer dump-autoload --optimize --no-dev

# Статика Filament. Свой Caddyfile не копируем: его нет в репозитории,
# а octane:frankenphp пишет конфиг сам. /data и /config — каталоги Caddy;
# без chown процесс www-data падает на permission denied.
# Каталоги storage создаём явно: .dockerignore исключает storage/** (логи,
# кэш, сессии, скомпилированные views не должны попадать в образ), поэтому
# в контексте сборки каталога может не быть — chown на отсутствующий путь
# роняет сборку.
# Воркер FrankenPHP кладём при сборке: иначе octane:frankenphp копирует его
# на старте в /app/public, куда www-data писать не может.
RUN mkdir -p /app/storage/framework/cache/data /app/storage/framework/sessions /app/storage/framework/views /app/storage/logs /app/storage/app/public /app/storage/app/private \
    && cp vendor/laravel/octane/src/Commands/stubs/frankenphp-worker.php public/frankenphp-worker.php \
    && cp docker/php.ini /usr/local/etc/php/conf.d/zz-profi.ini \
    && php artisan filament:assets \
    && mkdir -p /data/caddy /config/caddy \
    && chown -R www-data:www-data /app/storage /app/bootstrap/cache /data /config

ENV OCTANE_SERVER=frankenphp
EXPOSE 8000

# Не root (аудит M19). start-period длинный: первый migrate идёт до listen.
USER www-data
HEALTHCHECK --interval=30s --timeout=5s --start-period=120s --retries=3 \
    CMD curl -fsS "http://127.0.0.1:${PORT:-8000}/up" || exit 1

# Один образ — три Railway-сервиса (ROADMAP §2: api-core, queue-worker + scheduler):
#   api-core:    CMD ниже (sh docker/start-api.sh)
#   queue-worker: Start Command = sh docker/start-worker.sh
#   scheduler:    Start Command = sh docker/start-scheduler.sh
CMD ["sh", "docker/start-api.sh"]