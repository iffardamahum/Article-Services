package article

import (
	"context"
	"database/sql"
	"fmt"
	"strings"
)

// PostgresStore = implementasi Store memakai SQL mentah (tanpa ORM).
type PostgresStore struct {
	db *sql.DB
}

func NewPostgresStore(db *sql.DB) *PostgresStore {
	return &PostgresStore{db: db}
}

// Create menyimpan artikel baru. RETURNING mengambil id dan created_at
// yang dibuat database (di Rails ini otomatis oleh ActiveRecord).
func (s *PostgresStore) Create(ctx context.Context, a *Article) error {
	return s.db.QueryRowContext(ctx,
		`INSERT INTO articles (author_id, title, body)
		 VALUES ($1, $2, $3)
		 RETURNING id, created_at`,
		a.AuthorID, a.Title, a.Body,
	).Scan(&a.ID, &a.CreatedAt)
}

// List versi awal. Nilai dari user SELALU lewat placeholder ($1, $2, ...),
// bukan digabung ke string SQL, jadi aman dari SQL injection.
//
// TODO (diputuskan setelah ada data seed dan EXPLAIN):
//   - config full-text search ('simple' dipakai sementara; konten campur ID/EN)
//   - index untuk urutan terbaru, filter author, dan GIN untuk search
//   - cara menangani nama author yang tidak unik (sekarang: cocok semua author
//     dengan nama persis itu)
func (s *PostgresStore) List(ctx context.Context, p ListParams) ([]Article, error) {
	var (
		where []string
		args  []any
	)
	// arg menambah nilai ke args dan mengembalikan placeholder-nya ($1, $2, ...).
	arg := func(v any) string {
		args = append(args, v)
		return fmt.Sprintf("$%d", len(args))
	}

	if p.Query != "" {
		where = append(where,
			"to_tsvector('simple', a.title || ' ' || a.body) @@ plainto_tsquery('simple', "+arg(p.Query)+")")
	}
	if p.Author != "" {
		where = append(where, "au.name = "+arg(p.Author))
	}
	if p.Cursor != nil {
		where = append(where,
			"(a.created_at, a.id) < ("+arg(p.Cursor.CreatedAt)+", "+arg(p.Cursor.ID)+")")
	}

	q := `SELECT a.id, a.author_id, au.name, a.title, a.body, a.created_at
	      FROM articles a
	      JOIN authors au ON au.id = a.author_id`
	if len(where) > 0 {
		q += " WHERE " + strings.Join(where, " AND ")
	}
	q += " ORDER BY a.created_at DESC, a.id DESC LIMIT " + arg(p.Limit)

	rows, err := s.db.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	var out []Article
	for rows.Next() {
		var a Article
		if err := rows.Scan(&a.ID, &a.AuthorID, &a.Author, &a.Title, &a.Body, &a.CreatedAt); err != nil {
			return nil, err
		}
		out = append(out, a)
	}
	return out, rows.Err()
}
