package httpapi

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"article-service/internal/article"
)

type fakeStore struct {
	items []article.Article
}

func (f *fakeStore) Create(_ context.Context, a *article.Article) error {
	a.ID = 1
	a.CreatedAt = time.Now().UTC()
	return nil
}

func (f *fakeStore) List(_ context.Context, p article.ListParams) ([]article.Article, error) {
	n := p.Limit
	if n > len(f.items) {
		n = len(f.items)
	}
	return f.items[:n], nil
}

func do(h http.Handler, method, path, body string) *httptest.ResponseRecorder {
	req := httptest.NewRequest(method, path, strings.NewReader(body))
	rec := httptest.NewRecorder()
	h.ServeHTTP(rec, req)
	return rec
}

func TestCreateOK(t *testing.T) {
	h := New(&fakeStore{})
	rec := do(h, "POST", "/articles", `{"author_id":1,"title":"Halo","body":"Dunia"}`)
	if rec.Code != http.StatusCreated {
		t.Fatalf("status = %d, want 201; body = %s", rec.Code, rec.Body)
	}
}

func TestCreateValidation(t *testing.T) {
	h := New(&fakeStore{})
	rec := do(h, "POST", "/articles", `{"author_id":1,"title":"","body":"x"}`)
	if rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("status = %d, want 422", rec.Code)
	}
}

func TestListPagination(t *testing.T) {
	now := time.Now().UTC()
	h := New(&fakeStore{items: []article.Article{
		{ID: 3, CreatedAt: now},
		{ID: 2, CreatedAt: now.Add(-time.Minute)},
		{ID: 1, CreatedAt: now.Add(-2 * time.Minute)},
	}})

	rec := do(h, "GET", "/articles?limit=2", "")
	if rec.Code != http.StatusOK {
		t.Fatalf("status = %d, want 200", rec.Code)
	}
	var resp listResponse
	if err := json.Unmarshal(rec.Body.Bytes(), &resp); err != nil {
		t.Fatal(err)
	}
	if len(resp.Data) != 2 {
		t.Fatalf("len(data) = %d, want 2", len(resp.Data))
	}
	if resp.NextCursor == "" {
		t.Fatal("expected next_cursor because more rows exist")
	}
}

func TestListInvalidLimit(t *testing.T) {
	h := New(&fakeStore{})
	if rec := do(h, "GET", "/articles?limit=0", ""); rec.Code != http.StatusBadRequest {
		t.Fatalf("status = %d, want 400", rec.Code)
	}
}
