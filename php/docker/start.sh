#!/bin/sh
set -e

# Without an APP_KEY from the environment, generate one once and keep it with the data.
if [ -z "${APP_KEY:-}" ]; then
    if [ ! -f storage/.app-key ]; then
        php artisan key:generate --show | tail -n 1 > storage/.app-key
        chmod 600 storage/.app-key
    fi
    APP_KEY=$(cat storage/.app-key)
    export APP_KEY
fi

touch storage/database.sqlite
php artisan migrate --force
php artisan optimize
exec frankenphp run --config /etc/frankenphp/Caddyfile
