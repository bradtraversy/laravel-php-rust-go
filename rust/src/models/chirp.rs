use laravel::auth::policy;
use laravel::model::{BelongsTo, Faker, IntoCreate, create, factory, model};
use laravel::time::Timestamp;

use crate::models::User;

#[model]
pub struct Chirp {
    pub id: i64,
    pub user_id: i64,
    pub message: String,
    pub created_at: Timestamp,
    pub updated_at: Timestamp,

    #[belongs_to]
    pub user: BelongsTo<User>,
}

pub struct ChirpPolicy;

#[policy]
impl ChirpPolicy {
    pub fn update(user: &User, chirp: &Chirp) -> bool {
        user.id == chirp.user_id
    }

    pub fn delete(user: &User, chirp: &Chirp) -> bool {
        user.id == chirp.user_id
    }
}

#[factory(Chirp)]
pub struct ChirpFactory;

impl ChirpFactory {
    fn definition(fake: &mut Faker) -> impl IntoCreate<Chirp> {
        create!(Chirp {
            user: User::factory(),
            message: fake.sentence(),
        })
    }
}
