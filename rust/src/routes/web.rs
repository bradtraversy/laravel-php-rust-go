use laravel::auth::{Authenticate, RedirectIfAuthenticated};
use laravel::prelude::*;

use crate::http::handlers::{chirps, registrations, sessions, welcome};

pub fn routes(route: &mut Router) {
    route.get("/", welcome::show);

    route.middleware(RedirectIfAuthenticated).group(|route| {
        route.get("/register", registrations::create);
        route.post("/register", registrations::store);
        route.get("/login", sessions::create);
        route.post("/login", sessions::store);
    });

    route.middleware(Authenticate).group(|route| {
        route.post("/logout", sessions::destroy);

        route.get("/chirps", chirps::index);
        route.post("/chirps", chirps::store);
        route.put("/chirps/{chirp}", chirps::update);
        route.delete("/chirps/{chirp}", chirps::destroy);
    });

    route.fallback(async || laravel::abort(404));
}
