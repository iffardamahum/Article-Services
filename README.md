# Get Started

Article Service built with GO and PostgreSQL

---

## 1. Architecture & Key Technical Highlights
- **Stack:** Go 1.25+ (`database/sql` with `pgx` driver), PostgreSQL 16 (Docker). **No ORM**—pure, high-performance raw SQL.
- **Keyset Pagination:** Uses cursor-based pagination on `(created_at DESC, id DESC)` instead of `OFFSET`, ensuring O(1) query performance even at scale (no pagination degradation).
- **Full-Text Search (FTS):** Uses PostgreSQL's built-in `tsvector` with a GIN index (`idx_articles_fts`) and the 'simple' dictionary to support mixed-language (English/Indonesian) content without aggressive stemmer corruption.
- **Author Filtering:** Handles non-unique author names cleanly by joining `authors` and returning all matching records safely.

---

## 2. Quick Setup & Execution (Bash / Unix Shell)

### Prerequisites
- Docker & Docker Compose
- Go 1.25+

### Step 1: Start PostgreSQL
```bash
docker compose up -d
```

### Step 2: Install Dependencies & Run Migrations
```bash
go mod tidy
```

### Step 3: Seed Test Data & Apply Indexes (For Benchmarking)
Apply the SQL scripts located in `scripts/`:

l. Seed 1.000.0000 Articles
```bash
docker compose cp scripts/seed.sql db:/tmp/seed.sql
docker compose exec db psql -U app -d articles -f /tmp/seed.sql
```
2. Apply Indexes
```bash
docker compose cp scripts/indexes.sql db:/tmp/indexes.sql
docker compose exec db psql -U app -d articles -f /tmp/indexes.sql
```

### Step 4: Run the Server
```bash
go run ./cmd/server
```
*The server will start at `http://localhost:8080`.*

---

## 3. Running Tests
To run the full unit and integration test suite:
```bash
go test -v ./...
```

---

## 4. API Endpoints Reference

### 1. Create Article
- **POST** `/articles`
- **Request Body (JSON):**
  ```json
  {
    "author_id": 1,
    "title": "Introduction to Go and PostgreSQL",
    "body": "Building scalable microservices with clean raw SQL..."
  }
  ```
- **Response:** `201 Created` with generated `id` and `created_at`.

### 2. List Articles (with Search, Filter, & Cursors)
- **GET** `/articles?query=golang&author=John&limit=20&cursor=...`
- **Query Parameters:**
  - `query`: Keyword search across title and body (leveraging GIN index).
  - `author`: Filter by author name.
  - `limit`: Number of items per page (1–100, default 20).
  - `cursor`: Opaque base64 cursor token returned in `next_cursor` from the previous response.
- **Response Structure (`200 OK`):**
  ```json
  {
    "data": [
      {
        "id": 105,
        "author_id": 1,
        "author": "John",
        "title": "Introduction to Go and PostgreSQL",
        "body": "...",
        "created_at": "2026-03-04T10:00:00Z"
      }
    ],
    "next_cursor": "MTcxNDgxMjAwMDowMDAxMDU="
  }
  ```

---

## 5. Performance Benchmarks & Design Verification
For detailed performance metrics before and after indexing (including EXPLAIN ANALYZE outputs showing drops from 18,000ms down to ~4ms for search queries), please check:
- `docs/DESIGN.md` (Comprehensive breakdown of design trade-offs and index decisions)
- `docs/after_all_indexes.txt` (Optimized query plans)
