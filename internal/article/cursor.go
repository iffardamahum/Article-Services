package article

import (
	"encoding/base64"
	"errors"
	"fmt"
	"strconv"
	"strings"
	"time"
)

// Cursor menandai posisi terakhir yang sudah dikirim. Dipakai untuk keyset
// pagination: "beri aku artikel yang lebih lama dari (created_at, id) ini".
// Beda dengan OFFSET, biayanya tetap kecil walau datanya 50 juta baris.
type Cursor struct {
	CreatedAt time.Time
	ID        int64
}

var ErrInvalidCursor = errors.New("invalid cursor")

// Encode mengubah cursor jadi string opaque untuk dikirim ke klien.
func (c Cursor) Encode() string {
	raw := fmt.Sprintf("%d:%d", c.CreatedAt.UnixMicro(), c.ID)
	return base64.URLEncoding.EncodeToString([]byte(raw))
}

// DecodeCursor kebalikan dari Encode.
func DecodeCursor(s string) (*Cursor, error) {
	b, err := base64.URLEncoding.DecodeString(s)
	if err != nil {
		return nil, ErrInvalidCursor
	}
	parts := strings.Split(string(b), ":")
	if len(parts) != 2 {
		return nil, ErrInvalidCursor
	}
	us, err1 := strconv.ParseInt(parts[0], 10, 64)
	id, err2 := strconv.ParseInt(parts[1], 10, 64)
	if err1 != nil || err2 != nil {
		return nil, ErrInvalidCursor
	}
	return &Cursor{CreatedAt: time.UnixMicro(us).UTC(), ID: id}, nil
}
