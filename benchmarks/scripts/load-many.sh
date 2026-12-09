#!/usr/bin/env bash
# Runs one single-connection oha per logged-in user, so every connection sends its own session.
# Usage: load-many.sh <users file> <out dir> <oha args...>
# Each users line is "<cookie header><TAB><xsrf token>". An argument containing @XSRF@ gets that user's token.
set -euo pipefail

users=$1 out=$2
shift 2
mkdir -p "$out"

i=0
while IFS=$'\t' read -r cookie token; do
    args=("${@//@XSRF@/$token}")
    "${OHA:-oha}" --no-tui --wait-ongoing-requests-after-deadline --output-format json -c 1 \
        -H "Cookie: $cookie" "${args[@]}" > "$out/$i.json" &
    i=$((i + 1))
done < "$users"
wait
