// Command export writes the bio library as static JSON files so the app can be
// hosted on GitHub Pages with no API or database:
//
//	go run ./cmd/export -out ../frontend/web/data
//
// Output: meta.json plus s0.json, s1.json, ... each holding `-shard` bios in id order.
// IDs are 1..N in the same order the seed command inserts rows.
package main

import (
	"encoding/json"
	"flag"
	"fmt"
	"log"
	"os"
	"path/filepath"

	"github.com/example/ffbio/internal/seed"
)

type item struct {
	ID       int    `json:"id"`
	Category string `json:"category"`
	Code     string `json:"code"`
	Plain    string `json:"plain"`
	Length   int    `json:"length"`
}

func main() {
	n := flag.Int("n", 120000, "number of bios")
	maxLen := flag.Int("maxlen", 100, "max bio length")
	shard := flag.Int("shard", 1000, "bios per file")
	out := flag.String("out", "data", "output directory")
	flag.Parse()

	data, err := seed.Load()
	if err != nil {
		log.Fatal(err)
	}
	records, err := seed.Build(data, *n, *maxLen)
	if err != nil {
		log.Fatal(err)
	}
	if err := os.MkdirAll(*out, 0o755); err != nil {
		log.Fatal(err)
	}

	counts := map[string]int{}
	shards := 0
	for start := 0; start < len(records); start += *shard {
		end := start + *shard
		if end > len(records) {
			end = len(records)
		}
		items := make([]item, 0, end-start)
		for i := start; i < end; i++ {
			r := records[i]
			counts[r.CategorySlug]++
			items = append(items, item{ID: i + 1, Category: r.CategorySlug, Code: r.Code, Plain: r.Plain, Length: r.Length})
		}
		writeJSON(filepath.Join(*out, fmt.Sprintf("s%d.json", shards)), items)
		shards++
	}

	type cat struct {
		Slug  string `json:"slug"`
		Name  string `json:"name"`
		Count int    `json:"count"`
	}
	cats := []cat{}
	for _, c := range data.Categories {
		cats = append(cats, cat{c.Slug, c.Name, counts[c.Slug]})
	}
	writeJSON(filepath.Join(*out, "meta.json"), map[string]any{
		"bioMaxLen": *maxLen, "total": len(records), "shardSize": *shard, "shards": shards, "categories": cats,
	})
	fmt.Printf("wrote %d bios in %d files to %s\n", len(records), shards, *out)
}

func writeJSON(path string, v any) {
	b, err := json.Marshal(v)
	if err != nil {
		log.Fatal(err)
	}
	if err := os.WriteFile(path, b, 0o644); err != nil {
		log.Fatal(err)
	}
}
