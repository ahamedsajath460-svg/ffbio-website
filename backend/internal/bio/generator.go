// Package bio contains the colour-code generator and the shared data types.
//
// Output format: "[RRGGBB]" colour tags followed by text, optionally preceded
// by "[b]" (bold) / "[i]" (italic). Consecutive segments with an identical
// colour share one tag, and whitespace-only segments never get a tag, which
// keeps the code short (the in-game bio has a hard character limit).
//
// The Flutter client contains a port of this exact algorithm
// (frontend/lib/core/bio_generator.dart) so the live preview works offline;
// both are covered by the same golden vectors.
package bio

import (
	"errors"
	"fmt"
	"math"
	"strconv"
	"strings"
	"unicode"
	"unicode/utf8"
)

type RGB struct{ R, G, B uint8 }

func ParseHex(s string) (RGB, error) {
	s = strings.TrimPrefix(strings.TrimSpace(s), "#")
	if len(s) != 6 {
		return RGB{}, errors.New("colour must be 6 hex digits, e.g. #FF8800")
	}
	v, err := strconv.ParseUint(s, 16, 32)
	if err != nil {
		return RGB{}, errors.New("colour contains non-hex characters")
	}
	return RGB{uint8(v >> 16), uint8(v >> 8), uint8(v)}, nil
}

func (c RGB) Hex() string { return fmt.Sprintf("%02X%02X%02X", c.R, c.G, c.B) }

type Mode string

const (
	ModeGradient Mode = "gradient" // smooth interpolation across all stops
	ModeCycle    Mode = "cycle"    // stops repeat segment by segment (multicolour)
)

type Options struct {
	Text    string
	Colors  []RGB
	Mode    Mode
	Segment int // characters per colour step; <=0 is treated as 1
	Bold    bool
	Italic  bool
}

type Result struct {
	Code    string `json:"code"`
	Segment int    `json:"segment"`
	Length  int    `json:"length"`
	Fits    bool   `json:"fits"`
}

// Len counts characters (runes), which is what the game counts.
func Len(s string) int { return utf8.RuneCountInString(s) }

// Generate builds the code for a fixed segment size.
func Generate(o Options) string {
	if o.Segment < 1 {
		o.Segment = 1
	}
	var b strings.Builder
	if o.Bold {
		b.WriteString("[b]")
	}
	if o.Italic {
		b.WriteString("[i]")
	}
	if len(o.Colors) == 0 {
		b.WriteString(o.Text)
		return b.String()
	}
	runes := []rune(o.Text)
	n := len(runes)
	var last RGB
	haveLast := false
	seg := 0
	for i := 0; i < n; i += o.Segment {
		end := i + o.Segment
		if end > n {
			end = n
		}
		chunk := string(runes[i:end])
		if strings.TrimFunc(chunk, unicode.IsSpace) == "" {
			b.WriteString(chunk)
			continue
		}
		var c RGB
		if o.Mode == ModeCycle {
			c = o.Colors[seg%len(o.Colors)]
		} else {
			t := 0.0
			if n > 1 {
				t = (float64(i) + float64(end-i-1)/2) / float64(n-1)
			}
			c = lerp(o.Colors, t)
		}
		seg++
		if !haveLast || c != last {
			b.WriteString("[" + c.Hex() + "]")
			last, haveLast = c, true
		}
		b.WriteString(chunk)
	}
	return b.String()
}

// Fit generates the code and, when Segment <= 0, picks the smallest segment
// size (most colour detail) whose code fits within limit characters.
func Fit(o Options, limit int) Result {
	if o.Segment > 0 {
		return result(o, limit)
	}
	n := Len(o.Text)
	if n == 0 {
		n = 1
	}
	for s := 1; s <= n; s++ {
		o.Segment = s
		if r := result(o, limit); r.Fits {
			return r
		}
	}
	o.Segment = n
	return result(o, limit)
}

func result(o Options, limit int) Result {
	code := Generate(o)
	l := Len(code)
	return Result{Code: code, Segment: o.Segment, Length: l, Fits: l <= limit}
}

func lerp(stops []RGB, t float64) RGB {
	if len(stops) == 1 || t <= 0 {
		return stops[0]
	}
	if t >= 1 {
		return stops[len(stops)-1]
	}
	pos := t * float64(len(stops)-1)
	i := int(pos)
	f := pos - float64(i)
	a, b := stops[i], stops[i+1]
	return RGB{mix(a.R, b.R, f), mix(a.G, b.G, f), mix(a.B, b.B, f)}
}

func mix(a, b uint8, f float64) uint8 {
	return uint8(math.Round(float64(a) + (float64(b)-float64(a))*f))
}
