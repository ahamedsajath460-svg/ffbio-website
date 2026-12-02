package config

import "testing"

func TestCloudDefaults(t *testing.T) {
	t.Setenv("DATABASE_URL", "postgres://x")
	t.Setenv("HTTP_ADDR", "")
	t.Setenv("PORT", "10000")
	t.Setenv("REDIS_URL", "")
	t.Setenv("REDIS_ADDR", "")
	c, err := Load()
	if err != nil {
		t.Fatal(err)
	}
	if c.HTTPAddr != ":10000" {
		t.Errorf("PORT should set the listen address, got %q", c.HTTPAddr)
	}
	if c.RedisEnabled() {
		t.Error("Redis must be optional: disabled when neither REDIS_URL nor REDIS_ADDR is set")
	}
	if c.DBStatementTimeoutMS != 5000 || c.ClientIPHeader != "X-Real-IP" {
		t.Errorf("unexpected defaults: %+v", c)
	}
}

func TestRedisAndOverrides(t *testing.T) {
	t.Setenv("DATABASE_URL", "postgres://x")
	t.Setenv("HTTP_ADDR", ":9000")
	t.Setenv("PORT", "10000")
	t.Setenv("REDIS_URL", "rediss://default:pw@host:6379")
	t.Setenv("DB_STATEMENT_TIMEOUT_MS", "0")
	c, err := Load()
	if err != nil {
		t.Fatal(err)
	}
	if c.HTTPAddr != ":9000" || !c.RedisEnabled() || c.DBStatementTimeoutMS != 0 {
		t.Errorf("unexpected config: %+v", c)
	}
}
