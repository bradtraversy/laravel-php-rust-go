package feature_test

import (
	"fmt"
	"net/url"
	"strings"
	"testing"

	"go.laravel.com/db"
	"go.laravel.com/model"

	"app/database/factories"
	"app/models"
	"app/tests"
)

func TestGuestsAreSentToLogin(t *testing.T) {
	client := tests.New(t)

	client.Get("/chirps").AssertRedirect("/login")
}

func TestTheFeedShowsAuthorsWithoutTheirEmails(t *testing.T) {
	client := tests.New(t)
	viewer := client.Create(factories.User)
	author := client.Create(factories.User, func(user *models.User) {
		user.Name = "Taylor"
		user.Email = "taylor@example.com"
	})
	client.Create(factories.Chirp.For("user", author), func(chirp *models.Chirp) {
		chirp.Message = "Hello from Go"
	})

	client.ActingAs(&viewer).
		Get("/chirps").
		AssertOK().
		AssertSee("Hello from Go").
		AssertSee("Taylor").
		AssertDontSee("taylor@example.com")
}

func TestUsersCanPostAChirp(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)

	client.ActingAs(&user).
		Post("/chirps", url.Values{"message": {"My first chirp"}}).
		AssertRedirect("/chirps")

	client.AssertDatabaseHas("chirps", db.Values{"user_id": user.ID, "message": "My first chirp"})
}

func TestChirpsMustHaveAShortMessage(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)

	client.ActingAs(&user).
		Post("/chirps", url.Values{"message": {""}}).
		AssertInvalid("message")

	client.ActingAs(&user).
		Post("/chirps", url.Values{"message": {strings.Repeat("x", 256)}}).
		AssertInvalid("message")

	client.AssertDatabaseCount("chirps", 0)
}

func TestUsersCanEditTheirOwnChirps(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	chirp := client.Create(factories.Chirp.For("user", user))

	client.ActingAs(&user).
		Put(fmt.Sprintf("/chirps/%d", chirp.ID), url.Values{"message": {"Edited"}}).
		AssertRedirect("/chirps")

	edited, err := model.Find[models.Chirp](client.Context(), chirp.ID)
	if err != nil {
		t.Fatal(err)
	}
	if edited.Message != "Edited" {
		t.Errorf("message is %q, want %q", edited.Message, "Edited")
	}
}

func TestUsersCannotEditSomeoneElsesChirp(t *testing.T) {
	client := tests.New(t)
	chirp := client.Create(factories.Chirp)
	stranger := client.Create(factories.User)

	client.ActingAs(&stranger).
		Put(fmt.Sprintf("/chirps/%d", chirp.ID), url.Values{"message": {"Hijacked"}}).
		AssertForbidden()

	unchanged, err := model.Find[models.Chirp](client.Context(), chirp.ID)
	if err != nil {
		t.Fatal(err)
	}
	if unchanged.Message != chirp.Message {
		t.Errorf("message is %q, want %q", unchanged.Message, chirp.Message)
	}
}

func TestUsersCanDeleteTheirOwnChirps(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	chirp := client.Create(factories.Chirp.For("user", user))

	client.ActingAs(&user).
		Delete(fmt.Sprintf("/chirps/%d", chirp.ID)).
		AssertRedirect("/chirps")

	client.AssertModelMissing(&chirp)
}

func TestUsersCannotDeleteSomeoneElsesChirp(t *testing.T) {
	client := tests.New(t)
	chirp := client.Create(factories.Chirp)
	stranger := client.Create(factories.User)

	client.ActingAs(&stranger).
		Delete(fmt.Sprintf("/chirps/%d", chirp.ID)).
		AssertForbidden()

	client.AssertModelExists(&chirp)
}
