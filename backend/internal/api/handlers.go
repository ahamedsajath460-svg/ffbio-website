package api

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"net/http"
	"strconv"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"

	"github.com/example/ffbio/internal/bio"
	"github.com/example/ffbio/internal/cache"
	"github.com/example/ffbio/internal/store"
)

const (
	categoriesKey    = "ffbio:v1:categories"
	defaultPageSize  = 30
	maxPageSize      = 100
	maxQueryRunes    = 64
	maxGenerateRunes = 200
	maxColors        = 8
)

func (s *Server) health(w http.ResponseWriter, r *http.Request) {
	ctx, cancel := context.WithTimeout(r.Context(), 2*time.Second)
	defer cancel()
	status := http.StatusOK
	out := map[string]string{"postgres": "ok", "redis": "ok"}
	if err := s.pool.Ping(ctx); err != nil {
		out["postgres"] = "down"
		status = http.StatusServiceUnavailable
	}
	if s.rdb == nil {
		out["redis"] = "disabled"
	} else if err := s.rdb.Ping(ctx).Err(); err != nil {
		out["redis"] = "down" // degraded, but the API still serves from PostgreSQL
	}
	w.Header().Set("Cache-Control", "no-store")
	writeJSON(w, status, out)
}

type metaResponse struct {
	BioMaxLen  int            `json:"bioMaxLen"`
	Total      int64          `json:"total"`
	Categories []bio.Category `json:"categories"`
}

func (s *Server) meta(w http.ResponseWriter, r *http.Request) {
	cats, hit, err := cache.Fetch(r.Context(), s.cache, categoriesKey, 10*time.Minute, s.store.Categories)
	if err != nil {
		s.fail(w, "meta", err)
		return
	}
	var total int64
	for _, c := range cats {
		total += c.Count
	}
	setCacheHeaders(w, hit, "public, max-age=60")
	writeJSON(w, http.StatusOK, metaResponse{BioMaxLen: s.cfg.BioMaxLen, Total: total, Categories: cats})
}

func (s *Server) listBios(w http.ResponseWriter, r *http.Request) {
	qs := r.URL.Query()

	limit := defaultPageSize
	if v := qs.Get("limit"); v != "" {
		n, err := strconv.Atoi(v)
		if err != nil || n < 1 || n > maxPageSize {
			writeError(w, http.StatusBadRequest, fmt.Sprintf("limit must be 1-%d", maxPageSize))
			return
		}
		limit = n
	}
	var cursor int64
	if v := qs.Get("cursor"); v != "" {
		n, err := strconv.ParseInt(v, 10, 64)
		if err != nil || n < 0 {
			writeError(w, http.StatusBadRequest, "cursor must be a non-negative integer")
			return
		}
		cursor = n
	}
	var catID int16
	if slug := qs.Get("category"); slug != "" {
		cats, _, err := cache.Fetch(r.Context(), s.cache, categoriesKey, 10*time.Minute, s.store.Categories)
		if err != nil {
			s.fail(w, "categories", err)
			return
		}
		for _, c := range cats {
			if c.Slug == slug {
				catID = c.ID
			}
		}
		if catID == 0 {
			writeError(w, http.StatusBadRequest, "unknown category")
			return
		}
	}
	q := normalizeQuery(qs.Get("q"))

	sum := sha256.Sum256([]byte(strings.ToLower(q)))
	key := fmt.Sprintf("ffbio:v1:list:%d:%d:%d:%s", catID, cursor, limit, hex.EncodeToString(sum[:8]))
	ttl := 10 * time.Minute
	if q != "" {
		ttl = 60 * time.Second // free-text queries are high-cardinality: keep them short-lived
	}
	filter := store.ListFilter{Query: q, CategoryID: catID, Cursor: cursor, Limit: limit}
	page, hit, err := cache.Fetch(r.Context(), s.cache, key, ttl, func(ctx context.Context) (bio.Page, error) {
		return s.store.List(ctx, filter)
	})
	if err != nil {
		s.fail(w, "list", err)
		return
	}
	setCacheHeaders(w, hit, "public, max-age=30")
	writeJSON(w, http.StatusOK, page)
}

type generateRequest struct {
	Text    string   `json:"text"`
	Colors  []string `json:"colors"`
	Mode    string   `json:"mode"`
	Segment int      `json:"segment"` // 0 = auto-fit
	Bold    bool     `json:"bold"`
	Italic  bool     `json:"italic"`
}

func (s *Server) generate(w http.ResponseWriter, r *http.Request) {
	dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 8<<10))
	dec.DisallowUnknownFields()
	var req generateRequest
	if err := dec.Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "invalid JSON body")
		return
	}
	if n := utf8.RuneCountInString(req.Text); n < 1 || n > maxGenerateRunes {
		writeError(w, http.StatusBadRequest, fmt.Sprintf("text must be 1-%d characters", maxGenerateRunes))
		return
	}
	if len(req.Colors) < 1 || len(req.Colors) > maxColors {
		writeError(w, http.StatusBadRequest, fmt.Sprintf("colors must contain 1-%d entries", maxColors))
		return
	}
	if req.Segment < 0 || req.Segment > 50 {
		writeError(w, http.StatusBadRequest, "segment must be 0-50")
		return
	}
	mode := bio.Mode(req.Mode)
	switch mode {
	case "":
		mode = bio.ModeGradient
	case bio.ModeGradient, bio.ModeCycle:
	default:
		writeError(w, http.StatusBadRequest, "mode must be gradient or cycle")
		return
	}
	colors := make([]bio.RGB, 0, len(req.Colors))
	for _, c := range req.Colors {
		rgb, err := bio.ParseHex(c)
		if err != nil {
			writeError(w, http.StatusBadRequest, err.Error())
			return
		}
		colors = append(colors, rgb)
	}
	res := bio.Fit(bio.Options{
		Text: req.Text, Colors: colors, Mode: mode, Segment: req.Segment, Bold: req.Bold, Italic: req.Italic,
	}, s.cfg.BioMaxLen)
	w.Header().Set("Cache-Control", "no-store")
	writeJSON(w, http.StatusOK, res)
}

// ---- helpers --------------------------------------------------------------

func (s *Server) fail(w http.ResponseWriter, op string, err error) {
	s.log.Error("handler failed", "op", op, "err", err)
	writeError(w, http.StatusInternalServerError, "internal error") // never leak DB errors
}

func setCacheHeaders(w http.ResponseWriter, hit bool, cc string) {
	w.Header().Set("Cache-Control", cc)
	if hit {
		w.Header().Set("X-Cache", "HIT")
	} else {
		w.Header().Set("X-Cache", "MISS")
	}
}

func normalizeQuery(q string) string {
	q = strings.Map(func(r rune) rune {
		if unicode.IsControl(r) {
			return -1
		}
		return r
	}, q)
	q = strings.TrimSpace(q)
	if utf8.RuneCountInString(q) > maxQueryRunes {
		q = string([]rune(q)[:maxQueryRunes])
	}
	return q
}
