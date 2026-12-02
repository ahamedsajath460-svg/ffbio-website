// Package cache wraps Redis with read-through caching and request coalescing.
// Redis being down, or not configured at all, never breaks the API: every
// error falls through to the loader.
package cache

import (
	"context"
	"encoding/json"
	"errors"
	"log/slog"
	"time"

	"github.com/redis/go-redis/v9"
	"golang.org/x/sync/singleflight"
)

// Connect builds a Redis client from url (redis:// or rediss:// for TLS, as
// Upstash provides) or from addr + password. It returns nil, nil when neither
// is set, and every helper in this package accepts a nil client.
func Connect(url, addr, password string) (*redis.Client, error) {
	var opt *redis.Options
	switch {
	case url != "":
		o, err := redis.ParseURL(url)
		if err != nil {
			return nil, err
		}
		opt = o
	case addr != "":
		opt = &redis.Options{Addr: addr, Password: password}
	default:
		return nil, nil
	}
	// Generous enough for a remote Redis (Upstash), still short so a slow Redis never stalls requests.
	opt.DialTimeout = 2 * time.Second
	opt.ReadTimeout = time.Second
	opt.WriteTimeout = time.Second
	opt.PoolSize = 50
	opt.MinIdleConns = 2
	return redis.NewClient(opt), nil
}

type Cache struct {
	rdb *redis.Client // may be nil
	sf  singleflight.Group
	log *slog.Logger
}

func New(rdb *redis.Client, log *slog.Logger) *Cache { return &Cache{rdb: rdb, log: log} }

// Fetch returns the cached value for key, or runs load once (even under a
// thundering herd), stores the result for ttl and returns it. The bool reports a cache hit.
func Fetch[T any](ctx context.Context, c *Cache, key string, ttl time.Duration,
	load func(context.Context) (T, error)) (T, bool, error) {
	var zero T
	if c.rdb != nil {
		raw, err := c.rdb.Get(ctx, key).Bytes()
		if err == nil {
			var v T
			if json.Unmarshal(raw, &v) == nil {
				return v, true, nil
			}
		} else if !errors.Is(err, redis.Nil) {
			c.log.Warn("redis get failed", "err", err)
		}
	}

	res, err, _ := c.sf.Do(key, func() (any, error) {
		// Detach from the first caller's cancellation so one aborted request
		// cannot fail every request waiting on the same key.
		lctx, cancel := context.WithTimeout(context.WithoutCancel(ctx), 5*time.Second)
		defer cancel()
		v, err := load(lctx)
		if err != nil {
			return nil, err
		}
		if c.rdb != nil {
			if b, err := json.Marshal(v); err == nil {
				if err := c.rdb.Set(lctx, key, b, ttl).Err(); err != nil {
					c.log.Warn("redis set failed", "err", err)
				}
			}
		}
		return v, nil
	})
	if err != nil {
		return zero, false, err
	}
	return res.(T), false, nil
}
