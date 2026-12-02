package main

import (
	"context"
	"errors"
	"flag"
	"fmt"
	"log/slog"
	"net"
	"net/http"
	"os"
	"os/signal"
	"strconv"
	"syscall"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/example/ffbio/internal/api"
	"github.com/example/ffbio/internal/cache"
	"github.com/example/ffbio/internal/config"
	"github.com/example/ffbio/migrations"
)

func main() {
	healthcheck := flag.Bool("healthcheck", false, "probe /healthz and exit (used by Docker HEALTHCHECK)")
	flag.Parse()
	log := slog.New(slog.NewJSONHandler(os.Stdout, nil))

	cfg, err := config.Load()
	if err != nil {
		log.Error("config", "err", err)
		os.Exit(1)
	}
	if *healthcheck {
		os.Exit(probe(cfg.HTTPAddr))
	}

	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	pc, err := pgxpool.ParseConfig(cfg.DatabaseURL)
	if err != nil {
		log.Error("database url", "err", err)
		os.Exit(1)
	}
	pc.MaxConns = cfg.DBMaxConns
	pc.MaxConnLifetime = 30 * time.Minute
	pc.HealthCheckPeriod = time.Minute
	pc.ConnConfig.ConnectTimeout = 5 * time.Second
	if pc.ConnConfig.RuntimeParams == nil {
		pc.ConnConfig.RuntimeParams = map[string]string{}
	}
	if cfg.DBStatementTimeoutMS > 0 { // protects PostgreSQL from runaway queries
		pc.ConnConfig.RuntimeParams["statement_timeout"] = strconv.Itoa(cfg.DBStatementTimeoutMS)
	}
	pool, err := pgxpool.NewWithConfig(ctx, pc)
	if err != nil {
		log.Error("pgx pool", "err", err)
		os.Exit(1)
	}
	defer pool.Close()
	if err := waitForDB(ctx, pool); err != nil {
		log.Error("postgres unreachable", "err", err)
		os.Exit(1)
	}
	if cfg.AutoMigrate {
		if err := migrations.Apply(ctx, pool); err != nil {
			log.Error("migrate", "err", err)
			os.Exit(1)
		}
	}

	rdb, err := cache.Connect(cfg.RedisURL, cfg.RedisAddr, cfg.RedisPassword)
	if err != nil {
		log.Error("redis config", "err", err)
		os.Exit(1)
	}
	if rdb != nil {
		defer rdb.Close()
	} else {
		log.Warn("Redis not configured: running without cache or rate limiting")
	}

	srv := &http.Server{
		Addr:              cfg.HTTPAddr,
		Handler:           api.New(cfg, pool, rdb, log).Handler(),
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       10 * time.Second,
		WriteTimeout:      15 * time.Second,
		IdleTimeout:       60 * time.Second,
		MaxHeaderBytes:    16 << 10,
	}
	errc := make(chan error, 1)
	go func() { errc <- srv.ListenAndServe() }()
	log.Info("listening", "addr", cfg.HTTPAddr)

	select {
	case err := <-errc:
		if !errors.Is(err, http.ErrServerClosed) {
			log.Error("server", "err", err)
			os.Exit(1)
		}
	case <-ctx.Done():
		shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		if err := srv.Shutdown(shutdownCtx); err != nil {
			log.Error("shutdown", "err", err)
		}
	}
}

func waitForDB(ctx context.Context, pool *pgxpool.Pool) error {
	var err error
	for i := 0; i < 30; i++ {
		pctx, cancel := context.WithTimeout(ctx, 2*time.Second)
		err = pool.Ping(pctx)
		cancel()
		if err == nil {
			return nil
		}
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-time.After(time.Second):
		}
	}
	return err
}

func probe(addr string) int {
	_, port, err := net.SplitHostPort(addr)
	if err != nil {
		return 1
	}
	c := http.Client{Timeout: 3 * time.Second}
	resp, err := c.Get(fmt.Sprintf("http://127.0.0.1:%s/healthz", port))
	if err != nil {
		return 1
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return 1
	}
	return 0
}
