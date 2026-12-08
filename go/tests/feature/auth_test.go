package feature_test

import (
	"net/url"
	"testing"

	"go.laravel.com/db"

	"app/database/factories"
	"app/models"
	"app/tests"
)

func TestPeopleCanRegister(t *testing.T) {
	client := tests.New(t)

	client.Post("/register", url.Values{
		"name":                  {"Ada"},
		"email":                 {"Ada@Example.com"},
		"password":              {"correct-horse-battery"},
		"password_confirmation": {"correct-horse-battery"},
	}).
		AssertRedirect("/chirps").
		AssertAuthenticated()

	client.AssertDatabaseHas("users", db.Values{"name": "Ada", "email": "ada@example.com"})
}

func TestEmailsMustBeUnique(t *testing.T) {
	client := tests.New(t)
	client.Create(factories.User, func(user *models.User) {
		user.Email = "ada@example.com"
	})

	client.Post("/register", url.Values{
		"name":                  {"Ada"},
		"email":                 {"ada@example.com"},
		"password":              {"correct-horse-battery"},
		"password_confirmation": {"correct-horse-battery"},
	}).
		AssertInvalid("email").
		AssertGuest()
}

func TestUsersCanLogIn(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)

	client.Post("/login", url.Values{"email": {user.Email}, "password": {"password"}}).
		AssertRedirect("/chirps").
		AssertAuthenticatedAs(&user)
}

func TestAWrongPasswordIsRejected(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)

	client.Post("/login", url.Values{"email": {user.Email}, "password": {"wrong"}}).
		AssertInvalid("email").
		AssertGuest()
}

func TestUsersCanLogOut(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)

	client.ActingAs(&user).
		Post("/logout", nil).
		AssertRedirect("/").
		AssertGuest()
}
