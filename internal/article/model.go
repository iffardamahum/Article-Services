// Package article berisi tipe data dan akses database untuk artikel.
// Anggap ini gabungan "model" + "repository" di Rails, tanpa ORM.
package article

import "time"

// Article = satu baris artikel. Tag `json:"..."` menentukan nama field di JSON
// (mirip as_json / serializer di Rails).
type Article struct {
	ID        int64     `json:"id"`
	AuthorID  int64     `json:"author_id"`
	Author    string    `json:"author"`
	Title     string    `json:"title"`
	Body      string    `json:"body"`
	CreatedAt time.Time `json:"created_at"`
}

// ListParams = parameter untuk GET /articles.
type ListParams struct {
	Query  string  // kata kunci di judul + isi (kosong = tanpa filter)
	Author string  // nama author (kosong = tanpa filter)
	Limit  int     // jumlah baris maksimum
	Cursor *Cursor // posisi terakhir dari halaman sebelumnya (nil = halaman pertama)
}
