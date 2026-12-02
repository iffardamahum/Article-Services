-- Dummy Data Seed with psql.
-- Safe to re-run: empty the table first.


\timing on
-- can be overridden with: psql -v n_articles=50000 -v n_authors=1000 ...
\if :{?n_articles}
\else
  \set n_articles 1000000
\endif
\if :{?n_authors}
\else
  \set n_authors 20000
\endif

TRUNCATE articles, authors RESTART IDENTITY CASCADE;

-- Mixed Text Maker. lang_mode: 0 = Indonesia, 1 = Inggris, 2 = mix.
CREATE FUNCTION pg_temp.gen_text(n_words int, lang_mode int) RETURNS text
LANGUAGE plpgsql VOLATILE AS $$
DECLARE
  id_words text[] := ARRAY[
    'pemerintah','kebijakan','ekonomi','masyarakat','pendidikan','kesehatan','teknologi','industri',
    'perusahaan','investasi','pasar','harga','energi','lingkungan','transportasi','pertanian',
    'perdagangan','keuangan','bank','digital','data','sistem','layanan','program','pembangunan',
    'daerah','nasional','global','regional','kota','desa','sekolah','universitas','penelitian',
    'inovasi','startup','produk','konsumen','produksi','distribusi','logistik','pelabuhan','jalan',
    'listrik','air','cuaca','banjir','gempa','hutan','laut','pantai','wisata','budaya','seni',
    'musik','film','olahraga','sepak','bola','pemain','pelatih','turnamen','juara','pertandingan',
    'hukum','pengadilan','pemilu','partai','presiden','menteri','anggaran','pajak','subsidi',
    'inflasi','rupiah','saham','obligasi','ekspor','impor','tenaga','kerja','upah','pengusaha',
    'pekerja','petani','nelayan','guru','dokter','rumah','sakit','vaksin','obat','pasien',
    'jaringan','internet','aplikasi','keamanan','privasi','kecerdasan','buatan','robot','mobil',
    'kereta','pesawat','bandara','stasiun','jembatan','gedung','properti','tanah','sawah','panen'
  ];
  en_words text[] := ARRAY[
    'government','policy','economy','society','education','health','technology','industry',
    'company','investment','market','price','energy','environment','transport','agriculture',
    'trade','finance','bank','digital','data','system','service','program','development',
    'region','national','global','local','city','village','school','university','research',
    'innovation','startup','product','consumer','production','distribution','logistics','port','road',
    'electricity','water','weather','flood','earthquake','forest','ocean','beach','tourism','culture',
    'art','music','film','sport','football','player','coach','tournament','champion','match',
    'law','court','election','party','president','minister','budget','tax','subsidy',
    'inflation','currency','stock','bond','export','import','labor','workforce','wage','employer',
    'worker','farmer','fisher','teacher','doctor','hospital','vaccine','medicine','patient',
    'network','internet','application','security','privacy','intelligence','artificial','robot','car',
    'train','airplane','airport','station','bridge','building','property','land','harvest','climate'
  ];
  rare_words text[] := ARRAY['kriptografi','neutrino','bioluminesensi','cryptography'];
  result text;
BEGIN
  SELECT string_agg(
           CASE
             WHEN lang_mode = 0 THEN id_words[1 + floor(random() * cardinality(id_words))::int]
             WHEN lang_mode = 1 THEN en_words[1 + floor(random() * cardinality(en_words))::int]
             WHEN random() < 0.5 THEN id_words[1 + floor(random() * cardinality(id_words))::int]
             ELSE en_words[1 + floor(random() * cardinality(en_words))::int]
           END, ' ')
    INTO result
    FROM generate_series(1, n_words);

  IF random() < 0.002 THEN
    result := result || ' ' || rare_words[1 + floor(random() * cardinality(rare_words))::int];
  END IF;
  RETURN result;
END $$;

-- Authors.
WITH pool AS (
  SELECT ARRAY['Budi','Siti','Agus','Dewi','Eko','Rina','Andi','Sri','Joko','Wati',
               'Rizky','Putri','Dimas','Ayu','Fajar','Intan','Bayu','Maya','Hendra','Lestari',
               'John','Mary','David','Sarah','Michael','Emma','James','Olivia','Daniel','Sophia',
               'Adi','Nina','Rudi','Tika','Yoga','Citra','Galih','Fitri','Bagus','Lina'] AS fn,
         ARRAY['Santoso','Wijaya','Saputra','Hidayat','Pratama','Kusuma','Nugroho','Setiawan','Lestari','Wibowo',
               'Rahayu','Susanto','Firmansyah','Hartono','Purnomo','Utami','Siregar','Nasution','Simanjuntak','Hutapea',
               'Smith','Johnson','Brown','Taylor','Miller','Davis','Wilson','Clark','Lewis','Walker',
               'Yusuf','Halim','Tan','Lim','Gunawan','Kurniawan','Permana','Ramadhan','Maulana','Anggraini'] AS ln
)
INSERT INTO authors (id, name)
SELECT g,
       CASE WHEN g = 1 THEN 'Kantor Berita Sindikasi'
            ELSE fn[1 + floor(random() * cardinality(fn))::int] || ' ' ||
                 ln[1 + floor(random() * cardinality(ln))::int]
       END
  FROM pool, generate_series(1, :n_authors) AS g;


UPDATE authors SET name = 'Budi Santoso' WHERE id IN (2, 15000);

SELECT setval(pg_get_serial_sequence('authors', 'id'), :n_authors);

-- Articles.
--   30%  -> author 1 (syndication)
--    7%  -> 200 author menengah (id 2..201), ~350 artikel tambahan per author
--   63%  -> merata ke semua author lain (rata-rata ~31 artikel per author)
INSERT INTO articles (id, author_id, title, body, created_at)
SELECT s.g,
       CASE WHEN s.r1 < 0.30 THEN 1
            WHEN s.r1 < 0.37 THEN 2 + floor(random() * 200)::int
            ELSE 2 + floor(random() * (:n_authors - 1))::int
       END,
       pg_temp.gen_text(4 + (s.g % 6),  s.lang_mode),
       pg_temp.gen_text(25 + (s.g % 26), s.lang_mode),
       now() - (:n_articles - s.g) * interval '157 seconds'
  FROM (
    SELECT x.g, x.r1,
           CASE WHEN x.r2 < 0.45 THEN 0 WHEN x.r2 < 0.85 THEN 1 ELSE 2 END AS lang_mode
      FROM (SELECT g, random() AS r1, random() AS r2
              FROM generate_series(1, :n_articles) AS g) x
  ) s;

SELECT setval(pg_get_serial_sequence('articles', 'id'), :n_articles);


ANALYZE authors;
ANALYZE articles;


\echo
\echo '== Ringkasan seed =='
SELECT count(*) AS total_articles FROM articles;
SELECT count(*) AS total_authors  FROM authors;
SELECT author_id, count(*) AS n_articles,
       round(100.0 * count(*) / :n_articles, 1) AS pct
  FROM articles GROUP BY author_id ORDER BY n_articles DESC LIMIT 3;
SELECT count(*) FILTER (WHERE n < 100)  AS authors_under_100,
       count(*) FILTER (WHERE n >= 100) AS authors_100_or_more
  FROM (SELECT author_id, count(*) AS n FROM articles GROUP BY author_id) t;
SELECT name, count(*) AS authors_with_this_name
  FROM authors GROUP BY name ORDER BY authors_with_this_name DESC LIMIT 3;
SELECT pg_size_pretty(pg_total_relation_size('articles')) AS articles_size;
