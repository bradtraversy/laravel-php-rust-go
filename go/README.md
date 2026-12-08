# Chirper in Laravel for Go

The Laravel for Go version of Chirper (module `go.laravel.com` v0.2.0, beta), with React + Inertia + TypeScript + Tailwind pages. It's one of three matching apps in this repo; see the [root README](../README.md) for the others and [SPEC.md](../SPEC.md) for how they line up.

## Where things are

```
bootstrap/app.go                    app options, middleware, drivers and shared Inertia props
routes/web.go                       web routes
handlers/                           chirps, registrations, sessions, welcome
models/                             User and Chirp, with the chirp abilities
database/migrations/                users, sessions, cache, jobs and chirps tables
database/factories/                 user and chirp factories
database/seeders/                   a test user plus four more, two chirps each
resources/js/pages/                 the React pages, shared with php/ and rust/
tests/feature/                      feature tests
```

## Running it

You need Go 1.27+, Node 24 and the Laravel CLI (see the [installation guide](https://laravel.com/go/docs/installation)). Without the CLI, `go run . <command>` works in place of `laravel <command>`.

```bash
cp .env.example .env && npm install
laravel key:generate && laravel migrate && laravel db:seed
laravel dev            # http://localhost:8002
```

Log in as `test@example.com` / `password`.

The welcome page and `/api/version` say `0.1.0`. That's a bug in `go.laravel.com` v0.2.0, whose version constant was never bumped.

## Tests

The tests read `APP_KEY` from `.env`, so run the setup above first.

```bash
go test ./...
```

## Docker

The `Dockerfile` builds a production image that runs migrations on start and keeps its SQLite database and a generated app key in `storage/`.

```bash
docker build -t chirper-go .
docker run -p 8002:8002 -v chirper-go:/app/storage chirper-go
```

Then open http://localhost:8002 and register an account; the image doesn't seed any data.

## License

The app code is MIT, like the rest of the repo. [LICENSE.md](LICENSE.md) is the license the Laravel for Go starter ships with.
