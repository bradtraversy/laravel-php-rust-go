package models

import (
	"context"
	"time"

	"go.laravel.com/auth"
)

type Chirp struct {
	ID        int64     `json:"id"`
	UserID    int64     `json:"user_id"`
	Message   string    `json:"message"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`

	User *User `json:"user,omitzero" model:"belongs_to"`
}

func UpdateChirp(chirp *Chirp) auth.Ability[User] {
	return func(_ context.Context, user *User) error {
		return auth.Allow(user.ID == chirp.UserID)
	}
}

func DeleteChirp(chirp *Chirp) auth.Ability[User] {
	return func(_ context.Context, user *User) error {
		return auth.Allow(user.ID == chirp.UserID)
	}
}
