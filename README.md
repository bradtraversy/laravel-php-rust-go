# Chirper, three ways: Laravel PHP, Laravel for Rust, Laravel for Go

The same small Chirper app built three times: once in Laravel (PHP), once in Laravel for Rust and once in Laravel for Go. Each app has the same routes, validation rules, policy, Inertia props, tests and React + TypeScript + Tailwind pages, so the only real difference is the backend.

Users register, log in, post chirps of up to 255 characters, and edit or delete their own. The feed shows each chirp's author by name only, never their email.

## Layout

```
php/    Laravel 13 (PHP) with Inertia + React
rust/   Laravel for Rust (crate laravel-rust 0.1.3)
go/     Laravel for Go (module go.laravel.com v0.2.0)
SPEC.md the shared spec every app follows
```

## Running each app

Each app is self-contained. Copy its `.env.example` to `.env`, generate a key, migrate, seed, and start the dev server. The seeded login is `test@example.com` / `password`.

Rust (Rust stable, Node 24, the Laravel CLI):

```bash
cd rust && cp .env.example .env && npm install
laravel key:generate && laravel migrate && laravel db:seed
laravel dev            # http://localhost:8000
cargo test
```

PHP (PHP 8.3+, Composer, Node 24):

```bash
cd php && cp .env.example .env && composer install && npm install
php artisan key:generate && php artisan migrate --seed
composer run dev       # http://localhost:8001
php artisan test
```

Go (Go 1.27+, Node 24, the Laravel CLI):

```bash
cd go && cp .env.example .env && npm install
laravel key:generate && laravel migrate && laravel db:seed
laravel dev            # http://localhost:8002
go test ./...
```

The PHP and Go commands are filled in by their build PRs; check each app's own README if they differ.

### Using Postgres instead of SQLite

All three apps default to SQLite and also include the Postgres driver. Create an empty database, point the app at it in `.env`, then migrate and seed as above:

- Rust: `DB_CONNECTION=postgres` and `DATABASE_URL=postgres://postgres@127.0.0.1/chirper`
- PHP: `DB_CONNECTION=pgsql`, `DB_HOST=127.0.0.1`, `DB_PORT=5432`, `DB_DATABASE=chirper`, `DB_USERNAME=postgres`, `DB_PASSWORD=`
- Go: `DATABASE_URL=postgres://postgres@127.0.0.1/chirper` (the driver follows the URL scheme)

PHP needs the `pdo_pgsql` extension. The Docker images in each app folder include it.

## The spec

[SPEC.md](SPEC.md) is the contract: routes, models, migrations, validation messages, the safe feed shape, shared props, the test list, seed data, the frontend files every app shares, and what each piece is called in each framework.
