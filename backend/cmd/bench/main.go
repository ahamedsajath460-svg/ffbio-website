// Command bench is a dependency-free HTTP load tester for the bio API.
//
//	bench -base http://localhost:8080 -c 50 -d 30s
//
// Start the API with RATE_LIMIT_PER_MIN=0 first, otherwise you measure the limiter.
package main

import (
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"math/rand"
	"net/http"
	"net/url"
	"os"
	"sort"
	"sync"
	"time"
)

type sample struct {
	kind string
	d    time.Duration
	ok   bool
}

func main() {
	base := flag.String("base", "http://localhost:8080", "API base URL")
	conc := flag.Int("c", 50, "concurrent workers")
	dur := flag.Duration("d", 20*time.Second, "test duration")
	flag.Parse()

	client := &http.Client{
		Timeout:   10 * time.Second,
		Transport: &http.Transport{MaxIdleConns: *conc, MaxIdleConnsPerHost: *conc},
	}
	var meta struct {
		Total      int64 `json:"total"`
		Categories []struct {
			Slug string `json:"slug"`
		} `json:"categories"`
	}
	resp, err := client.Get(*base + "/api/v1/meta")
	if err != nil {
		fmt.Fprintln(os.Stderr, "cannot reach API:", err)
		os.Exit(1)
	}
	if err := json.NewDecoder(resp.Body).Decode(&meta); err != nil || meta.Total == 0 {
		fmt.Fprintln(os.Stderr, "meta failed or database is empty (run the seed first)")
		os.Exit(1)
	}
	resp.Body.Close()
	fmt.Printf("target: %d bios, %d workers, %s\n", meta.Total, *conc, *dur)

	terms := []string{"king", "love", "pro", "star", "heart", "a", "xy", "dark", "squad", "no"}
	pick := func(r *rand.Rand) (string, string) {
		switch r.Intn(5) {
		case 0:
			return "meta", "/api/v1/meta"
		case 1:
			return "first-page", "/api/v1/bios?limit=30"
		case 2:
			return "deep-page", fmt.Sprintf("/api/v1/bios?limit=30&cursor=%d", r.Int63n(meta.Total))
		case 3:
			c := meta.Categories[r.Intn(len(meta.Categories))].Slug
			return "category", fmt.Sprintf("/api/v1/bios?limit=30&category=%s&cursor=%d", c, r.Int63n(meta.Total))
		default:
			return "search", "/api/v1/bios?limit=30&q=" + url.QueryEscape(terms[r.Intn(len(terms))])
		}
	}

	var mu sync.Mutex
	var all []sample
	deadline := time.Now().Add(*dur)
	var wg sync.WaitGroup
	for w := 0; w < *conc; w++ {
		wg.Add(1)
		go func(seed int64) {
			defer wg.Done()
			r := rand.New(rand.NewSource(seed))
			var local []sample
			for time.Now().Before(deadline) {
				kind, path := pick(r)
				t0 := time.Now()
				resp, err := client.Get(*base + path)
				ok := err == nil
				if ok {
					_, _ = io.Copy(io.Discard, resp.Body)
					resp.Body.Close()
					ok = resp.StatusCode == http.StatusOK
				}
				local = append(local, sample{kind, time.Since(t0), ok})
			}
			mu.Lock()
			all = append(all, local...)
			mu.Unlock()
		}(int64(w) + time.Now().UnixNano())
	}
	wg.Wait()

	report("ALL", all, *dur)
	byKind := map[string][]sample{}
	for _, s := range all {
		byKind[s.kind] = append(byKind[s.kind], s)
	}
	kinds := make([]string, 0, len(byKind))
	for k := range byKind {
		kinds = append(kinds, k)
	}
	sort.Strings(kinds)
	for _, k := range kinds {
		report(k, byKind[k], *dur)
	}
}

func report(name string, s []sample, dur time.Duration) {
	if len(s) == 0 {
		return
	}
	ds := make([]time.Duration, 0, len(s))
	errs := 0
	for _, x := range s {
		if !x.ok {
			errs++
		}
		ds = append(ds, x.d)
	}
	sort.Slice(ds, func(i, j int) bool { return ds[i] < ds[j] })
	p := func(q float64) time.Duration { return ds[int(float64(len(ds)-1)*q)].Round(10 * time.Microsecond) }
	fmt.Printf("%-11s n=%-7d rps=%-8.0f p50=%-9s p95=%-9s p99=%-9s max=%-9s errors=%d\n",
		name, len(s), float64(len(s))/dur.Seconds(), p(.50), p(.95), p(.99), ds[len(ds)-1].Round(10*time.Microsecond), errs)
}
