# Chirper in Laravel (PHP)

The Laravel 13 version of Chirper, built from Laravel's blank React starter kit, with React + Inertia + TypeScript + Tailwind pages. It's one of three matching apps in this repo; see the [root README](../README.md) for the others and [SPEC.md](../SPEC.md) for how they line up.

## Where things are

```
bootstrap/app.php                   middleware, auth redirects and the Error page
routes/web.php                      web routes
app/Http/Controllers/               chirps, registrations, sessions, welcome
app/Http/Requests/                  form requests for chirps, registration and login
app/Http/Resources/FeedChirp.php    what the feed sends for each chirp
app/Http/Middleware/                shared Inertia props
app/Models/                         User and Chirp
app/Policies/ChirpPolicy.php        who can edit and delete a chirp
database/migrations/                users, sessions, cache, jobs and chirps tables
database/seeders/                   a test user plus four more, two chirps each
resources/js/pages/                 the React pages, shared with rust/ and go/
tests/Feature/                      feature tests
```

## Running it

You need PHP 8.3+ with `pdo_sqlite`, Composer and Node 24. [php.new](https://php.new) installs PHP and Composer.

```bash
cp .env.example .env && composer install && npm install
php artisan key:generate && php artisan migrate --seed
composer run dev       # http://localhost:8001
```

Log in as `test@example.com` / `password`.

## Tests

The page tests read Vite's manifest, so build the frontend first.

```bash
npm run build && php artisan test
```

`composer test` also runs Pint and PHPStan.

## Docker

The `Dockerfile` builds a production image on FrankenPHP that runs migrations on start and keeps its SQLite database and a generated app key in `storage/`.

```bash
docker build -t chirper-php .
docker run -p 8001:8001 -v chirper-php:/app/storage chirper-php
```

Then open http://localhost:8001 and register an account; the image doesn't seed any data.

## License

MIT, like the rest of the repo.
