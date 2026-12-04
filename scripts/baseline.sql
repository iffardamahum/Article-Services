\pset pager off

\echo '=== Lingkungan ==='
SELECT version();
SHOW shared_buffers;
SHOW work_mem;
SHOW max_parallel_workers_per_gather;
SELECT (SELECT count(*) FROM articles) AS articles, (SELECT count(*) FROM authors) AS authors;
SELECT tablename, indexname FROM pg_indexes WHERE tablename IN ('articles', 'authors') ORDER BY 1, 2;


SELECT name AS longtail FROM authors WHERE id = 12345 \gset
\echo 'Nama long tail:' :'longtail'
SELECT count(*) AS authors_with_that_name FROM authors WHERE name = :'longtail';

\echo
\echo '=== Case 1: list tanpa filter ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.id, a.author_id, au.name, a.title, a.body, a.created_at
FROM articles a JOIN authors au ON au.id = a.author_id
ORDER BY a.created_at DESC, a.id DESC LIMIT 21;

\echo
\echo '=== Case 2: author besar (syndication, 30% articles) ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.id, a.author_id, au.name, a.title, a.body, a.created_at
FROM articles a JOIN authors au ON au.id = a.author_id
WHERE au.name = 'Kantor Berita Sindikasi'
ORDER BY a.created_at DESC, a.id DESC LIMIT 21;

\echo
\echo '=== Case 3: author long tail ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.id, a.author_id, au.name, a.title, a.body, a.created_at
FROM articles a JOIN authors au ON au.id = a.author_id
WHERE au.name = :'longtail'
ORDER BY a.created_at DESC, a.id DESC LIMIT 21;

\echo
\echo '=== Case 4: keyword search ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.id, a.author_id, au.name, a.title, a.body, a.created_at
FROM articles a JOIN authors au ON au.id = a.author_id
WHERE to_tsvector('simple', a.title || ' ' || a.body) @@ plainto_tsquery('simple', 'neutrino')
ORDER BY a.created_at DESC, a.id DESC LIMIT 21;

\echo
\echo '=== Case 4b: keyword search, kata umum (government) ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.id, a.author_id, au.name, a.title, a.body, a.created_at
FROM articles a JOIN authors au ON au.id = a.author_id
WHERE to_tsvector('simple', a.title || ' ' || a.body) @@ plainto_tsquery('simple', 'government')
ORDER BY a.created_at DESC, a.id DESC LIMIT 21;
