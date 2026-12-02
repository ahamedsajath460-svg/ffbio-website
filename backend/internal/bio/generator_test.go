package bio

import "testing"

var (
	red  = RGB{255, 0, 0}
	blue = RGB{0, 0, 255}
	grn  = RGB{0, 255, 0}
)

func TestGenerateGolden(t *testing.T) {
	cases := []struct {
		name string
		o    Options
		want string
	}{
		{"two chars gradient", Options{Text: "AB", Colors: []RGB{red, blue}, Segment: 1}, "[FF0000]A[0000FF]B"},
		{"three chars midpoint", Options{Text: "ABC", Colors: []RGB{red, blue}, Segment: 1}, "[FF0000]A[800080]B[0000FF]C"},
		{"cycle", Options{Text: "ABCD", Colors: []RGB{red, grn}, Mode: ModeCycle, Segment: 2}, "[FF0000]AB[00FF00]CD"},
		{"single colour dedupes tags", Options{Text: "AB", Colors: []RGB{red}, Segment: 1}, "[FF0000]AB"},
		{"bold italic prefix", Options{Text: "A", Colors: []RGB{red}, Segment: 1, Bold: true, Italic: true}, "[b][i][FF0000]A"},
		{"spaces untagged", Options{Text: "A B", Colors: []RGB{red, blue}, Segment: 1}, "[FF0000]A [0000FF]B"},
		{"no colours", Options{Text: "Hi"}, "Hi"},
	}
	for _, c := range cases {
		if got := Generate(c.o); got != c.want {
			t.Errorf("%s: got %q want %q", c.name, got, c.want)
		}
	}
}

func TestFit(t *testing.T) {
	o := Options{Text: "Hello World!", Colors: []RGB{red, blue}}
	r := Fit(o, 100)
	if !r.Fits || r.Length > 100 || r.Segment < 1 {
		t.Fatalf("expected a fitting result, got %+v", r)
	}
	if r2 := Fit(o, 10); r2.Fits {
		t.Fatalf("12 chars cannot fit in 10, got %+v", r2)
	}
}

func TestParseHex(t *testing.T) {
	if c, err := ParseHex("#ff8800"); err != nil || c != (RGB{255, 136, 0}) {
		t.Fatalf("bad parse: %v %v", c, err)
	}
	for _, bad := range []string{"", "#12345", "GGGGGG", "+12345", "#1234567"} {
		if _, err := ParseHex(bad); err == nil {
			t.Errorf("expected error for %q", bad)
		}
	}
}
