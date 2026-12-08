#!/usr/bin/env bash
# Load-tests the four servers one at a time in Docker, pinned to the same CPUs and memory.
# Usage: [SESSION_DRIVER=cookie] [DATABASE=postgres] benchmarks/scripts/run.sh [rounds]   (build the images first, see benchmarks/README.md)
set -euo pipefail

ROUNDS=${1:-3}
DURATION=${DURATION:-30s}
CONNECTIONS=${CONNECTIONS:-50}
APP_CPUS=${APP_CPUS:-2,3}
LOAD_CPUS=${LOAD_CPUS:-8-15}
MEMORY=${MEMORY:-512m}
SESSION_DRIVER=${SESSION_DRIVER:-database}
DATABASE=${DATABASE:-sqlite}
DB_CPUS=${DB_CPUS:-4,5}
POSTGRES_IMAGE=postgres:18
HOST_PORT=18100
NETWORK=bench-net

APPS=(
    "rust chirper-rust:bench 8000"
    "go chirper-go:bench 8002"
    "php chirper-php:bench 8001"
    "php-octane chirper-php-octane:bench 8001"
)

MESSAGES=(
    "Just shipped my first Laravel app. Feels good."
    "Coffee first, then migrations."
    "Hot take: SQLite is all you need for most side projects."
    "Refactored a 400 line controller into three small ones today."
    "Does anyone else name every test like a full sentence?"
    "Tailwind classes are long but I stopped caring."
    "Writing the tests first actually saved me an hour today."
    "Deploy Friday? Absolutely not."
    "Inertia makes the frontend feel like part of the backend again."
    "Today I learned what a race condition looks like in production. Fun."
)
NAMES=("Ada Lovelace" "Grace Hopper" "Alan Turing" "Linus Torvalds" "Margaret Hamilton")

OUT="$(dirname "$0")/../results/$DATABASE/$(date +%Y-%m-%d-%H%M%S)-$DATABASE-$SESSION_DRIVER-sessions"
mkdir -p "$OUT"
BASE="http://localhost:$HOST_PORT"
JAR="$OUT/cookies.txt"

load() { taskset -c "$LOAD_CPUS" oha --no-tui --wait-ongoing-requests-after-deadline --output-format json "$@"; }

now_ms() { date +%s%3N; }

xsrf() { awk '$6=="XSRF-TOKEN"{print $7}' "$JAR" | python3 -c 'import sys,urllib.parse;print(urllib.parse.unquote(sys.stdin.read().strip()))'; }

post_json() {
    curl -sf --max-time 10 -o /dev/null -c "$JAR" -b "$JAR" -X POST "$BASE$1" \
        -H 'Content-Type: application/json' -H 'Accept: text/html' \
        -H "X-XSRF-TOKEN: $(xsrf)" -H "Origin: $BASE" -H 'Sec-Fetch-Site: same-origin' \
        --data "$2"
}

# Five users register and post ten chirps each through the app itself, so every server holds the same rows.
seed() {
    local i j
    for i in "${!NAMES[@]}"; do
        rm -f "$JAR"
        curl -sf --max-time 10 -o /dev/null -c "$JAR" -b "$JAR" "$BASE/register"
        post_json /register "{\"name\":\"${NAMES[$i]}\",\"email\":\"user$i@example.com\",\"password\":\"password123\",\"password_confirmation\":\"password123\"}"
        for j in 0 1; do
            post_json /chirps "{\"message\":\"${MESSAGES[$(((i * 2 + j) % 10))]}\"}"
        done
    done
    # Bring the feed to 50 chirps, all posted by the last user.
    for j in $(seq 1 40); do
        post_json /chirps "{\"message\":\"${MESSAGES[$((j % 10))]}\"}"
    done
}

cookie_header() { sed 's/^#HttpOnly_//' "$JAR" | awk 'NF>=7 && $1 !~ /^#/ {printf "%s%s=%s", sep, $6, $7; sep="; "}'; }

# Samples the container's CPU and memory once a second until stopped.
sample_stats() {
    while true; do
        docker stats --no-stream --format '{{.CPUPerc}} {{.MemUsage}}' "$1" 2>/dev/null || true
        sleep 1
    done
}

# A fresh Postgres for each server, on its own CPUs, so every app starts from the same empty database.
start_postgres() {
    docker rm -f bench-pg >/dev/null 2>&1 || true
    docker run -d --name bench-pg --network "$NETWORK" --cpuset-cpus="$DB_CPUS" --memory=1g \
        -e POSTGRES_PASSWORD=bench -e POSTGRES_DB=chirper "$POSTGRES_IMAGE" >/dev/null
    until docker exec bench-pg pg_isready -U postgres -d chirper -h 127.0.0.1 >/dev/null 2>&1; do sleep 0.2; done
}

database_env() {
    if [ "$DATABASE" != postgres ]; then
        return
    fi
    case $1 in
        rust) echo "-e DB_CONNECTION=postgres -e DATABASE_URL=postgres://postgres:bench@bench-pg/chirper" ;;
        go) echo "-e DATABASE_URL=postgres://postgres:bench@bench-pg/chirper" ;;
        *) echo "-e DB_CONNECTION=pgsql -e DB_HOST=bench-pg -e DB_PORT=5432 -e DB_DATABASE=chirper -e DB_USERNAME=postgres -e DB_PASSWORD=bench" ;;
    esac
}

run_app() {
    local name=$1 image=$2 port=$3 round=$4 dir="$OUT/$1/round-$4"
    mkdir -p "$dir"
    docker rm -f "bench-$name" >/dev/null 2>&1 || true
    docker volume rm "bench-$name-data" >/dev/null 2>&1 || true

    local key
    key=$(docker run --rm "$image" sh -c 'if [ -x ./chirper ]; then ./chirper key:generate --show; else php artisan key:generate --show; fi' 2>/dev/null | tail -1)

    [ "$DATABASE" = postgres ] && start_postgres

    local started
    started=$(now_ms)
    # shellcheck disable=SC2046
    docker run -d --name "bench-$name" --network "$NETWORK" --cpuset-cpus="$APP_CPUS" --memory="$MEMORY" \
        -e APP_KEY="$key" -e APP_URL="$BASE" -e SESSION_DRIVER="$SESSION_DRIVER" $(database_env "${name%%-*}") \
        -v "bench-$name-data:/app/storage" -p "127.0.0.1:$HOST_PORT:$port" "$image" >/dev/null
    until curl -sf --max-time 0.5 -o /dev/null "$BASE/up"; do sleep 0.02; done
    echo "$(($(now_ms) - started))" > "$dir/cold-start-ms.txt"

    sleep 5
    docker stats --no-stream --format '{{.MemUsage}}' "bench-$name" > "$dir/idle-memory.txt"

    seed
    local cookie
    cookie=$(cookie_header)
    local auth=(-H "Cookie: $cookie" -H 'Accept: text/html')

    load -z 10s -c "$CONNECTIONS" "${auth[@]}" "$BASE/chirps" > /dev/null

    load -z "$DURATION" -c "$CONNECTIONS" "$BASE/api/version" > "$dir/api-version.json"

    sample_stats "bench-$name" > "$dir/feed-stats.txt" &
    local sampler=$!
    local db_sampler=""
    if [ "$DATABASE" = postgres ]; then
        sample_stats bench-pg > "$dir/feed-db-stats.txt" &
        db_sampler=$!
    fi
    load -z "$DURATION" -c "$CONNECTIONS" "${auth[@]}" "$BASE/chirps" > "$dir/feed.json"
    kill "$sampler" $db_sampler

    sample_stats "bench-$name" > "$dir/steady-stats.txt" &
    sampler=$!
    load -z "$DURATION" -q 50 -c 10 "${auth[@]}" "$BASE/chirps" > "$dir/steady.json"
    kill "$sampler"

    load -z "$DURATION" -c "$CONNECTIONS" -m POST -r 0 "${auth[@]}" \
        -H 'Content-Type: application/json' -H "X-XSRF-TOKEN: $(xsrf)" -H "Origin: $BASE" -H 'Sec-Fetch-Site: same-origin' \
        -d '{"message":"Benchmarking the write path."}' "$BASE/chirps" > "$dir/post.json"

    docker rm -f "bench-$name" >/dev/null
    docker volume rm "bench-$name-data" >/dev/null
    docker rm -f bench-pg >/dev/null 2>&1 || true
}

{
    echo "date: $(date -Iseconds)"
    echo "host: $(lscpu | awk -F: '/Model name/{gsub(/^ +/,"",$2); print $2}'), $(nproc) threads"
    echo "app cpus: $APP_CPUS, memory: $MEMORY, load cpus: $LOAD_CPUS"
    echo "duration: $DURATION, connections: $CONNECTIONS, rounds: $ROUNDS, session driver: $SESSION_DRIVER"
    echo "database: $DATABASE$([ "$DATABASE" = postgres ] && echo ", $POSTGRES_IMAGE on cpus $DB_CPUS with 1 GB, default settings")"
    for app in "${APPS[@]}"; do
        read -r name image _ <<< "$app"
        echo "$name: $image $(docker image inspect "$image" --format '{{.Id}}')"
    done
} > "$OUT/setup.txt"

docker network inspect "$NETWORK" >/dev/null 2>&1 || docker network create "$NETWORK" >/dev/null

for round in $(seq 1 "$ROUNDS"); do
    for app in "${APPS[@]}"; do
        read -r name image port <<< "$app"
        echo "round $round: $name"
        run_app "$name" "$image" "$port" "$round"
    done
done

rm -f "$JAR"
python3 "$(dirname "$0")/summarize.py" "$OUT" | tee "$OUT/summary.md"
