-- Baseline EXPLAIN (ANALYZE, BUFFERS) untuk 4 kasus soal, TANPA index tambahan.
-- Jalankan setelah seed. Keluarannya jadi bukti "sebelum" di laporan.
\pset pager off

\echo '=== Lingkungan ==='
SELECT version();
SHOW shared_buffers;
SHOW work_mem;
SHOW max_parallel_workers_per_gather;
SELECT (SELECT count(*) FROM articles) AS articles, (SELECT count(*) FROM authors) AS authors;
SELECT tablename, indexname FROM pg_indexes WHERE tablename IN ('articles', 'authors') ORDER BY 1, 2;

-- Nama author long tail diambil dari id 12345 (nama ini dipakai beberapa author).
SELECT name AS longtail FROM authors WHERE id = 12345 \gset
\echo 'Nama long tail:' :'longtail'
SELECT count(*) AS authors_with_that_name FROM authors WHERE name = :'longtail';

\echo
\echo '=== Kasus 1: list tanpa filter ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.id, a.author_id, au.name, a.title, a.body, a.created_at
FROM articles a JOIN authors au ON au.id = a.author_id
ORDER BY a.created_at DESC, a.id DESC LIMIT 21;

\echo
\echo '=== Kasus 2: author besar (syndication, 30% artikel) ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.id, a.author_id, au.name, a.title, a.body, a.created_at
FROM articles a JOIN authors au ON au.id = a.author_id
WHERE au.name = 'Kantor Berita Sindikasi'
ORDER BY a.created_at DESC, a.id DESC LIMIT 21;

\echo
\echo '=== Kasus 3: author long tail ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.id, a.author_id, au.name, a.title, a.body, a.created_at
FROM articles a JOIN authors au ON au.id = a.author_id
WHERE au.name = :'longtail'
ORDER BY a.created_at DESC, a.id DESC LIMIT 21;

\echo
\echo '=== Kasus 4: keyword search, kata langka (neutrino) ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.id, a.author_id, au.name, a.title, a.body, a.created_at
FROM articles a JOIN authors au ON au.id = a.author_id
WHERE to_tsvector('simple', a.title || ' ' || a.body) @@ plainto_tsquery('simple', 'neutrino')
ORDER BY a.created_at DESC, a.id DESC LIMIT 21;

\echo
\echo '=== Kasus 4b: keyword search, kata umum (government) ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.id, a.author_id, au.name, a.title, a.body, a.created_at
FROM articles a JOIN authors au ON au.id = a.author_id
WHERE to_tsvector('simple', a.title || ' ' || a.body) @@ plainto_tsquery('simple', 'government')
ORDER BY a.created_at DESC, a.id DESC LIMIT 21;
