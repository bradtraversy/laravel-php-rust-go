use laravel::auth::Authenticated;
use laravel::inertia::{self, Page, props};
use laravel::model::{create, update};
use laravel::prelude::*;
use laravel::time::Timestamp;
use serde::Serialize;

use crate::models::{Chirp, ChirpPolicy, User};

#[laravel::input(fills = Chirp)]
#[validate(authenticated)]
pub struct NewChirp {
    #[validate(required, max_length(255))]
    pub message: String,
}

#[laravel::input(fills = Chirp)]
#[validate(authorize(ChirpPolicy::update, route("chirp")))]
pub struct EditChirp {
    #[validate(required, max_length(255))]
    pub message: String,
}

/// What the feed shows for each chirp, so other users' emails never reach the browser.
#[derive(Serialize)]
pub struct FeedChirp {
    id: i64,
    message: String,
    created_at: Timestamp,
    updated_at: Timestamp,
    author: Author,
}

#[derive(Serialize)]
pub struct Author {
    id: i64,
    name: String,
}

#[laravel::auth::page(home)]
pub async fn index() -> laravel::Result<Page> {
    let chirps: Vec<FeedChirp> = Chirp::query()
        .with(Chirp::user)
        .order_by(Chirp::created_at.desc())
        .order_by(Chirp::id.desc())
        .get()
        .await?
        .into_iter()
        .map(FeedChirp::from)
        .collect();

    Ok(inertia::render("Chirps/Index", props! { chirps }))
}

pub async fn store(
    Authenticated(user): Authenticated<User>,
    Valid(input): Valid<NewChirp>,
) -> laravel::Result<Redirect> {
    create!(user.chirps() { ..input }).await?;

    Ok(redirect!(index))
}

pub async fn update(mut chirp: Chirp, Valid(input): Valid<EditChirp>) -> laravel::Result<Redirect> {
    update!(chirp { ..input }).await?;

    Ok(redirect!(index))
}

pub async fn destroy(Authenticated(user): Authenticated<User>, chirp: Chirp) -> laravel::Result<Redirect> {
    user.authorize(ChirpPolicy::delete, &chirp).await?;

    chirp.delete().await?;

    Ok(redirect!(index))
}

impl From<Chirp> for FeedChirp {
    fn from(chirp: Chirp) -> Self {
        Self {
            author: Author {
                id: chirp.user.id,
                name: chirp.user.name.clone(),
            },
            id: chirp.id,
            message: chirp.message,
            created_at: chirp.created_at,
            updated_at: chirp.updated_at,
        }
    }
}
