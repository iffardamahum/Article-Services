package article

import (
	"testing"
	"time"
)

func TestCursorRoundTrip(t *testing.T) {
	in := Cursor{CreatedAt: time.Date(2026, 12, 2, 9, 0, 0, 123456000, time.UTC), ID: 42}
	out, err := DecodeCursor(in.Encode())
	if err != nil {
		t.Fatalf("decode: %v", err)
	}
	if !out.CreatedAt.Equal(in.CreatedAt) || out.ID != in.ID {
		t.Fatalf("got %+v, want %+v", out, in)
	}
}

func TestDecodeCursorInvalid(t *testing.T) {
	for _, s := range []string{"%%%", "bm90YXBhaXI=", ""} {
		if _, err := DecodeCursor(s); err == nil {
			t.Errorf("expected error for %q", s)
		}
	}
}
