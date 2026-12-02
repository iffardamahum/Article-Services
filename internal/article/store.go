package article

import "context"

// Store adalah "kontrak" akses data. Di Go, interface cukup dideklarasikan
// berdasarkan method-nya (tidak perlu `implements`). Dengan ini handler bisa
// dites memakai fake store tanpa database sungguhan.
type Store interface {
	Create(ctx context.Context, a *Article) error
	List(ctx context.Context, p ListParams) ([]Article, error)
}
