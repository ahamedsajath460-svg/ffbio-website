// Package api contains the HTTP layer: routing, middleware and handlers.
package api

import (
	"context"
	"fmt"
	"log/slog"
	"net"
	"net/http"
	"strings"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/redis/go-redis/v9"

	"github.com/example/ffbio/internal/cache"
	"github.com/example/ffbio/internal/config"
	"github.com/example/ffbio/internal/store"
)

type Server struct {
	cfg   config.Config
	store *store.Store
	cache *cache.Cache
	rdb   *redis.Client
	pool  *pgxpool.Pool
	log   *slog.Logger
}

func New(cfg config.Config, pool *pgxpool.Pool, rdb *redis.Client, log *slog.Logger) *Server {
	return &Server{cfg: cfg, store: store.New(pool), cache: cache.New(rdb, log), rdb: rdb, pool: pool, log: log}
}

func (s *Server) Handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", s.health)
	mux.HandleFunc("GET /api/v1/meta", s.meta)
	mux.HandleFunc("GET /api/v1/bios", s.listBios)
	mux.HandleFunc("POST /api/v1/generate", s.generate)

	var h http.Handler = mux
	h = s.rateLimit(h)
	h = s.cors(h)
	h = securityHeaders(h)
	h = s.logging(h)
	h = s.recoverer(h)
	return h
}

// ---- middleware -----------------------------------------------------------

func (s *Server) recoverer(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		defer func() {
			if v := recover(); v != nil {
				s.log.Error("panic recovered", "panic", v, "path", r.URL.Path)
				writeError(w, http.StatusInternalServerError, "internal error")
			}
		}()
		next.ServeHTTP(w, r)
	})
}

type statusRecorder struct {
	http.ResponseWriter
	status int
}

func (r *statusRecorder) WriteHeader(code int) {
	r.status = code
	r.ResponseWriter.WriteHeader(code)
}

func (s *Server) logging(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		rec := &statusRecorder{ResponseWriter: w, status: http.StatusOK}
		next.ServeHTTP(rec, r)
		d := time.Since(start)
		switch {
		case rec.status >= 500:
			s.log.Error("request", "method", r.Method, "path", r.URL.Path, "status", rec.status, "ms", d.Milliseconds())
		case d > 500*time.Millisecond:
			s.log.Warn("slow request", "method", r.Method, "path", r.URL.Path, "status", rec.status, "ms", d.Milliseconds())
		}
	})
}

func securityHeaders(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		h := w.Header()
		h.Set("X-Content-Type-Options", "nosniff")
		h.Set("Referrer-Policy", "no-referrer")
		h.Set("X-Frame-Options", "DENY")
		h.Set("Content-Security-Policy", "default-src 'none'; frame-ancestors 'none'")
		next.ServeHTTP(w, r)
	})
}

// cors only emits headers for explicitly allowed origins. With no
// ALLOWED_ORIGINS configured the API is same-origin only (served behind nginx).
func (s *Server) cors(next http.Handler) http.Handler {
	if len(s.cfg.AllowedOrigins) == 0 {
		return next
	}
	allowed := make(map[string]struct{}, len(s.cfg.AllowedOrigins))
	for _, o := range s.cfg.AllowedOrigins {
		allowed[o] = struct{}{}
	}
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if origin := r.Header.Get("Origin"); origin != "" {
			w.Header().Add("Vary", "Origin")
			if _, ok := allowed[origin]; ok {
				w.Header().Set("Access-Control-Allow-Origin", origin)
				if r.Method == http.MethodOptions {
					w.Header().Set("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
					w.Header().Set("Access-Control-Allow-Headers", "Content-Type")
					w.Header().Set("Access-Control-Max-Age", "600")
					w.WriteHeader(http.StatusNoContent)
					return
				}
			}
		}
		next.ServeHTTP(w, r)
	})
}

// rateLimit is a fixed-window per-IP limiter backed by Redis (shared across
// API replicas). It fails open: if Redis is unavailable requests are allowed.
func (s *Server) rateLimit(next http.Handler) http.Handler {
	limit := int64(s.cfg.RateLimitPerMin)
	if limit <= 0 || s.rdb == nil { // no Redis configured: nothing to count with
		return next
	}
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/healthz" {
			next.ServeHTTP(w, r)
			return
		}
		now := time.Now().Unix()
		key := fmt.Sprintf("ffbio:rl:%s:%d", s.clientIP(r), now/60)
		ctx, cancel := context.WithTimeout(r.Context(), 500*time.Millisecond)
		defer cancel()
		pipe := s.rdb.Pipeline()
		incr := pipe.Incr(ctx, key)
		pipe.Expire(ctx, key, 2*time.Minute)
		if _, err := pipe.Exec(ctx); err == nil && incr.Val() > limit {
			w.Header().Set("Retry-After", fmt.Sprint(60-now%60))
			writeError(w, http.StatusTooManyRequests, "rate limit exceeded")
			return
		}
		next.ServeHTTP(w, r)
	})
}

func (s *Server) clientIP(r *http.Request) string {
	if s.cfg.TrustProxy && s.cfg.ClientIPHeader != "" {
		// For X-Forwarded-For the first entry is the original client.
		first, _, _ := strings.Cut(r.Header.Get(s.cfg.ClientIPHeader), ",")
		if ip := net.ParseIP(strings.TrimSpace(first)); ip != nil {
			return ip.String()
		}
	}
	host, _, err := net.SplitHostPort(r.RemoteAddr)
	if err != nil {
		return r.RemoteAddr
	}
	return host
}
