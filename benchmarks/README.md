# Benchmarks

Load tests and build timings for the three Chirper apps, run on one machine in Docker so each server gets the same CPUs, memory and database.

## Method

`scripts/run.sh` starts one server at a time in its production image (the `Dockerfile` in each app folder), pinned to two CPUs with 512 MB of memory and a fresh database: SQLite by default, or with `DATABASE=postgres` a new Postgres 18 container on two CPUs of its own (default settings, 1 GB). The load generator, [oha](https://github.com/hatoo/oha), runs on separate CPUs, or with `LOAD_HOST` on another machine over the LAN. For each server it:

1. Times a cold start: `docker run` until `/up` answers, including the migrations on an empty database.
2. Reads idle memory.
3. Registers five users and posts 50 chirps through the app's own routes, so every server holds the same rows.
4. Runs `GET /api/version` (JSON, no session), `GET /chirps` (logged in, the full HTML feed of 50 chirps) and `POST /chirps` (logged in, insert and redirect) for 20 seconds each at 50 connections, and samples peak memory during the feed test.
5. Holds the feed at a steady 50 requests per second and averages the CPU it uses.

Each run has three rounds and the tables report medians. Every run is repeated with `SESSION_DRIVER=database` (how the apps ship, so each logged-in request also writes its session) and `SESSION_DRIVER=cookie` (the session lives in an encrypted cookie, so a page view only reads).

By default every connection shares one logged-in user. With database sessions that makes all 50 connections rewrite the same session row, so they queue behind each other in a way real traffic from many users wouldn't. `SEPARATE_LOGINS=1` registers one user per connection and runs one single-connection oha per user (`scripts/load-many.sh`), merging their results with `scripts/merge_oha.py`; those p50 and p99 figures are request-weighted averages of the per-connection percentiles. The Postgres database-sessions run uses separate logins with the load generated from a second machine. The other runs use one shared login, with oha on CPUs 8 to 15, which include the hyperthread siblings of the app's CPUs 2 and 3.

PHP runs twice: on FrankenPHP as a normal PHP server, and on FrankenPHP with Laravel Octane, which keeps the app booted between requests. Octane is added only in `scripts/php-octane.Dockerfile`; the PHP app itself doesn't depend on it.

`scripts/build.sh` times cold and incremental builds, binary sizes and each test suite on a clean copy of the branch, without touching your own build caches.

## Hardware and versions

One desktop: AMD Ryzen 9 9900X, 12 cores and 24 threads, Docker 29. Rust 1.100.1 with `laravel-rust` 0.1.3, Go 1.27.4 with `go.laravel.com` v0.2.0, PHP 8.5 with Laravel 13 on FrankenPHP 1.12. Runs from 2026-12-08.

## Results

Requests per second, medians of three rounds.

### Logged-in feed, `GET /chirps`

| Database and sessions | Rust | Go | PHP | PHP + Octane |
|---|---:|---:|---:|---:|
| Postgres, cookie sessions | 6,734 | 5,310 | 262 | 542 |
| SQLite, cookie sessions | 5,868 | 4,475 | 371 | 524 |
| Postgres, database sessions | 3,080 | 2,968 | 232 | 464 |
| SQLite, database sessions | 57 | 109 | 78 | 85 |

### Posting a chirp, `POST /chirps`

| Database and sessions | Rust | Go | PHP | PHP + Octane |
|---|---:|---:|---:|---:|
| Postgres, cookie sessions | 3,332 | 3,286 | 354 | 953 |
| Postgres, database sessions | 1,790 | 1,684 | 288 | 575 |
| SQLite, cookie sessions | 61 | 176 | 83 | 98 |
| SQLite, database sessions | 30 | 86 | 44 | 52 |

On SQLite, Rust answered 1 to 4% of posts with a 500. Its log shows `database is locked` after SQLite's 5 second busy timeout. Laravel for Go turns on SQLite's WAL mode and immediate write transactions by default, and Laravel for Rust 0.1.3 leaves SQLite's rollback journal on, which explains both the errors and Go's faster SQLite writes. On Postgres, no app returned an error.

### Resources (Postgres, cookie sessions)

| | Rust | Go | PHP | PHP + Octane |
|---|---:|---:|---:|---:|
| Idle memory | 16.7 MB | 4.7 MB | 41 MB | 92 MB |
| Peak memory under feed load | 39 MB | 24 MB | 82 MB | 122 MB |
| CPU at a steady 50 req/s on the feed | 3.6% | 4.0% | 38% | 21% |
| Cold start, including migrations | 232 ms | 226 ms | 521 ms | 626 ms |

CPU is Docker's figure, where 100% is one full core. The other runs' resource numbers are in each run's `summary.md` and are close to these.

### Builds and tests

| Step | Rust | Go | PHP |
|---|---:|---:|---:|
| Cold build, dev | 18.8 s | 10.0 s | no compile step |
| Rebuild after a one-line edit, dev | 1.0 s | 1.4 s | none |
| Cold build, release | 51.6 s | same as dev | `composer install` 2.1 s |
| Rebuild after a one-line edit, release | 3.6 s | same as dev | none |
| Server binary | 48 MB | 51 MB | none |
| 15 tests, already compiled | 0.9 s | 0.7 s | 0.5 s |
| Docker image | 239 MB | 243 MB | 946 MB (968 MB with Octane) |

Dependencies were already downloaded, so cold means compiling everything from scratch. The shared frontend builds in about half a second in every app.

## Reading the results

- With database sessions on Postgres, every logged-in request also waits on its session write. Rust and Go drop to about half their cookie-session throughput with CPU to spare, and PHP barely changes, so Rust and Go still serve about 6 to 7 times as many requests as PHP with Octane. On SQLite, which takes one write at a time, every app stays under 110 req/s.
- The cookie-session runs show what each framework does with the same query and page. There, Rust and Go serve roughly 10 to 25 times as many requests as PHP, and Octane gives PHP up to about twice its normal throughput.
- `GET /api/version` returns a few bytes of JSON with no session or database, so it measures little more than the HTTP server. Its numbers are in the raw results, but don't quote them as app performance.
- This is one machine and a small app. Treat the numbers as a comparison of these three apps, not as a general ranking of the languages.

## Running it yourself

```bash
(cd rust && docker build -t chirper-rust:bench .)
(cd go && docker build -t chirper-go:bench .)
(cd php && docker build -t chirper-php:bench .)
(cd php && docker build -t chirper-php-octane:bench -f ../benchmarks/scripts/php-octane.Dockerfile .)
benchmarks/scripts/run.sh 3
SESSION_DRIVER=cookie benchmarks/scripts/run.sh 3
SEPARATE_LOGINS=1 LOAD_HOST=<ssh host> TARGET_HOST=<this machine's LAN IP> DATABASE=postgres benchmarks/scripts/run.sh 3
DATABASE=postgres SESSION_DRIVER=cookie benchmarks/scripts/run.sh 3
benchmarks/scripts/build.sh
```

`run.sh` needs `oha` (`cargo install oha`) and runs about 20 minutes per command. `DURATION`, `CONNECTIONS`, `APP_CPUS`, `LOAD_CPUS`, `DB_CPUS` and `MEMORY` override the defaults. Each run writes a `summary.md`, its setup and the raw oha JSON to `results/<database>/<date>-<run>/`, and `build.sh` writes to `results/builds/`.
