# syntax=docker/dockerfile:1

# The PHP image plus Laravel Octane, so PHP can also be measured in worker mode.
# Build it from php/ after building chirper-php:bench there:
# docker build -t chirper-php-octane:bench -f ../benchmarks/scripts/php-octane.Dockerfile .
FROM chirper-php:bench
USER root
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
RUN install-php-extensions pcntl \
    && apt-get update \
    && apt-get install -y --no-install-recommends unzip \
    && rm -rf /var/lib/apt/lists/* \
    && composer require laravel/octane --update-no-dev --optimize-autoloader --no-interaction --no-progress \
    && chown -R app:app bootstrap/cache public
COPY --chmod=755 <<'SH' /app/start.sh
#!/bin/sh
set -e

touch storage/database.sqlite
php artisan migrate --force
php artisan optimize
exec php artisan octane:frankenphp --host=0.0.0.0 --port=8001
SH
ENV OCTANE_SERVER=frankenphp
USER app
