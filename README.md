# Chirper, three ways: Laravel PHP, Laravel for Rust and Laravel for Go

The same small Chirper app built three times: once in Laravel (PHP), once in Laravel for Rust and once in Laravel for Go. All three use identical React + Inertia + TypeScript + Tailwind pages and the same routes, validation rules, policy, props and tests, so the only real difference is the backend.

Users register, log in, post chirps of up to 255 characters, and edit or delete their own. Everyone sees one shared feed.

This is the companion repo for the video: VIDEO LINK COMING SOON.

## The email leak

Every framework here hides the password hash when a user is serialized, so it's tempting to pass the chirps and their `user` relation straight to the page. But none of them can know that email addresses are private on this page. Do that and every author's email ends up in the page's JSON, readable by anyone in devtools. So each app maps chirps to a small `FeedChirp` shape that carries only the author's `id` and `name`, and each has a test, `the_feed_shows_authors_without_their_emails`, that fails if an email gets through.

## Layout

```
php/         Laravel 13 (PHP) with Inertia + React
rust/        Laravel for Rust (crate laravel-rust 0.1.3, beta)
go/          Laravel for Go (module go.laravel.com v0.2.0, beta)
SPEC.md      how the three apps line up, piece by piece
benchmarks/  load tests and build timings
```

## Prerequisites

- Node 24 and npm for all three frontends.
- PHP app: PHP 8.3+ with the `pdo_sqlite` extension, and Composer. [php.new](https://php.new) installs both.
- Rust app: Rust stable.
- Go app: Go 1.27+.
- The Laravel CLI for the Rust and Go apps (see the [Laravel for Rust](https://laravel.com/rust/docs/installation) and [Laravel for Go](https://laravel.com/go/docs/installation) installation guides). Without it, `cargo run -- <command>` and `go run . <command>` work in place of `laravel <command>`.

All three use SQLite by default, so there's no database server to set up. Postgres works too; see [Using Postgres](#using-postgres-instead-of-sqlite).

## Running each app

Each app is self-contained. Copy its `.env.example` to `.env`, install dependencies, generate a key, migrate, seed, and start the dev server. The seeded login is `test@example.com` / `password`. The dev ports differ, so all three can run at once.

PHP:

```bash
cd php && cp .env.example .env && composer install && npm install
php artisan key:generate && php artisan migrate --seed
composer run dev       # http://localhost:8001
```

Rust:

```bash
cd rust && cp .env.example .env && npm install
laravel key:generate && laravel migrate && laravel db:seed
laravel dev            # http://localhost:8000
```

Go:

```bash
cd go && cp .env.example .env && npm install
laravel key:generate && laravel migrate && laravel db:seed
laravel dev            # http://localhost:8002
```

## Using Postgres instead of SQLite

Each app also includes the Postgres driver. Create an empty database, point the app at it in `.env`, then migrate and seed as above:

- PHP: `DB_CONNECTION=pgsql`, `DB_HOST=127.0.0.1`, `DB_PORT=5432`, `DB_DATABASE=chirper`, `DB_USERNAME=postgres`, `DB_PASSWORD=`
- Rust: `DB_CONNECTION=postgres` and `DATABASE_URL=postgres://postgres@127.0.0.1/chirper`
- Go: `DATABASE_URL=postgres://postgres@127.0.0.1/chirper` (the driver follows the URL scheme)

PHP needs the `pdo_pgsql` extension. The Docker images in each app folder include it.

## Running the tests

Each app has the same 15 feature tests. Run the setup above first, so each app has a `.env` with a key.

```bash
cd php && npm run build && php artisan test
```

```bash
cd rust && cargo test
```

```bash
cd go && go test ./...
```

The PHP suite needs the frontend built first, because its page tests read Vite's manifest.

## Things to know

- Laravel for Rust and Laravel for Go are in beta, so their APIs may change.
- The Go app's welcome page and `/api/version` report `0.1.0`, not `0.2.0`. That's a bug in `go.laravel.com` v0.2.0, whose version constant was never bumped, not something in this app.
- [SPEC.md](SPEC.md) lists every place the apps differ and why.

## Benchmarks

See [benchmarks/](benchmarks/) for load tests and build timings across all three apps.

## License

[MIT](LICENSE). The `rust/` and `go/` folders also keep the `LICENSE.md` their Laravel starters ship with.
