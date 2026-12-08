#!/bin/sh
set -e

touch storage/database.sqlite
php artisan migrate --force
php artisan optimize
exec frankenphp run --config /etc/frankenphp/Caddyfile
