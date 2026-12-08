# How the three Chirper apps line up

This repo holds the same Chirper app three times: `php/` (Laravel 13), `rust/` (Laravel for Rust, crate `laravel-rust` 0.1.3) and `go/` (Laravel for Go, module `go.laravel.com` v0.2.0). The Rust app was built first, and the PHP and Go apps were built to match it: the same React pages, routes, rules, messages, props and test names, so a side-by-side diff shows only the backend.

This file is the shared contract all three follow, plus a table of what each piece is called in each framework. Where a framework couldn't match exactly, the closest natural version is listed under "Known differences" at the end.

## Behavior in one paragraph

Guests see a welcome page and can register or log in. Logged-in users see one shared feed of every chirp, newest first, can post a chirp of at most 255 characters, and can edit or delete only their own chirps. The feed never sends another user's email address to the browser: each chirp carries only its author's `id` and `name`.

## Routes

From `rust/src/routes/web.rs` and `rust/src/routes/api.rs`. Handler names are the resource-style names used in Rust.

| Method | Path | Middleware | Handler | Inertia page / response |
| --- | --- | --- | --- | --- |
| GET | `/` | web | `welcome::show` | `Welcome` with `laravelVersion` |
| GET | `/register` | web, guest | `registrations::create` | `Auth/Register` |
| POST | `/register` | web, guest | `registrations::store` | redirect `/chirps`, logged in |
| GET | `/login` | web, guest | `sessions::create` | `Auth/Login` |
| POST | `/login` | web, guest | `sessions::store` | redirect to intended URL, default `/chirps` |
| POST | `/logout` | web, auth | `sessions::destroy` | redirect `/`, Inertia history cleared |
| GET | `/chirps` | web, auth | `chirps::index` | `Chirps/Index` with `chirps` |
| POST | `/chirps` | web, auth | `chirps::store` | redirect `/chirps` |
| PUT | `/chirps/{chirp}` | web, auth | `chirps::update` | redirect `/chirps` |
| DELETE | `/chirps/{chirp}` | web, auth | `chirps::destroy` | redirect `/chirps` |
| GET | `/api/version` | api | inline closure | JSON `{ "laravel": "<framework version>" }` |
| GET | `/up` | none | framework health check | 200 |
| any | fallback | web | inline closure | 404 rendered with the `Error` page |

Details that matter:

- `guest` is Rust's `RedirectIfAuthenticated`: a logged-in user hitting `/login` or `/register` goes to the home page, `/chirps`.
- `auth` is Rust's `Authenticate`: a guest hitting an auth route is redirected to `/login`, and after logging in is sent back to the page they wanted (`Redirect::intended`).
- `{chirp}` is route model binding by `id`. A missing chirp is a 404.
- Rust marks `/chirps` as the auth "home" page and `/login` as the auth "login" page with `#[laravel::auth::page(home)]` and `#[laravel::auth::page(login)]`. PHP uses `redirectGuestsTo('/login')` and `redirectUsersTo('/chirps')` in `bootstrap/app.php`, and Go names those two routes `home` and `login`.
- The frontend uses no route names. The pages hard-code paths (`/chirps`, `/login`, and so on), so there's no Ziggy, Wayfinder or generated route helper in any app.

## Data model

All three apps use SQLite for local development and tests.

### Migrations

Same tables and columns as `rust/database/migrations/`. Column types follow each framework's schema builder.

`users`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | big integer, primary key, auto increment | |
| `name` | string (255) | |
| `email` | string (255) | unique |
| `email_verified_at` | timestamp | nullable |
| `password` | string (255) | hashed (bcrypt) |
| `remember_token` | string (100) | nullable |
| `created_at`, `updated_at` | timestamps | |

`sessions`: `id` string primary key, `user_id` big integer nullable indexed, `ip_address` string(45) nullable, `user_agent` text nullable, `payload` long text, `last_activity` indexed (PHP's skeleton stores it as an integer, which it keeps).

`chirps`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | big integer, primary key, auto increment | |
| `user_id` | foreign id to `users.id` | cascade on delete |
| `message` | string (255) | |
| `created_at`, `updated_at` | timestamps | |

Each app also has its framework's standard cache, jobs and failed-jobs tables (Rust uses `laravel::cache::tables!()` and `laravel::queue::tables!()`). The chirps migration is called `create_chirps_table` in all three.

### Models

`User` (`rust/src/models/user.rs`)

- Fields: `id`, `name`, `email`, `email_verified_at`, `password`, `remember_token`, `created_at`, `updated_at`.
- `password` and `remember_token` never serialize (Rust: `#[serde(skip)]`; PHP: `#[Hidden]`; Go: `json:"-"`). All three frameworks hide the password.
- `email` does serialize. That's correct for the logged-in user's own `user` shared prop, and it's exactly why the feed needs its own shape (see "The feed").
- Relationship: `chirps` has many `Chirp`.
- Factory: random name, unique random email, `email_verified_at` now, password `password`. Plus an `unverified` state that sets `email_verified_at` to null.

`Chirp` (`rust/src/models/chirp.rs`)

- Fields: `id`, `user_id`, `message`, `created_at`, `updated_at`.
- Relationship: `user` belongs to `User`.
- Mass-assignable: `message` only. `user_id` comes from the relationship (`user.chirps().create(...)`), never from the request.
- Factory: a new `User` from the user factory, and a fake sentence as the message.

### Policy

`ChirpPolicy` lives next to the model where the framework allows it.

| Ability | Rule |
| --- | --- |
| `update` | `user.id == chirp.user_id` |
| `delete` | `user.id == chirp.user_id` |

A failed check is a 403. Editing runs the `update` check before validation in all three apps, and deleting runs the `delete` check in the handler. The "What each piece is called" table shows how each framework does it.

## Validation

Identical rules, limits and messages. The Rust app uses Laravel PHP's default English messages, so PHP gets them for free and Go matches them.

`NewChirp` (POST `/chirps`) and `EditChirp` (PUT `/chirps/{chirp}`)

| Field | Rules | Messages |
| --- | --- | --- |
| `message` | required, string, max 255 characters | "The message field is required." / "The message field must not be greater than 255 characters." |

`NewChirp` requires an authenticated user. `EditChirp` also runs the `update` policy first.

`Registration` (POST `/register`)

| Field | Rules | Messages |
| --- | --- | --- |
| `name` | required, string, max 255 | "The name field is required." / "The name field must not be greater than 255 characters." |
| `email` | lowercased before validation, then required, valid email, unique in `users.email` | "The email field is required." / "The email field must be a valid email address." / "The email has already been taken." |
| `password` | required, framework default password rule (min 8 characters), confirmed by `password_confirmation` | "The password field is required." / "The password field must be at least 8 characters." / "The password field confirmation does not match." |

Rust has no max length on `email`, so neither do the others. Lowercasing happens before the unique check, so `Ada@Example.com` collides with `ada@example.com` and is stored lowercase. PHP lowercases in the FormRequest's `prepareForValidation()` rather than using Laravel's `lowercase` rule, because that rule rejects mixed case instead of normalizing it.

`Login` (POST `/login`)

| Field | Rules |
| --- | --- |
| `email` | lowercased, required, valid email |
| `password` | required |
| `remember` | optional boolean, default false (the checkbox posts `"true"`) |

Login flow, from `rust/src/http/handlers/sessions.rs`:

1. Rate limit key is `login:{lowercased email}|{ip}`, limit 5 per minute.
2. Check the limit before attempting. If it's exhausted, Rust returns a `429 Too Many Requests`.
3. Attempt the login with the `remember` flag. On failure, count a hit and fail validation on `email` with "These credentials do not match our records."
4. On success, clear the counter, regenerate the session, and redirect to the intended URL or `/chirps`.

Only failed attempts count. Go also returns a 429. PHP uses the Breeze-style version, a validation error on `email` instead.

Logout: log out, invalidate the session and regenerate the CSRF token (PHP does this explicitly; Rust does it inside `auth.logout()`), clear Inertia's history state, and redirect to `/`.

Registration: create the user, log them in, redirect to `/chirps`.

## The feed

### The safe feed every app ships

`GET /chirps` renders `Chirps/Index` with a `chirps` prop: every chirp, eager-loading its author in one query, ordered by `created_at` descending then `id` descending. Each item has exactly this shape:

```json
{
  "id": 1,
  "message": "Hello from Rust",
  "created_at": "2026-12-01T21:06:21Z",
  "updated_at": "2026-12-01T21:06:21Z",
  "author": { "id": 7, "name": "Taylor" }
}
```

Every app calls this shape `FeedChirp`:

- Rust: the `FeedChirp` and `Author` structs and `impl From<Chirp> for FeedChirp` in `rust/src/http/handlers/chirps.rs`.
- PHP: a `FeedChirp` JSON resource (`php/app/Http/Resources/FeedChirp.php`) returning exactly those keys, with the prop unwrapped to a plain array.
- Go: `FeedChirp` and `Author` structs with JSON tags, built from the loaded chirps.

Timestamps: the page only needs strings that `new Date()` can parse, plus `created_at !== updated_at` to show "edited". Each app uses its framework's default ISO 8601 serialization, so the fractional seconds differ.

### Why not pass the models straight through

The obvious first version passes the models straight to the page, for example `Chirp::with('user')->latest()->get()` in PHP or the Rust `Chirp` model with its `user` relation loaded. Each chirp then carries a `user` object with `email`, `email_verified_at` and timestamps. The password and remember token are still hidden in all three, and that's the twist: every framework hid the password, but none of them could know the email is private on this page. Anyone could read every author's email in the page's JSON (the `data-page` attribute or the Inertia XHR response).

That naive version isn't in this repo. The test `the_feed_shows_authors_without_their_emails` fails against it.

## Inertia

### Shared props

From `rust/src/http/middleware/handle_inertia_requests.rs`, on every Inertia response:

| Prop | Value |
| --- | --- |
| `name` | `config('app.name')`, which is `Chirper` from `APP_NAME` |
| `user` | the logged-in `User` serialized (id, name, email, email_verified_at, created_at, updated_at) or `null` |
| `status` | the session flash value `status`, or `null` (nothing sets it yet; it's there for parity) |

PHP's starter kit and Go's docs both share the user as `auth.user`. All three apps share it flat as `user`, because `AppLayout`, `Welcome` and `Chirps/Index` read `props.user`.

Errors: validation errors arrive through Inertia's standard `errors` prop (one string per field, the first message). Non-Inertia error responses (404, 403, 500) render the `Error` page with `error: { status, message }`. PHP has no built-in equivalent, so it renders `Error` from the exception handler in `bootstrap/app.php`, following the Inertia docs' error-page recipe. A 403 on an Inertia request may show Inertia's modal in development; the tests only check the status code.

### Page props

| Page | Props |
| --- | --- |
| `Welcome` | `laravelVersion`: the framework's version string |
| `Auth/Login` | none |
| `Auth/Register` | none |
| `Chirps/Index` | `chirps`: `FeedChirp[]` |
| `Error` | `error: { status: number, message: string }` |

## Frontend

All three apps use the same React + Inertia v3 + TypeScript + Tailwind v4 pages, copied from `rust/` into the same paths in `php/` and `go/`:

```
resources/css/app.css            (only the @source not lines differ, for each stack's folders)
resources/js/app.tsx
resources/js/components/Field.tsx
resources/js/layouts/AppLayout.tsx
resources/js/pages/Auth/Login.tsx
resources/js/pages/Auth/Register.tsx
resources/js/pages/Chirps/Index.tsx
resources/js/pages/Error.tsx
resources/js/pages/Welcome.tsx
resources/js/types/index.ts
resources/js/welcome/terrain.ts
resources/js/welcome/terrain.wgsl
resources/images/laravel.svg
resources/images/sky.webp
tsconfig.json                    (same compiler options and @/* alias)
```

The npm dependencies match `rust/package.json` (`@inertiajs/react` and `@inertiajs/vite` ^3.8, React ^19.3, Tailwind ^4.3, `vgpu` and `@vgpu/wgsl` for the welcome terrain, `laravel-vite-plugin` ^3.2). Only the backend-specific parts differ: the root HTML template, the `dev` scripts in `package.json`, and the Vite config's server watch ignores.

What isn't byte-identical, by design:

- `AppLayout.tsx` shows an emoji next to the app name (🦀, 🐘, 🐹), and `Welcome.tsx` names the framework and links to its docs ("Laravel for Rust", "Laravel", "Laravel for Go").
- The root template: Rust uses `resources/views/app.html` (MiniJinja-style `{{ vite(...) }}`, `{{ inertia }}`), PHP uses `resources/views/app.blade.php` (`@viteReactRefresh`, `@vite([...])`, `<x-inertia::head>`, `<x-inertia::app />`), and Go uses its starter's `resources/views/app.html` (Go `html/template`: `{{viteReactRefresh}}`, `{{vite ...}}`, `{{.Head}}`, `{{.Body}}`). All three keep the same `<head>` contents (Bunny fonts link, viewport meta).

### Where each app started

- Rust (`rust/`): a new Laravel for Rust app, and the source of the shared pages. Root template `resources/views/app.html`, shared props in `src/http/middleware/handle_inertia_requests.rs`.
- PHP (`php/`): Laravel's blank React starter kit (Laravel 13, Inertia v3, React 19, TypeScript, Tailwind 4, Vite Plus, no auth UI, no Fortify), created with `laravel new php --php --react --no-authentication --phpunit --database=sqlite --npm --no-boost`. The kit's own pages, components, layouts, hooks and types were replaced with the shared files, and Wayfinder was removed because the shared pages use plain paths. Rust's `app.tsx` passes `serverHead: true` to `createInertiaApp`, which reads a `head` page prop that Laravel for Rust sends. inertia-laravel 3.8 sends no `head` prop, so in PHP the option does nothing; it stays so `app.tsx` is byte-identical, and titles come from each page's `<Head>`. `phpunit.xml` sets `INERTIA_SSR_ENABLED=false`.
- Go (`go/`): the Laravel for Go starter at tag v0.2.0, which already ships the same frontend stack with only `Welcome` and `Error` pages and no auth UI. Its database driver was switched from Postgres to SQLite (`go.laravel.com/db/sqlite`), and register, login and logout follow the framework's authentication docs.

## Seed data

From `rust/database/seeders/mod.rs`, the default seeder creates:

1. `Test User` with email `test@example.com` (password `password` from the factory) and 2 chirps.
2. 4 more factory users, each with 2 chirps.

That's 5 users and 10 chirps. Model events are off while seeding in all three (`without_events` in Rust, `WithoutModelEvents` in PHP, `WithoutEvents: true` in Go).

## Tests

Every Rust test has an equivalent with the same name (adapted to each language's casing rules) and the same assertions. Each test gets a fresh database.

| File | Test | What it checks |
| --- | --- | --- |
| `welcome` | `the_welcome_page_renders` | GET `/` is 200 |
| `api` | `the_api_reports_laravels_version` | GET `/api/version` is 200 with JSON `{ "laravel": <framework version> }` |
| `auth` | `people_can_register` | POST `/register` with name `Ada`, email `Ada@Example.com`, matching passwords `correct-horse-battery` redirects to `/chirps`, user is authenticated, `users` has name `Ada`, email `ada@example.com` |
| `auth` | `emails_must_be_unique` | existing user `ada@example.com`; registering with it fails validation on `email`, still a guest |
| `auth` | `users_can_log_in` | factory user with password `password` logs in, redirects to `/chirps`, authenticated as that user |
| `auth` | `a_wrong_password_is_rejected` | wrong password fails validation on `email`, still a guest |
| `auth` | `users_can_log_out` | POST `/logout` as a user redirects to `/`, now a guest |
| `chirps` | `guests_are_sent_to_login` | GET `/chirps` as a guest redirects to `/login` |
| `chirps` | `the_feed_shows_authors_without_their_emails` | author `Taylor` / `taylor@example.com` posts "Hello from Rust"; another user's GET `/chirps` is 200, the response contains "Hello from Rust" and "Taylor", and does not contain `taylor@example.com` |
| `chirps` | `users_can_post_a_chirp` | POST `/chirps` with "My first chirp" redirects to `/chirps`; `chirps` has that `user_id` and message |
| `chirps` | `chirps_must_have_a_short_message` | empty message and a 256-character message both fail validation on `message`; `chirps` count is 0 |
| `chirps` | `users_can_edit_their_own_chirps` | PUT `/chirps/{id}` with "Edited" by the owner redirects to `/chirps`; message is now "Edited" |
| `chirps` | `users_cannot_edit_someone_elses_chirp` | PUT by a stranger is 403; message unchanged |
| `chirps` | `users_can_delete_their_own_chirps` | DELETE by the owner redirects to `/chirps`; chirp is gone |
| `chirps` | `users_cannot_delete_someone_elses_chirp` | DELETE by a stranger is 403; chirp still exists |

The one string that changes: the feed test posts "Hello from PHP" and "Hello from Go" in those apps.

Naming per stack:

- Rust: `tests/{welcome,api,auth,chirps}.rs`, `#[laravel::test] async fn people_can_register`.
- PHP: `tests/Feature/{Welcome,Api,Auth,Chirps}Test.php`, PHPUnit methods like `public function test_people_can_register(): void` with `use RefreshDatabase;`.
- Go: `tests/feature/{welcome,api,auth,chirps}_test.go`, `package feature_test`, `func TestPeopleCanRegister(t *testing.T)` with `client := tests.New(t)`.

## What each piece is called

Rust entries come from the `laravel-rust` 0.1.3 crate, PHP entries from Laravel 13.45.0 with the blank React starter kit, and Go entries from `go.laravel.com` v0.2.0.

| Piece | Laravel for Rust | Laravel (PHP) | Laravel for Go |
| --- | --- | --- | --- |
| Version used | `laravel-rust` 0.1.3 | `laravel/framework` 13.45.0, `inertiajs/inertia-laravel` 3.8.0, PHP 8.5 | `go.laravel.com` v0.2.0 (its `laravel.Version` still reports `0.1.0`) |
| App bootstrap | `src/app.rs`, `Application::configure()` | `bootstrap/app.php`, `Application::configure()` | `bootstrap/app.go`, `Options()` |
| Web routes file | `src/routes/web.rs` | `routes/web.php` | `routes/web.go` |
| Route definition | `route.get("/chirps", chirps::index)` | `Route::get('/chirps', [ChirpController::class, 'index'])` | `route.Get("/chirps", chirps.Index)` |
| Guest group | `route.middleware(RedirectIfAuthenticated).group(...)` | `Route::middleware('guest')->group(...)` | `route.Middleware(auth.RedirectIfAuthenticated{}).Group(...)`, sends users to the route named `home` |
| Auth group | `route.middleware(Authenticate).group(...)` | `Route::middleware('auth')->group(...)` | `route.Middleware(auth.Authenticate{}).Group(...)`, sends guests to the route named `login` |
| Auth pages | `#[laravel::auth::page(home)]`, `#[laravel::auth::page(login)]` | `redirectGuestsTo('/login')`, `redirectUsersTo('/chirps')` in `bootstrap/app.php`, no route names | `route.Get("/chirps", chirps.Index).Name("home")`, `route.Get("/login", sessions.Create).Name("login")` |
| Handlers | `src/http/handlers/{chirps,registrations,sessions,welcome}.rs` | `app/Http/Controllers/{Chirp,Registration,Session,Welcome}Controller.php`, plain controllers with resource-style methods `index`, `store`, `update`, `destroy`, `create`, `show`, each route listed like Rust's | `handlers/{chirps,registrations,sessions,welcome}/` packages, funcs `Index`, `Store`, ... |
| Route model binding | handler arg `chirp: Chirp` | `Chirp $chirp` type-hint | `model.FromRoute[models.Chirp](r, "chirp")` |
| Validated input | `#[laravel::input] struct NewChirp` + `Valid<NewChirp>` | FormRequests in `app/Http/Requests/`: `StoreChirpRequest`, `UpdateChirpRequest`, `RegistrationRequest`, `LoginRequest` | `type NewChirp struct` with `Rules()` and `Authorize(r)` + `r.Validate[NewChirp]()` |
| Rules syntax | `#[validate(required, max_length(255))]` | `['required', 'string', 'max:255']` | `rule.Field(&f.Message, rule.Required, rule.Max(255))` |
| Lowercase email | `#[transform(lowercase)]` | `prepareForValidation()` merging `$this->string('email')->lower()` | struct tag `transform:"lowercase"` |
| Unique email | `unique(User::email)` | `unique:users,email` | `model.Unique[models.User]()` (no column argument: it defaults to the field's name, `email`) |
| Password rule | `password` (min 8 default) + `confirmed` | `Password::default()` (min 8 default) + `confirmed` | `rule.Password` (min 8 default) + `hash.Password` (bcrypt's 72-byte cap) + `rule.Confirmed` |
| Validation failure | automatic redirect back with errors | automatic redirect back with errors | `return web.Fail(err)` |
| Models | `src/models/{user,chirp}.rs`, `#[model] struct` | `app/Models/{User,Chirp}.php`, Eloquent | `models/{user,chirp}.go`, plain structs |
| Hide password | `#[serde(skip)]` | `#[Hidden(['password', 'remember_token'])]` | `json:"-"` |
| Relationships | `#[has_many] HasMany<Chirp>`, `#[belongs_to] BelongsTo<User>` | `hasMany(Chirp::class)`, `belongsTo(User::class)` | `model:"has_many"`, `model:"belongs_to"` tags |
| Eager load + order | `Chirp::query().with(Chirp::user).order_by(...)` | `Chirp::with('user')->latest()->latest('id')->get()` | `model.Query[models.Chirp]().With("user").OrderByDesc("created_at").OrderByDesc("id").Get(r)` |
| Create through relation | `create!(user.chirps() { ..input })` | `$request->user()->chirps()->create($validated)` | `model.CreateRelated(r, user, "chirps", &chirp)` |
| Safe feed type | `FeedChirp` + `Author` structs, `From<Chirp>` | `FeedChirp` JSON resource | `FeedChirp` + `Author` structs |
| Policy | `ChirpPolicy` with `#[policy]` in `models/chirp.rs`; `EditChirp` authorizes with `#[validate(authorize(ChirpPolicy::update, route("chirp")))]` before validation, `destroy` calls `user.authorize(ChirpPolicy::delete, &chirp)` | `app/Policies/ChirpPolicy.php` (auto-discovered), `UpdateChirpRequest::authorize()` runs `can('update', ...)` before validation, `Gate::authorize('delete', $chirp)` in `destroy` | ability funcs `UpdateChirp` / `DeleteChirp` in `models/chirp.go`; `EditChirp.Authorize` runs `auth.Authorize(r, models.UpdateChirp(&chirp))` before validation, `Destroy` runs `auth.Authorize(r, models.DeleteChirp(&chirp))` |
| Migrations | Rust fns in `database/migrations/*.rs` | PHP classes in `database/migrations/*.php` | Go fns in `database/migrations/*.go`, listed in `migrations.All` |
| Factories | `#[factory]` in the model file | `database/factories/{User,Chirp}Factory.php` | `database/factories/{user,chirp}.go`, `factory.New(...)`, chirps `.For("user", User)` |
| Seeder | `database/seeders/mod.rs`, `#[seeder(default)]` | `database/seeders/DatabaseSeeder.php` | `database/seeders/seeders.go`, `WithoutEvents: true` |
| Login | `auth.attempt(email, password).remember(..)` | `Auth::attempt($credentials, $remember)` | `auth.Attempt(r, email, password, remember)`, then `auth.RedirectIntended("/chirps")` |
| Rate limit | `rate_limit::check / hit / clear` with `Limit::per_minute(5)` | `RateLimiter::tooManyAttempts / hit / clear` in `SessionController::store` | `rate.Check / Hit / Clear` with `rate.PerMinute(5)`; a failed `Check` passed to `web.Fail` is a 429 |
| Logout | `auth.logout()` + `inertia.clear_history()` | `Auth::logout()`, session invalidate + regenerate token, `Inertia::clearHistory()` | `auth.Logout(r)` + `inertia.ClearHistory(r)` |
| Shared props | `HandleInertiaRequests::share` | `HandleInertiaRequests::share` | `share` func in `bootstrap/app.go`, `"user": models.CurrentUser(r)` |
| Error page | `error_page()` returns `"Error"` | `->withExceptions(...)->respond(...)` in `bootstrap/app.php` renders `Error` for 4xx, and for 5xx when `APP_DEBUG` is off | `inertia.Middleware{ErrorPage: "Error"}` |
| Root template | `resources/views/app.html` | `resources/views/app.blade.php` | `resources/views/app.html` |
| Tests | `tests/*.rs`, `#[laravel::test]` | `tests/Feature/*Test.php`, PHPUnit | `tests/feature/*_test.go`, `tests.New(t)` |
| Acting as a user | `.acting_as(&user)` | `->actingAs($user)` | `client.ActingAs(&user)` |
| Run tests | `cargo test` | `php artisan test` (`composer test` adds Pint and PHPStan) | `go test ./...` |
| Dev server | `laravel dev` (port 8000) | `composer run dev` (`php artisan dev`, port 8001 from `SERVER_PORT` in `.env`) | `laravel dev` (port 8002 from `SERVER_PORT` in `.env`) |
| Migrate / seed | `laravel migrate`, `laravel db:seed` | `php artisan migrate --seed` | `laravel migrate`, `laravel db:seed` |

## What each app needs in production

- Rust: a release binary (`cargo build --release`), built assets (`npm run build`), `APP_KEY`, the SQLite file on a persistent volume, and `laravel migrate` on deploy.
- PHP: PHP 8.4+ with `pdo_sqlite`, `composer install --no-dev`, `npm run build`, `APP_KEY`, persistent `storage/` and `database/database.sqlite`, and `php artisan migrate --force`.
- Go: a compiled binary, built assets, `APP_KEY`, a persistent SQLite volume, and the app's migrate command.

## Known differences

Where an app couldn't match Rust exactly, one line each.

- Rust: login throttling returns 429 rather than a validation error.
- PHP: login throttling is Breeze-style, a validation error on `email` ("Too many login attempts. Please try again in N seconds.") instead of a 429.
- PHP: timestamps serialize with microseconds (`2026-12-08T01:14:01.000000Z`) instead of Rust's whole-second RFC 3339.
- PHP: the first server-rendered `<title>` is `Chirper` from the Blade template, because `serverHead: true` has no `head` prop to read; each page's `<Head>` then sets it.
- PHP: 5xx errors show Laravel's debug page while `APP_DEBUG=true`; the `Error` page covers 4xx always and 5xx with debug off.
- PHP: the starter kit's production-only password defaults (min 12, mixed case, symbols, uncompromised) were removed so registration needs 8 characters in every environment, as in Rust.
- PHP: the user factory keeps the skeleton's random `remember_token` and `safeEmail()`.
- PHP: `vite.config.ts` lint ignores `vendor/**` instead of `target/**`.
- PHP: `package.json` drops `nodemon` and `concurrently` (only Rust's `dev` script uses them) and keeps the kit's optional `@laravel/multiplex`, which `php artisan dev` runs.
- Go: login throttling returns 429 too, like Rust (the `rate.Check` error goes straight to `web.Fail`).
- Go: the welcome page and `/api/version` show `0.1.0`, because `go.laravel.com` v0.2.0's `laravel.Version` constant was never bumped.
- Go: timestamps serialize as RFC 3339 with microseconds (`2026-12-08T01:12:25.676202Z`).
- Go: the API test is `TestTheAPIReportsLaravelsVersion`, keeping Go's `API` initialism from the starter.
- Go: `app.css` drops the starter's `@source inline(...)` line, which only listed classes for the framework's pagination views that this app doesn't use.
- Go: the root template and `vite.config.ts` stay as the starter ships them (a favicon link; `app.css` listed as a Vite input with `refresh: false`).
- Go: every shared frontend file apart from the emoji and framework name is byte-identical to `rust/`, including Rust's red welcome terrain in place of the starter's olive one.
