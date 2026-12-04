package seed

import "testing"

// The README promises 120,000 unique, length-valid bios from data.json.
func TestBuild120k(t *testing.T) {
	d, err := Load()
	if err != nil {
		t.Fatal(err)
	}
	if d.Combinations() == 0 {
		t.Skip("no phrases in data.json")
	}
	recs, err := Build(d, 120000, 100)
	if err != nil {
		t.Fatal(err)
	}
	seen := map[string]struct{}{}
	for _, r := range recs {
		if r.Length > 100 {
			t.Fatalf("record too long: %d", r.Length)
		}
		seen[r.Code] = struct{}{}
	}
	if len(recs) != 120000 || len(seen) != 120000 {
		t.Fatalf("got %d records, %d unique", len(recs), len(seen))
	}
	var bytes int
	for _, r := range recs {
		bytes += len(r.Code) + len(r.Plain)
	}
	t.Logf("combinations=%d, raw text=%.1f MB", d.Combinations(), float64(bytes)/1e6)
}
