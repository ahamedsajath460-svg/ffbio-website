// Command seed creates the schema and bulk-loads bio codes with COPY.
//
//	seed -n 120000          # load (no-op if data exists)
//	seed -n 120000 -reset   # truncate and reload
package main

import (
	"context"
	"flag"
	"fmt"
	"log"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/example/ffbio/internal/cache"
	"github.com/example/ffbio/internal/config"
	"github.com/example/ffbio/internal/seed"
	"github.com/example/ffbio/migrations"
)

func main() {
	n := flag.Int("n", 120000, "number of bios to load")
	reset := flag.Bool("reset", false, "truncate existing bios first")
	flag.Parse()

	cfg, err := config.Load()
	if err != nil {
		log.Fatal(err)
	}
	ctx := context.Background()
	pool, err := pgxpool.New(ctx, cfg.DatabaseURL)
	if err != nil {
		log.Fatal(err)
	}
	defer pool.Close()
	if err := migrations.Apply(ctx, pool); err != nil {
		log.Fatal(err)
	}

	var existing int64
	if err := pool.QueryRow(ctx, `SELECT count(*) FROM bios`).Scan(&existing); err != nil {
		log.Fatal(err)
	}
	if existing > 0 && !*reset {
		fmt.Printf("bios already contains %d rows; use -reset to reload\n", existing)
		return
	}

	data, err := seed.Load()
	if err != nil {
		log.Fatal(err)
	}
	start := time.Now()
	records, err := seed.Build(data, *n, cfg.BioMaxLen)
	if err != nil {
		log.Fatal(err)
	}
	fmt.Printf("built %d unique records (from %d possible templates) in %s\n", len(records), data.Combinations(), time.Since(start).Round(time.Millisecond))

	catIDs := map[string]int16{}
	for _, c := range data.Categories {
		var id int16
		err := pool.QueryRow(ctx, `
			INSERT INTO categories (slug, name) VALUES ($1, $2)
			ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name RETURNING id`, c.Slug, c.Name).Scan(&id)
		if err != nil {
			log.Fatal(err)
		}
		catIDs[c.Slug] = id
	}

	tx, err := pool.Begin(ctx)
	if err != nil {
		log.Fatal(err)
	}
	defer tx.Rollback(ctx)
	if *reset {
		if _, err := tx.Exec(ctx, `TRUNCATE bios RESTART IDENTITY`); err != nil {
			log.Fatal(err)
		}
	}
	start = time.Now()
	copied, err := tx.CopyFrom(ctx, pgx.Identifier{"bios"},
		[]string{"category_id", "code", "plain", "length"},
		pgx.CopyFromSlice(len(records), func(i int) ([]any, error) {
			r := records[i]
			return []any{catIDs[r.CategorySlug], r.Code, r.Plain, int16(r.Length)}, nil
		}))
	if err != nil {
		log.Fatal(err)
	}
	if err := tx.Commit(ctx); err != nil {
		log.Fatal(err)
	}
	fmt.Printf("copied %d rows in %s\n", copied, time.Since(start).Round(time.Millisecond))

	if _, err := pool.Exec(ctx, `ANALYZE bios`); err != nil {
		log.Fatal(err)
	}
	flushCache(ctx, cfg)
	fmt.Println("done")
}

// flushCache drops stale cached pages (best effort: Redis may be unreachable from this host).
func flushCache(ctx context.Context, cfg config.Config) {
	rdb, err := cache.Connect(cfg.RedisURL, cfg.RedisAddr, cfg.RedisPassword)
	if err != nil {
		fmt.Println("cache flush skipped:", err)
		return
	}
	if rdb == nil {
		return // Redis not configured
	}
	defer rdb.Close()
	iter := rdb.Scan(ctx, 0, "ffbio:v1:*", 500).Iterator()
	var keys []string
	for iter.Next(ctx) {
		keys = append(keys, iter.Val())
	}
	if err := iter.Err(); err != nil {
		fmt.Println("cache flush skipped:", err)
		return
	}
	if len(keys) > 0 {
		if err := rdb.Del(ctx, keys...).Err(); err != nil {
			fmt.Println("cache flush failed:", err)
		}
	}
}
