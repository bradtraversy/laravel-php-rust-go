use app::models::{Chirp, User};
use laravel::model::create;
use laravel::testing::prelude::*;

#[laravel::test]
async fn guests_are_sent_to_login(app: Application) {
    app.get("/chirps").await.assert_redirect_to("/login");
}

#[laravel::test]
async fn the_feed_shows_authors_without_their_emails(app: Application) -> laravel::Result<()> {
    let viewer = User::factory().create().await?;
    let author = create!(User::factory() { name: "Taylor", email: "taylor@example.com" }).await?;
    create!(Chirp::factory() { user: &author, message: "Hello from Rust" }).await?;

    app.get("/chirps")
        .acting_as(&viewer)
        .await
        .assert_ok()
        .assert_see("Hello from Rust")
        .assert_see("Taylor")
        .assert_dont_see("taylor@example.com");

    Ok(())
}

#[laravel::test]
async fn users_can_post_a_chirp(app: Application) -> laravel::Result<()> {
    let user = User::factory().create().await?;

    app.post("/chirps")
        .acting_as(&user)
        .form([("message", "My first chirp")])
        .await
        .assert_redirect_to("/chirps");

    app.assert_database_has("chirps", json!({ "user_id": user.id, "message": "My first chirp" }))
        .await;

    Ok(())
}

#[laravel::test]
async fn chirps_must_have_a_short_message(app: Application) -> laravel::Result<()> {
    let user = User::factory().create().await?;

    app.post("/chirps")
        .acting_as(&user)
        .form([("message", "")])
        .await
        .assert_invalid(&["message"]);

    app.post("/chirps")
        .acting_as(&user)
        .form([("message", "x".repeat(256).as_str())])
        .await
        .assert_invalid(&["message"]);

    app.assert_database_count("chirps", 0).await;

    Ok(())
}

#[laravel::test]
async fn users_can_edit_their_own_chirps(app: Application) -> laravel::Result<()> {
    let user = User::factory().create().await?;
    let chirp = create!(Chirp::factory() { user: &user }).await?;

    app.put(format!("/chirps/{}", chirp.id))
        .acting_as(&user)
        .form([("message", "Edited")])
        .await
        .assert_redirect_to("/chirps");

    assert_eq!(Chirp::find_or_fail(chirp.id).await?.message, "Edited");

    Ok(())
}

#[laravel::test]
async fn users_cannot_edit_someone_elses_chirp(app: Application) -> laravel::Result<()> {
    let chirp = Chirp::factory().create().await?;
    let stranger = User::factory().create().await?;

    app.put(format!("/chirps/{}", chirp.id))
        .acting_as(&stranger)
        .form([("message", "Hijacked")])
        .await
        .assert_forbidden();

    assert_eq!(Chirp::find_or_fail(chirp.id).await?.message, chirp.message);

    Ok(())
}

#[laravel::test]
async fn users_can_delete_their_own_chirps(app: Application) -> laravel::Result<()> {
    let user = User::factory().create().await?;
    let chirp = create!(Chirp::factory() { user: &user }).await?;

    app.delete(format!("/chirps/{}", chirp.id))
        .acting_as(&user)
        .await
        .assert_redirect_to("/chirps");

    app.assert_model_missing(&chirp).await;

    Ok(())
}

#[laravel::test]
async fn users_cannot_delete_someone_elses_chirp(app: Application) -> laravel::Result<()> {
    let chirp = Chirp::factory().create().await?;
    let stranger = User::factory().create().await?;

    app.delete(format!("/chirps/{}", chirp.id))
        .acting_as(&stranger)
        .await
        .assert_forbidden();

    app.assert_model_exists(&chirp).await;

    Ok(())
}
