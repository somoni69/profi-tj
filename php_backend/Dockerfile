# Profi TJ — Laravel Octane (FrankenPHP) для Railway (ROADMAP §6).
# Локально сервер НЕ поднимается: только код и тесты на SQLite.
FROM dunglas/frankenphp:1-php8.4-alpine

# Установка системных зависимостей и расширений PHP для PostgreSQL, Redis, GD/Intl и Octane
RUN install-php-extensions \
    pdo_pgsql \
    pgsql \
    redis \
    intl \
    gd \
    zip \
    pcntl \
    opcache \
    bcmath

# Установка Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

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
RUN mkdir -p /app/storage/framework/cache/data /app/storage/framework/sessions /app/storage/framework/views /app/storage/logs /app/storage/app/public /app/storage/app/private \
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