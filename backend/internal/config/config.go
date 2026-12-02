// Package config reads configuration from environment variables only.
package config

import (
	"errors"
	"fmt"
	"os"
	"strconv"
	"strings"
)

type Config struct {
	HTTPAddr        string
	DatabaseURL     string
	RedisURL        string // redis:// or rediss:// (TLS), e.g. from Upstash
	RedisAddr       string // host:port alternative to RedisURL
	RedisPassword   string
	AllowedOrigins  []string // exact origins; empty = same-origin only (no CORS headers)
	RateLimitPerMin int      // per IP; 0 disables
	TrustProxy      bool     // trust X-Real-IP from the reverse proxy
	BioMaxLen       int      // max characters of a bio code (colour tags included)
	AutoMigrate     bool
	DBMaxConns      int32
	// ClientIPHeader is read only when TrustProxy is true: X-Real-IP behind the
	// bundled nginx, X-Forwarded-For on Render / Fly.io.
	ClientIPHeader string
	// DBStatementTimeoutMS is sent as a connection parameter. Poolers such as the
	// Neon "-pooler" endpoint reject it: use the direct connection string or set 0.
	DBStatementTimeoutMS int
}

// RedisEnabled reports whether Redis was configured. Without it the API still
// works (no caching, no rate limiting).
func (c Config) RedisEnabled() bool { return c.RedisURL != "" || c.RedisAddr != "" }

func Load() (Config, error) {
	c := Config{
		HTTPAddr:      get("HTTP_ADDR", ""),
		DatabaseURL:   os.Getenv("DATABASE_URL"),
		RedisURL:      os.Getenv("REDIS_URL"),
		RedisAddr:     os.Getenv("REDIS_ADDR"),
		RedisPassword: os.Getenv("REDIS_PASSWORD"),
	}
	if c.HTTPAddr == "" {
		// Render, Railway and similar platforms tell the app its port via PORT.
		if port := os.Getenv("PORT"); port != "" {
			c.HTTPAddr = ":" + port
		} else {
			c.HTTPAddr = ":8080"
		}
	}
	for _, o := range strings.Split(os.Getenv("ALLOWED_ORIGINS"), ",") {
		if o = strings.TrimSpace(o); o != "" {
			c.AllowedOrigins = append(c.AllowedOrigins, o)
		}
	}
	var err error
	if c.RateLimitPerMin, err = getInt("RATE_LIMIT_PER_MIN", 240); err != nil {
		return c, err
	}
	if c.BioMaxLen, err = getInt("BIO_MAX_LEN", 100); err != nil {
		return c, err
	}
	maxConns, err := getInt("DB_MAX_CONNS", 20)
	if err != nil {
		return c, err
	}
	c.DBMaxConns = int32(maxConns)
	if c.DBStatementTimeoutMS, err = getInt("DB_STATEMENT_TIMEOUT_MS", 5000); err != nil {
		return c, err
	}
	c.ClientIPHeader = get("CLIENT_IP_HEADER", "X-Real-IP")
	c.TrustProxy = get("TRUST_PROXY", "false") == "true"
	c.AutoMigrate = get("AUTO_MIGRATE", "true") == "true"
	if c.DatabaseURL == "" {
		return c, errors.New("DATABASE_URL is required")
	}
	if c.BioMaxLen < 10 || c.BioMaxLen > 400 {
		return c, errors.New("BIO_MAX_LEN must be between 10 and 400")
	}
	if c.DBMaxConns < 1 {
		return c, errors.New("DB_MAX_CONNS must be at least 1")
	}
	return c, nil
}

func get(k, def string) string {
	if v := os.Getenv(k); v != "" {
		return v
	}
	return def
}

func getInt(k string, def int) (int, error) {
	v := os.Getenv(k)
	if v == "" {
		return def, nil
	}
	n, err := strconv.Atoi(v)
	if err != nil || n < 0 {
		return 0, fmt.Errorf("%s must be a non-negative integer", k)
	}
	return n, nil
}
