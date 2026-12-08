# Chirper in Laravel for Rust

The Laravel for Rust version of Chirper (crate `laravel-rust` 0.1.3, beta), with React + Inertia + TypeScript + Tailwind pages. It's one of three matching apps in this repo; see the [root README](../README.md) for the others and [SPEC.md](../SPEC.md) for how they line up.

## Where things are

```
src/app.rs                          app configuration, middleware and auth
src/routes/web.rs                   web routes
src/http/handlers/                  chirps, registrations, sessions, welcome
src/http/middleware/                shared Inertia props
src/models/                         User and Chirp, with their factories and ChirpPolicy
database/migrations/                users, sessions, cache, jobs and chirps tables
database/seeders/                   a test user plus four more, two chirps each
resources/js/pages/                 the React pages, shared with php/ and go/
tests/                              feature tests
```

## Running it

You need Rust stable, Node 24 and the Laravel CLI (see the [installation guide](https://laravel.com/rust/docs/installation)). Without the CLI, `cargo run -- <command>` works in place of `laravel <command>`.

```bash
cp .env.example .env && npm install
laravel key:generate && laravel migrate && laravel db:seed
laravel dev            # http://localhost:8000
```

Log in as `test@example.com` / `password`.

## Tests

```bash
cargo test
```

## Docker

The `Dockerfile` builds a production image that runs migrations on start and keeps its SQLite database and a generated app key in `storage/`.

```bash
docker build -t chirper-rust .
docker run -p 8000:8000 -v chirper-rust:/app/storage chirper-rust
```

Then open http://localhost:8000 and register an account; the image doesn't seed any data.

## License

The app code is MIT, like the rest of the repo. [LICENSE.md](LICENSE.md) is the license the Laravel for Rust starter ships with.
