#!/usr/bin/env bash
# Times cold and incremental builds, binary sizes and each test suite on this machine.
# Works on a clean copy of the branch in a temp folder and never touches your own build caches.
# Usage: benchmarks/scripts/build.sh   (needs cargo, go, php, composer and npm on PATH, as for local development)
set -euo pipefail

REPO=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
OUT="$REPO/benchmarks/results/builds/$(date +%Y-%m-%d-%H%M%S)-builds"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$OUT"

export CARGO_TARGET_DIR="$WORK/cargo-target"
export GOCACHE="$WORK/go-cache"

git -C "$REPO" archive HEAD rust go php | tar -x -C "$WORK"
for app in rust go php; do
    cp "$WORK/$app/.env.example" "$WORK/$app/.env"
done

seconds() {
    local start end
    start=$(date +%s.%N)
    if ! "$@" > /dev/null 2>&1; then
        echo failed
        return
    fi
    end=$(date +%s.%N)
    printf '%.1f' "$(echo "$end - $start" | bc)"
}

# A one-line change to the chirps handler, like a developer editing a file.
touch_rust() { sed -i 's|pub async fn index() -> laravel::Result<Page> {|&\n    let _bench = 1;|' "$WORK/rust/src/http/handlers/chirps.rs"; }
touch_go() { echo "var benchEdit$RANDOM = 1" >> "$WORK/go/handlers/chirps/chirps.go"; }

cd "$WORK/rust"
# Each profile gets its own empty build folder, so neither reuses the other's compiled dependencies.
export CARGO_BUILD_BUILD_DIR="$WORK/cargo-build-release"
rust_release_cold=$(seconds cargo build --release)
touch_rust
rust_release_incr=$(seconds cargo build --release)
export CARGO_BUILD_BUILD_DIR="$WORK/cargo-build-dev"
rust_debug_cold=$(seconds cargo build)
touch_rust
rust_debug_incr=$(seconds cargo build)
rust_size=$(stat -c %s "$CARGO_TARGET_DIR/release/laravel-rust-chirper")
cargo run --quiet -- key:generate > /dev/null 2>&1
cargo test --no-run > /dev/null 2>&1
rust_tests=$(seconds cargo test)

cd "$WORK/go"
go_cold=$(seconds go build -o app .)
touch_go
go_incr=$(seconds go build -o app .)
go_size=$(stat -c %s app)
go run . key:generate > /dev/null 2>&1
go test ./... > /dev/null 2>&1
go_tests=$(seconds go test -count=1 ./...)

cd "$WORK/php"
php_composer=$(seconds composer install --no-interaction --no-progress)
npm ci > /dev/null 2>&1
php_assets=$(seconds npm run build)
php artisan key:generate > /dev/null 2>&1
php_tests=$(seconds php artisan test)

{
    echo "# Builds and tests, $(basename "$OUT")"
    echo
    echo "$(lscpu | awk -F: '/Model name/{gsub(/^ +/,"",$2); print $2}'), $(nproc) threads. $(rustc --version), $(go version | cut -d' ' -f3), PHP $(php -r 'echo PHP_VERSION;'). Dependencies were already downloaded; cold means compiling everything from scratch."
    echo
    echo "| Step | Rust | Go | PHP |"
    echo "|---|---:|---:|---:|"
    echo "| Cold build, dev (s) | $rust_debug_cold | $go_cold | no compile step |"
    echo "| Rebuild after a one-line edit, dev (s) | $rust_debug_incr | $go_incr | none |"
    echo "| Cold build, release (s) | $rust_release_cold | same as dev | composer install: $php_composer |"
    echo "| Rebuild after a one-line edit, release (s) | $rust_release_incr | same as dev | none |"
    echo "| Server binary (MB) | $(echo "scale=1; $rust_size / 1048576" | bc) | $(echo "scale=1; $go_size / 1048576" | bc) | none |"
    echo "| 15 tests, already compiled (s) | $rust_tests | $go_tests | $php_tests |"
    echo
    echo "The frontend is the same in all three apps. Its production build (npm run build) took ${php_assets}s in the PHP app."
    echo
    echo "Docker images: $(docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}' | grep -E '^chirper-.*:bench ' | sort | tr '\n' ',' | sed 's/,$//; s/,/, /g')."
} | tee "$OUT/summary.md"
