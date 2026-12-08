# Chirper spec: one app, three Laravels

This is the contract the `php/` and `go/` builds follow so that all three Chirper apps match. The source of truth is the Rust app in `rust/` (Laravel for Rust, crate `laravel-rust` 0.1.3). Everything here is derived from its code and tests. Where a framework can't match exactly, do the closest natural thing in that framework and record the difference in the "Known differences" section of this file in your PR.

The goal for the video: the same React pages in every app, the same routes, rules, messages, props and test names, so a side-by-side diff shows only the backend.

## Behavior in one paragraph

Guests see a welcome page and can register or log in. Logged-in users see one shared feed of every chirp, newest first, can post a chirp of at most 255 characters, and can edit or delete only their own chirps. The feed never sends another user's email address to the browser: each chirp carries only its author's `id` and `name`.

## Routes

Mirror `rust/src/routes/web.rs` and `rust/src/routes/api.rs`. Handler names are the resource-style names used in Rust.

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
- Rust marks `/chirps` as the auth "home" page and `/login` as the auth "login" page with `#[laravel::auth::page(home)]` and `#[laravel::auth::page(login)]`. In PHP that's `redirectGuestsTo('/login')` and `redirectUsersTo('/chirps')` in `bootstrap/app.php`, so no route names are needed; in Go use whatever the framework offers.
- No route names are used by the frontend. The pages hard-code paths (`/chirps`, `/login`, ...), so don't add Ziggy, Wayfinder or generated route helpers to the shared pages.

## Data model

SQLite for local dev and tests in all three apps. Rust's CI uses Postgres; the PHP and Go apps only need SQLite.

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

`sessions`: `id` string primary key, `user_id` big integer nullable indexed, `ip_address` string(45) nullable, `user_agent` text nullable, `payload` long text, `last_activity` timestamp/integer indexed (PHP's skeleton uses an integer; keep the framework's default).

`chirps`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | big integer, primary key, auto increment | |
| `user_id` | foreign id to `users.id` | cascade on delete |
| `message` | string (255) | |
| `created_at`, `updated_at` | timestamps | |

Plus each framework's standard cache, jobs and failed-jobs tables if its starter ships them (Rust uses `laravel::cache::tables!()` and `laravel::queue::tables!()`). Name the chirps migration `create_chirps_table`.

### Models

`User` (`rust/src/models/user.rs`)

- Fields: `id`, `name`, `email`, `email_verified_at`, `password`, `remember_token`, `created_at`, `updated_at`.
- `password` and `remember_token` never serialize (Rust: `#[serde(skip)]`; PHP: `$hidden`; Go: `json:"-"`). This is the "all three hide the password" beat.
- `email` does serialize. That's correct for the logged-in user's own `user` shared prop, and it's exactly why the feed needs its own shape (see "The feed").
- Relationship: `chirps` has many `Chirp`.
- Factory: random name, unique random email, `email_verified_at` now, password `password`. Plus an `unverified` state that sets `email_verified_at` to null.

`Chirp` (`rust/src/models/chirp.rs`)

- Fields: `id`, `user_id`, `message`, `created_at`, `updated_at`.
- Relationship: `user` belongs to `User`.
- Mass-assignable / fillable: `message` only. `user_id` comes from the relationship (`user.chirps().create(...)`), never from the request.
- Factory: a new `User` from the user factory, message is a fake sentence.

### Policy

`ChirpPolicy` lives next to the model where the framework allows it.

| Ability | Rule |
| --- | --- |
| `update` | `user.id == chirp.user_id` |
| `delete` | `user.id == chirp.user_id` |

A failed check is a 403. In Rust, `update` is authorized inside the validated input (`#[validate(authorize(ChirpPolicy::update, route("chirp")))]`, so authorization runs before validation) and `destroy` calls `user.authorize(ChirpPolicy::delete, &chirp)` in the handler. PHP: a `ChirpPolicy` class with `Gate::authorize('update', $chirp)` (or a FormRequest `authorize()`) and `Gate::authorize('delete', $chirp)`. Go: whatever its auth package offers.

## Validation

Identical rules, limits and messages. The Rust app uses Laravel PHP's default English messages, so PHP gets them for free and Go should match them.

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

Notes: Rust has no max length on `email`; don't add one. Lowercasing happens before the unique check, so `Ada@Example.com` collides with `ada@example.com` and is stored lowercase. In PHP, lowercase in the FormRequest's `prepareForValidation()` and validate with `required|string|email|unique:users,email`. Don't use the `lowercase` rule: it rejects mixed case instead of normalizing it, which is not what Rust does.

`Login` (POST `/login`)

| Field | Rules |
| --- | --- |
| `email` | lowercased, required, valid email |
| `password` | required |
| `remember` | optional boolean, default false (the checkbox posts `"true"`) |

Login flow, from `rust/src/http/handlers/sessions.rs`:

1. Rate limit key is `login:{lowercased email}|{ip}`, limit 5 per minute.
2. Check the limit before attempting. If exhausted, Rust returns a `429 Too Many Requests`.
3. Attempt the login with the `remember` flag. On failure, count a hit and fail validation on `email` with "These credentials do not match our records."
4. On success, clear the counter, regenerate the session, and redirect to the intended URL or `/chirps`.

Only failed attempts count. PHP's natural version (Breeze's `LoginRequest::ensureIsNotRateLimited`) returns a validation error on `email` ("Too many login attempts. Please try again in N seconds.") instead of a 429. Either is acceptable; record which one you shipped under "Known differences".

Logout: log out, invalidate the session and regenerate the CSRF token (PHP does this explicitly; Rust does it inside `auth.logout()`), clear Inertia's history state (`inertia.clear_history()` in Rust, `Inertia::clearHistory()` in PHP), redirect to `/`.

Registration: create the user, log them in, redirect to `/chirps`.

## The feed

### Safe feed (what every app ships)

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

In Rust this is the `FeedChirp` + `Author` structs and `impl From<Chirp> for FeedChirp` in `rust/src/http/handlers/chirps.rs`. Make the equivalent as small and explicit as the framework allows, and name it the same:

- PHP: a `FeedChirp` JSON resource (`app/Http/Resources/FeedChirp.php`) returning exactly those keys with `author => ['id' => ..., 'name' => ...]`, used as `FeedChirp::collection($chirps)` (unwrap the `data` key, or map to arrays, so the prop is a plain array).
- Go: `FeedChirp` and `Author` structs with JSON tags, built from the loaded chirps.

Timestamps: the page only needs strings that `new Date()` can parse, plus `created_at !== updated_at` to show "edited". Rust serializes RFC 3339 (`2026-12-01T21:06:21Z`); PHP's default is `2026-12-01T21:06:21.000000Z`. Use each framework's default ISO 8601 serialization; the fractional seconds may differ.

### Naive feed (for the video only, don't keep it)

The obvious first version passes the models straight through, for example `Chirp::with('user')->latest()->get()` in PHP or the Rust `Chirp` model with its `user` relation loaded. Each chirp then carries a `user` object with `email`, `email_verified_at` and timestamps. The password and remember token are still hidden in all three, which is the twist: every framework hid the password, none of them could know the email is private to this page. Anyone can read every author's email in the page's JSON (`data-page` attribute or the Inertia XHR response).

For the recording, show the naive version on a throwaway branch or stash, demonstrate the leak in devtools, then switch to `FeedChirp`. Don't commit the naive version to `main`. The test `the_feed_shows_authors_without_their_emails` fails against the naive version, which makes a good on-camera moment.

## Inertia

### Shared props

From `rust/src/http/middleware/handle_inertia_requests.rs`, on every Inertia response:

| Prop | Value |
| --- | --- |
| `name` | `config('app.name')`, which is `Chirper` from `APP_NAME` |
| `user` | the logged-in `User` serialized (id, name, email, email_verified_at, created_at, updated_at) or `null` |
| `status` | the session flash value `status`, or `null` (nothing sets it yet; keep it for parity) |

Errors: validation errors arrive through Inertia's standard `errors` prop (one string per field, the first message). Non-Inertia error responses (404, 403, 500) render the `Error` page with `error: { status, message }` (Rust's `error_page()` returns `"Error"`). PHP has no built-in equivalent: render `Error` from the exception handler in `bootstrap/app.php` with `->withExceptions(...)->respond(...)` as in the Inertia docs' error-page recipe. 403 on an Inertia request may show Inertia's modal in dev; tests only check the status code.

### Page props

| Page | Props |
| --- | --- |
| `Welcome` | `laravelVersion`: the framework's version string |
| `Auth/Login` | none |
| `Auth/Register` | none |
| `Chirps/Index` | `chirps`: `FeedChirp[]` |
| `Error` | `error: { status: number, message: string }` |

## Frontend

All three apps use the same React + Inertia v3 + TypeScript + Tailwind v4 pages. The Rust app is the source. Copy these files byte for byte from `rust/` into the same paths in `php/` and `go/`:

```
resources/css/app.css            (adjust only the @source not lines for the stack's folders)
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
tsconfig.json                    (keep the same compiler options and @/* alias)
```

Match the npm dependencies in `rust/package.json` (`@inertiajs/react` and `@inertiajs/vite` ^3.8, React ^19.3, Tailwind ^4.3, `vgpu` and `@vgpu/wgsl` for the welcome terrain, `laravel-vite-plugin` ^3.2). Only the backend-specific parts may differ: the root HTML template, the `dev` scripts in `package.json`, and the Vite config's server watch ignores.

What can't be byte-identical, by design:

- `AppLayout.tsx` shows a crab emoji next to the app name, and `Welcome.tsx` titles the logo "Laravel for Rust v..." and links to the Rust docs. Change only those strings in each copy (PHP: elephant and "Laravel v...", PHP docs; Go: gopher-ish emoji or "Go" and "Laravel for Go v...", Go docs). If you'd rather keep the pages byte-identical, the clean fix is a shared `framework` prop (`{ name, emoji, docsUrl }`) added to all three apps' shared props in one follow-up PR; don't do it unilaterally in one app.
- The root template: Rust uses `resources/views/app.html` (MiniJinja-style `{{ vite(...) }}`, `{{ inertia }}`), PHP uses `resources/views/app.blade.php` (`@viteReactRefresh`, `@vite([...])`, `@inertiaHead`, `@inertia`), Go uses whatever its starter ships. Keep the same `<head>` contents (Bunny fonts link, viewport meta).

### How each app takes the pages

- Rust (`rust/`): source of truth. Root template `resources/views/app.html`, shared props in `src/http/middleware/handle_inertia_requests.rs`.
- PHP (`php/`): start from Laravel's blank React starter kit, which is Laravel 13 + Inertia v3 + React 19 + TypeScript + Tailwind 4 + Vite Plus with no auth UI and no Fortify: `laravel new php --php --react --no-authentication --phpunit --database=sqlite --npm --no-boost` (flags checked against `laravel new --help` with CLI 0.3.0; run it from the repo root after `git rm php/.gitkeep && rmdir php`, so it creates `php/` itself). Then delete the kit's `resources/js/pages/welcome.tsx`, its `components/`, `layouts/`, `hooks/`, `lib/` and `types/` folders, copy the shared files above in, and replace its `app.tsx` with Rust's. Remove Wayfinder (`@laravel/vite-plugin-wayfinder`, `laravel/wayfinder`, the `wayfinder()` Vite plugin and generated `resources/js/actions` / `routes`) since the shared pages use plain paths. Add `vgpu` and `@vgpu/wgsl` plus the `wgslVitePlugin()` for the welcome terrain. Root view stays `resources/views/app.blade.php` with `@viteReactRefresh`, `@vite(['resources/js/app.tsx', "resources/js/pages/{$page['component']}.tsx"])`, `<x-inertia::head>` and `<x-inertia::app />`. Rust's `app.tsx` passes `serverHead: true` to `createInertiaApp`, which reads a `head` page prop that Laravel for Rust's head manager sends. inertia-laravel 3.8 sends no `head` prop, so in PHP the option is a harmless no-op; it stays so `app.tsx` is byte-identical, and titles come from each page's `<Head>` with the Blade `<title>` as the first-load default. Set `INERTIA_SSR_ENABLED=false` in `phpunit.xml`.
- Go (`go/`): the v0.2.0 starter already ships the same stack (Inertia v3, React 19, TypeScript, Tailwind 4, Vite Plus, `vgpu`), with only `Welcome` and `Error` pages and no auth UI. Copy the shared files over its `resources/js` and `resources/css/app.css`. Keep its `resources/views/app.html` (Go `html/template`: `{{viteReactRefresh}}`, `{{vite ...}}`, `{{.Head}}`, `{{.Body}}`) and `resources/resources.go`. Keep the starter's `@source inline(...)` line in `app.css` if its error page needs it.

Shared props: PHP's kit and Go's docs both share the user as `auth.user`. All three apps must share it flat as `user`, because `AppLayout`, `Welcome` and `Chirps/Index` read `props.user`.

## Seed data

From `rust/database/seeders/mod.rs`, the default seeder creates:

1. `Test User` with email `test@example.com` (password `password` from the factory) and 2 chirps.
2. 4 more factory users, each with 2 chirps.

That's 5 users and 10 chirps. Model events are off while seeding in Rust (`without_events`); PHP's `WithoutModelEvents` trait in `DatabaseSeeder` matches.

## Tests

Every Rust test has an equivalent with the same name (adapted to the language's casing rules) and the same assertions. Rust tests use a fresh database per test (`refresh_database()`), bcrypt rounds 4, in-memory sessions and cache.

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

The one string that changes: the feed test posts "Hello from PHP" and "Hello from Go" in those apps. Everything else stays identical.

Naming per stack:

- Rust: `tests/{welcome,api,auth,chirps}.rs`, `#[laravel::test] async fn people_can_register`.
- PHP: PHPUnit (the starter kits ship it; install with `--phpunit`), `tests/Feature/{Welcome,Api,Auth,Chirps}Test.php`, methods `public function test_people_can_register(): void` with `use RefreshDatabase;`. Delete the skeleton's example tests.
- Go: `tests/feature/{welcome,api,auth,chirps}_test.go`, `package feature_test`, `func TestPeopleCanRegister(t *testing.T)` with `client := tests.New(t)` (Go test names must start with `Test` and are CamelCase by convention). The starter's `welcome_test.go` and `api_test.go` already exist; rename their tests to match.

## What each piece is called

Rust entries were read from the installed `laravel-rust` 0.1.3 crate. PHP entries were confirmed in the `php/` build (Laravel 13.45.0, blank React starter kit). Go entries come from the running `go/` app on `go.laravel.com` v0.2.0. Anything marked "to confirm in build" wasn't verified in running code yet; the build session fills it in.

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
| Policy | `ChirpPolicy` with `#[policy]` in `models/chirp.rs` | `app/Policies/ChirpPolicy.php` (auto-discovered), `UpdateChirpRequest::authorize()` runs `can('update', ...)` before validation, `Gate::authorize('delete', $chirp)` in `destroy` | ability funcs `UpdateChirp` / `DeleteChirp` in `models/chirp.go`; `EditChirp.Authorize` runs `auth.Authorize(r, models.UpdateChirp(&chirp))` before validation, `Destroy` runs `auth.Authorize(r, models.DeleteChirp(&chirp))` |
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
| Dev server | `laravel dev` (port 8000) | `composer run dev` (`php artisan dev`, port 8001 from `SERVER_PORT` in `.env`) | `laravel dev` (`SERVER_PORT=8002` in `.env`, default 8000) |
| Migrate / seed | `laravel migrate`, `laravel db:seed` | `php artisan migrate --seed` | `laravel migrate`, `laravel db:seed` (the Laravel CLI 0.3.0 runs Go app commands) |

## Toolchain and setup for each build session

Checked on trav-dev on 2026-12-07: Ubuntu 24.04.5, Rust stable, Node 24, Laravel CLI 0.3.0 at `~/.laravel/bin/laravel`. No PHP, Composer or Go. There's no passwordless sudo, so everything installs per user.

Every build session:

1. Work in its own worktree of this repo on a `feature/` branch (`feature/php-app`, `feature/go-app`). Push the branch and open a PR against `main`. Never merge.
2. Commit like a person would: small, logical commits with short plain messages (for example "Scaffold Laravel app", "Add chirps migration and model", "Copy shared React pages", "Add feed tests"). No AI attribution.
3. If the installer creates a nested `.git` inside the app folder, delete it so the app stays part of this repo. Don't commit the starter's own `LICENSE`/`README` changes beyond what the app needs.
4. Copy the `.env.example` to `.env` locally, generate a key, never commit `.env`, SQLite files or build output (the root `.gitignore` covers them).
5. Dev ports, so all three can run at once: Rust 8000, PHP 8001, Go 8002. Vite picks the next free port by itself.
6. Run the app's full test suite, its formatter/linter, `npm run types:check` and `npm run build` before opening the PR, and diff the shared frontend files against `rust/` (`diff -r rust/resources/js php/resources/js`) so any difference is deliberate.

PHP session:

```bash
# PHP 8.5 + Composer (static herd-lite builds in ~/.config/herd-lite/bin), Laravel's official installer
/bin/bash -c "$(curl -fsSL https://php.new/install/linux/8.5)"
source ~/.bashrc
php -v && composer -V
php -m | grep -i -E 'pdo_sqlite|sqlite3'   # must print pdo_sqlite; stop and report if it doesn't
```

php.new also installs its own copy of the Laravel CLI into `~/.config/herd-lite/bin` and puts that folder first on `PATH`, so afterwards `laravel` may resolve to that copy instead of `~/.laravel/bin/laravel`. Either works for `laravel new`; check `which laravel` and `laravel --version`. Laravel 13 needs PHP 8.3+. Then scaffold into `php/` with the `laravel new` command in "How each app takes the pages", run with `php artisan serve --port=8001` (or set the port in `composer run dev`).

Go session:

```bash
# Go 1.27.4, official go.dev tarball, user-level in ~/.local/go
cd /tmp && curl -fsSLO https://go.dev/dl/go1.27.4.linux-amd64.tar.gz
echo "7226736c2339719cda28fbf3a54d71aa63bcefe376e98cef00034268dab24840  go1.27.4.linux-amd64.tar.gz" | sha256sum -c -
rm -rf ~/.local/go && mkdir -p ~/.local && tar -C ~/.local -xzf go1.27.4.linux-amd64.tar.gz
echo 'export PATH="$HOME/.local/go/bin:$HOME/go/bin:$PATH"' >> ~/.bashrc
export PATH="$HOME/.local/go/bin:$HOME/go/bin:$PATH"
go version   # go1.27.4 linux/amd64
```

The Laravel for Go starter's `go.mod` says `go 1.27` and requires `go.laravel.com v0.2.0`; pin that version. The Laravel CLI 0.3.0 has no `--go` option for `laravel new`, so clone the starter instead: from the repo root, `git rm go/.gitkeep && rmdir go`, then `git clone --depth 1 --branch v0.2.0 https://github.com/laravel/go go && rm -rf go/.git`. Switch the database to SQLite: replace `go.laravel.com/db/postgres` and `postgres.Driver` with `go.laravel.com/db/sqlite` and `sqlite.Driver` in `bootstrap/app.go`, run `go mod tidy`, and set `DATABASE_URL=sqlite:storage/database.sqlite` (relative to the app folder; Laravel creates the file). Tests read `DATABASE_URL` from `.env` and give each test its own in-memory SQLite database, so copy `.env.example` to `.env` and run `laravel key:generate` before `go test ./...`. Read the framework docs that ship with the module through `.agents/skills/writing-laravel-go-apps/scripts/docs-path.sh` rather than guessing APIs. The starter has no auth pages or handlers; register, login and logout follow `docs/authentication.md`. The `dev` script runs `air` through `go run`, so it needs no separate install.

## Deployment (later, not now)

All three apps will be deployed privately to Coolify on trav-hub under `*.staging.traversylab.com`, tailnet only. Don't add deployment config in the build PRs. What each app will need, for the record:

- Rust: a release binary (`cargo build --release`), built assets (`npm run build`), `APP_KEY`, SQLite file on a persistent volume, `laravel migrate` on deploy.
- PHP: PHP 8.4+ with `pdo_sqlite`, `composer install --no-dev`, `npm run build`, `APP_KEY`, persistent `storage/` and `database/database.sqlite`, `php artisan migrate --force`.
- Go: a compiled binary, built assets, `APP_KEY`, persistent SQLite volume, the Go app's migrate command.

## Known differences

Each build PR appends what it couldn't match here, one line each.

- Rust: login throttling returns 429 rather than a validation error.
- PHP: login throttling is Breeze-style, a validation error on `email` ("Too many login attempts. Please try again in N seconds.") instead of a 429.
- PHP: timestamps serialize with microseconds (`2026-12-08T01:14:01.000000Z`) instead of Rust's whole-second RFC 3339.
- PHP: the first server-rendered `<title>` is `Chirper` from the Blade template, because `serverHead: true` has no `head` prop to read; each page's `<Head>` then sets it.
- PHP: 5xx errors show Laravel's debug page while `APP_DEBUG=true`; the `Error` page covers 4xx always and 5xx with debug off.
- PHP: the starter kit's production-only password defaults (min 12, mixed case, symbols, uncompromised) were removed so registration needs 8 characters in every environment, as in Rust.
- PHP: the user factory keeps the skeleton's random `remember_token` and `safeEmail()`.
- PHP: `vite.config.ts` lint ignores `vendor/**` instead of `target/**` and the formatter also ignores the starter's `.github/**` workflow files.
- PHP: `package.json` drops `nodemon` and `concurrently` (only Rust's `dev` script uses them) and keeps the kit's optional `@laravel/multiplex`, which `php artisan dev` runs.
- Go: login throttling returns 429 too, like Rust (the `rate.Check` error goes straight to `web.Fail`).
- Go: the welcome page and `/api/version` show `0.1.0`, because `go.laravel.com` v0.2.0's `laravel.Version` constant was never bumped.
- Go: timestamps serialize as RFC 3339 with microseconds (`2026-12-08T01:12:25.676202Z`).
- Go: the API test is `TestTheAPIReportsLaravelsVersion`, keeping Go's `API` initialism from the starter.
- Go: `app.css` drops the starter's `@source inline(...)` line, which only listed classes for the framework's pagination views that this app doesn't use.
- Go: the root template and `vite.config.ts` stay as the starter ships them (a favicon link; `app.css` listed as a Vite input with `refresh: false`).
- Go: `AppLayout.tsx` shows 🐹 and `Welcome.tsx` says "Laravel for Go" and links to the Go docs; every other shared file is byte-identical to `rust/`, including Rust's red welcome terrain in place of the starter's olive one.
