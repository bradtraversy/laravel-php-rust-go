#!/bin/sh
set -e

# Without an APP_KEY from the environment, generate one once and keep it with the data.
if [ -z "${APP_KEY:-}" ]; then
    if [ ! -f storage/.app-key ]; then
        ./chirper key:generate --show | tail -n 1 > storage/.app-key
        chmod 600 storage/.app-key
    fi
    APP_KEY=$(cat storage/.app-key)
    export APP_KEY
fi

./chirper migrate --force
exec ./chirper
