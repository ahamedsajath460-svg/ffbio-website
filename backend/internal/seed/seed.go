// Package seed builds a large, duplicate-free set of bio codes from a compact
// data file (phrases x palettes x decorations x styles) using the same
// generator the API uses. Nothing is random-looking filler: every record is a
// real, valid, length-checked bio code.
package seed

import (
	_ "embed"
	"encoding/json"
	"errors"
	"fmt"
	"math/rand"

	"github.com/example/ffbio/internal/bio"
)

//go:embed data.json
var dataJSON []byte

type Data struct {
	Categories []struct {
		Slug    string   `json:"slug"`
		Name    string   `json:"name"`
		Phrases []string `json:"phrases"`
	} `json:"categories"`
	Palettes []struct {
		Name   string   `json:"name"`
		Colors []string `json:"colors"`
	} `json:"palettes"`
	Decors [][2]string `json:"decors"`
	Styles []struct {
		Bold   bool `json:"bold"`
		Italic bool `json:"italic"`
	} `json:"styles"`
}

type Record struct {
	CategorySlug string
	Code         string
	Plain        string
	Length       int
}

func Load() (*Data, error) {
	var d Data
	if err := json.Unmarshal(dataJSON, &d); err != nil {
		return nil, err
	}
	return &d, nil
}

// Combinations is the number of distinct (phrase, palette, decor, style) templates available.
func (d *Data) Combinations() int {
	n := 0
	for _, c := range d.Categories {
		n += len(c.Phrases)
	}
	return n * len(d.Palettes) * len(d.Decors) * len(d.Styles)
}

// Build returns exactly target unique records that fit within maxLen characters.
// The order is a seeded shuffle so categories are interleaved and runs are reproducible.
func Build(d *Data, target, maxLen int) ([]Record, error) {
	type phrase struct {
		cat  int
		text string
	}
	var phrases []phrase
	for ci, c := range d.Categories {
		for _, p := range c.Phrases {
			phrases = append(phrases, phrase{ci, p})
		}
	}
	if len(phrases) == 0 {
		return nil, nil // no ready-made phrases in data.json: nothing to build
	}
	palettes := make([][]bio.RGB, len(d.Palettes))
	for i, p := range d.Palettes {
		for _, h := range p.Colors {
			rgb, err := bio.ParseHex(h)
			if err != nil {
				return nil, fmt.Errorf("palette %q: %w", p.Name, err)
			}
			palettes[i] = append(palettes[i], rgb)
		}
	}
	total := d.Combinations()
	if total < target {
		return nil, fmt.Errorf("data file yields only %d templates, need %d", total, target)
	}

	rng := rand.New(rand.NewSource(42))
	order := rng.Perm(total)
	seen := make(map[string]struct{}, target)
	out := make([]Record, 0, target)

	for _, idx := range order {
		if len(out) == target {
			break
		}
		s := idx % len(d.Styles)
		idx /= len(d.Styles)
		dc := idx % len(d.Decors)
		idx /= len(d.Decors)
		pl := idx % len(d.Palettes)
		idx /= len(d.Palettes)
		ph := phrases[idx]

		plain := d.Decors[dc][0] + ph.text + d.Decors[dc][1]
		res := bio.Fit(bio.Options{
			Text: plain, Colors: palettes[pl], Mode: bio.ModeGradient,
			Bold: d.Styles[s].Bold, Italic: d.Styles[s].Italic,
		}, maxLen)
		if !res.Fits {
			continue
		}
		if _, dup := seen[res.Code]; dup {
			continue
		}
		seen[res.Code] = struct{}{}
		out = append(out, Record{CategorySlug: d.Categories[ph.cat].Slug, Code: res.Code, Plain: plain, Length: res.Length})
	}
	if len(out) < target {
		return nil, errors.New("could not build enough unique records; raise BIO_MAX_LEN or extend data.json")
	}
	return out, nil
}
