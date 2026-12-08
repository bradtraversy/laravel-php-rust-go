package chirps

import (
	"time"

	"go.laravel.com/auth"
	"go.laravel.com/db"
	"go.laravel.com/inertia"
	"go.laravel.com/model"
	"go.laravel.com/validation"
	"go.laravel.com/validation/rule"
	"go.laravel.com/web"

	"app/models"
)

type NewChirp struct {
	Message string `json:"message"`
}

func (NewChirp) Authorize(r *web.Request) error {
	return auth.Authenticated(r)
}

func (f *NewChirp) Rules() validation.Rules {
	return validation.For(f, rule.Field(&f.Message, rule.Required, rule.Max(255)))
}

type EditChirp struct {
	Message string `json:"message"`
}

func (EditChirp) Authorize(r *web.Request) error {
	chirp, err := model.FromRoute[models.Chirp](r, "chirp")
	if err != nil {
		return err
	}

	return auth.Authorize(r, models.UpdateChirp(&chirp))
}

func (f *EditChirp) Rules() validation.Rules {
	return validation.For(f, rule.Field(&f.Message, rule.Required, rule.Max(255)))
}

// FeedChirp is what the feed shows for each chirp, so other users' emails never reach the browser.
type FeedChirp struct {
	ID        int64     `json:"id"`
	Message   string    `json:"message"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
	Author    Author    `json:"author"`
}

type Author struct {
	ID   int64  `json:"id"`
	Name string `json:"name"`
}

func Index(r *web.Request) *web.Response {
	chirps, err := model.Query[models.Chirp]().
		With("user").
		OrderByDesc("created_at").
		OrderByDesc("id").
		Get(r)
	if err != nil {
		return web.Fail(err)
	}

	feed := make([]FeedChirp, len(chirps))
	for i, chirp := range chirps {
		feed[i] = newFeedChirp(chirp)
	}

	return inertia.Render("Chirps/Index", inertia.Props{"chirps": feed})
}

func Store(r *web.Request) *web.Response {
	form, err := r.Validate[NewChirp]()
	if err != nil {
		return web.Fail(err)
	}

	chirp := models.Chirp{Message: form.Message}
	if err := model.CreateRelated(r, r.User[models.User](), "chirps", &chirp); err != nil {
		return web.Fail(err)
	}

	return web.Redirect("/chirps")
}

func Update(r *web.Request) *web.Response {
	form, err := r.Validate[EditChirp]()
	if err != nil {
		return web.Fail(err)
	}

	chirp, err := model.FromRoute[models.Chirp](r, "chirp")
	if err != nil {
		return web.Fail(err)
	}

	if err := model.Update(r, &chirp, db.Values{"message": form.Message}); err != nil {
		return web.Fail(err)
	}

	return web.Redirect("/chirps")
}

func Destroy(r *web.Request) *web.Response {
	chirp, err := model.FromRoute[models.Chirp](r, "chirp")
	if err != nil {
		return web.Fail(err)
	}

	if err := auth.Authorize(r, models.DeleteChirp(&chirp)); err != nil {
		return web.Fail(err)
	}

	if err := model.Delete(r, &chirp); err != nil {
		return web.Fail(err)
	}

	return web.Redirect("/chirps")
}

func newFeedChirp(chirp models.Chirp) FeedChirp {
	return FeedChirp{
		ID:        chirp.ID,
		Message:   chirp.Message,
		CreatedAt: chirp.CreatedAt,
		UpdatedAt: chirp.UpdatedAt,
		Author:    Author{ID: chirp.User.ID, Name: chirp.User.Name},
	}
}
