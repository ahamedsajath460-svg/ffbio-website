-- Run after seeding:  docker compose exec postgres psql -U ffbio -d ffbio -f /dev/stdin < docs/perf.sql
-- Each plan should use an index (Index Scan / Bitmap Index Scan), never a Seq Scan on bios for the
-- paginated and category queries.

-- 1) First page
EXPLAIN (ANALYZE, BUFFERS) SELECT b.id, b.code FROM bios b WHERE b.id > 0 ORDER BY b.id LIMIT 31;

-- 2) Deep page (keyset: same cost as page 1; OFFSET 100000 would not be)
EXPLAIN (ANALYZE, BUFFERS) SELECT b.id, b.code FROM bios b WHERE b.id > 100000 ORDER BY b.id LIMIT 31;

-- 3) Category page
EXPLAIN (ANALYZE, BUFFERS) SELECT b.id, b.code FROM bios b WHERE b.id > 50000 AND b.category_id = 3 ORDER BY b.id LIMIT 31;

-- 4) Substring search (uses the pg_trgm GIN index for 3+ character terms)
EXPLAIN (ANALYZE, BUFFERS) SELECT b.id, b.code FROM bios b WHERE b.id > 0 AND b.plain ILIKE '%king%' ORDER BY b.id LIMIT 31;

-- 5) Table and index sizes
SELECT relname, pg_size_pretty(pg_total_relation_size(oid)) AS total FROM pg_class
WHERE relname IN ('bios', 'bios_category_id_idx', 'bios_plain_trgm_idx', 'bios_pkey');
