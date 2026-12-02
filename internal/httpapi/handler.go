// Package httpapi berisi handler HTTP. Setara controller di Rails.
package httpapi

import (
	"encoding/json"
	"log"
	"net/http"
	"strconv"
	"strings"

	"article-service/internal/article"
)

type Handler struct {
	store article.Store
}

// New membuat router. Setara config/routes.rb. Sejak Go 1.22, pola
// "METHOD /path" langsung didukung net/http tanpa library tambahan.
func New(store article.Store) http.Handler {
	h := &Handler{store: store}
	mux := http.NewServeMux()
	mux.HandleFunc("POST /articles", h.create)
	mux.HandleFunc("GET /articles", h.list)
	return mux
}

type createRequest struct {
	AuthorID int64  `json:"author_id"`
	Title    string `json:"title"`
	Body     string `json:"body"`
}

func (h *Handler) create(w http.ResponseWriter, r *http.Request) {
	r.Body = http.MaxBytesReader(w, r.Body, 1<<20) // batas 1 MB
	var req createRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid JSON body")
		return
	}
	if req.AuthorID <= 0 || strings.TrimSpace(req.Title) == "" || strings.TrimSpace(req.Body) == "" {
		writeError(w, http.StatusUnprocessableEntity, "author_id, title, and body are required")
		return
	}

	a := &article.Article{AuthorID: req.AuthorID, Title: req.Title, Body: req.Body}
	if err := h.store.Create(r.Context(), a); err != nil {
		log.Printf("create article: %v", err)
		writeError(w, http.StatusInternalServerError, "internal error")
		return
	}
	writeJSON(w, http.StatusCreated, a)
}

type listResponse struct {
	Data       []article.Article `json:"data"`
	NextCursor string            `json:"next_cursor,omitempty"`
}

func (h *Handler) list(w http.ResponseWriter, r *http.Request) {
	q := r.URL.Query()

	limit := 20
	if v := q.Get("limit"); v != "" {
		n, err := strconv.Atoi(v)
		if err != nil || n < 1 || n > 100 {
			writeError(w, http.StatusBadRequest, "limit must be between 1 and 100")
			return
		}
		limit = n
	}

	var cur *article.Cursor
	if v := q.Get("cursor"); v != "" {
		c, err := article.DecodeCursor(v)
		if err != nil {
			writeError(w, http.StatusBadRequest, "invalid cursor")
			return
		}
		cur = c
	}

	// Minta limit+1 baris: kalau ada sisa, berarti masih ada halaman berikutnya.
	items, err := h.store.List(r.Context(), article.ListParams{
		Query:  q.Get("query"),
		Author: q.Get("author"),
		Limit:  limit + 1,
		Cursor: cur,
	})
	if err != nil {
		log.Printf("list articles: %v", err)
		writeError(w, http.StatusInternalServerError, "internal error")
		return
	}

	resp := listResponse{}
	if len(items) > limit {
		items = items[:limit]
		last := items[limit-1]
		resp.NextCursor = article.Cursor{CreatedAt: last.CreatedAt, ID: last.ID}.Encode()
	}
	if items == nil {
		items = []article.Article{}
	}
	resp.Data = items
	writeJSON(w, http.StatusOK, resp)
}

func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	if err := json.NewEncoder(w).Encode(v); err != nil {
		log.Printf("write response: %v", err)
	}
}

func writeError(w http.ResponseWriter, status int, msg string) {
	writeJSON(w, status, map[string]string{"error": msg})
}
