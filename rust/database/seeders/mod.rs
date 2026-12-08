use laravel::db::seeder;
use laravel::model::create;

use crate::models::{Chirp, User};

#[seeder(default, without_events)]
pub async fn database() -> laravel::Result<()> {
    let test_user = create!(User::factory() {
        name: "Test User",
        email: "test@example.com",
    })
    .await?;

    Chirp::factory().for_(Chirp::user, &test_user).count(2).create().await?;

    User::factory()
        .count(4)
        .has(User::chirps, Chirp::factory().count(2))
        .create()
        .await?;

    Ok(())
}
