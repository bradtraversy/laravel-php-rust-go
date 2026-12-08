<?php

namespace Tests\Feature;

use App\Models\Chirp;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ChirpsTest extends TestCase
{
    use RefreshDatabase;

    public function test_guests_are_sent_to_login(): void
    {
        $this->get('/chirps')->assertRedirect('/login');
    }

    public function test_the_feed_shows_authors_without_their_emails(): void
    {
        $viewer = User::factory()->create();
        $author = User::factory()->create(['name' => 'Taylor', 'email' => 'taylor@example.com']);
        Chirp::factory()->for($author)->create(['message' => 'Hello from PHP']);

        $this->actingAs($viewer)
            ->get('/chirps')
            ->assertOk()
            ->assertSee('Hello from PHP')
            ->assertSee('Taylor')
            ->assertDontSee('taylor@example.com');
    }

    public function test_users_can_post_a_chirp(): void
    {
        $user = User::factory()->create();

        $this->actingAs($user)
            ->post('/chirps', ['message' => 'My first chirp'])
            ->assertRedirect('/chirps');

        $this->assertDatabaseHas('chirps', ['user_id' => $user->id, 'message' => 'My first chirp']);
    }

    public function test_chirps_must_have_a_short_message(): void
    {
        $user = User::factory()->create();

        $this->actingAs($user)
            ->post('/chirps', ['message' => ''])
            ->assertInvalid(['message']);

        $this->actingAs($user)
            ->post('/chirps', ['message' => str_repeat('x', 256)])
            ->assertInvalid(['message']);

        $this->assertDatabaseCount('chirps', 0);
    }

    public function test_users_can_edit_their_own_chirps(): void
    {
        $user = User::factory()->create();
        $chirp = Chirp::factory()->for($user)->create();

        $this->actingAs($user)
            ->put("/chirps/{$chirp->id}", ['message' => 'Edited'])
            ->assertRedirect('/chirps');

        $this->assertSame('Edited', $chirp->fresh()->message);
    }

    public function test_users_cannot_edit_someone_elses_chirp(): void
    {
        $chirp = Chirp::factory()->create();
        $stranger = User::factory()->create();

        $this->actingAs($stranger)
            ->put("/chirps/{$chirp->id}", ['message' => 'Hijacked'])
            ->assertForbidden();

        $this->assertSame($chirp->message, $chirp->fresh()->message);
    }

    public function test_users_can_delete_their_own_chirps(): void
    {
        $user = User::factory()->create();
        $chirp = Chirp::factory()->for($user)->create();

        $this->actingAs($user)
            ->delete("/chirps/{$chirp->id}")
            ->assertRedirect('/chirps');

        $this->assertModelMissing($chirp);
    }

    public function test_users_cannot_delete_someone_elses_chirp(): void
    {
        $chirp = Chirp::factory()->create();
        $stranger = User::factory()->create();

        $this->actingAs($stranger)
            ->delete("/chirps/{$chirp->id}")
            ->assertForbidden();

        $this->assertModelExists($chirp);
    }
}
