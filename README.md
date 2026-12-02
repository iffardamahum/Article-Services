# article-service

article service built with Go and PostgreSQL

## Running (Windows 11, PowerShell)

```powershell
docker compose up -d          # run PostgreSQL
go mod tidy                   # dependency (driver pgx)
# migrate (golang-migrate)
go run ./cmd/server           # server at http://localhost:8080
go test ./...                 # run test
```

## Endpoint

- `POST /articles` body JSON: `{"author_id":1,"title":"...","body":"..."}`
- `GET /articles?query=kata&author=nama&limit=20&cursor=...`
