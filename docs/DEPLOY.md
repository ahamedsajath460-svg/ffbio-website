# Deploy: frontend on GitHub Pages, API on Render, PostgreSQL on Neon, Redis on Upstash

Free-tier limits change often; check each provider's current limits before relying on them.

```
Browser -> GitHub Pages (static Flutter app)
              | HTTPS, CORS
              v
          Render (Go API)  ->  Neon (PostgreSQL, 120,000 bios)
                           ->  Upstash (Redis, optional)
```

## 1. Database (Neon)
1. Create a project and copy the **direct** connection string (the host without `-pooler`). Keep `?sslmode=require`.
   If you must use the pooled string, set `DB_STATEMENT_TIMEOUT_MS=0` on the API (poolers reject that startup parameter).
2. Load the data once, from your own computer (needs Docker):
   ```bash
   docker build -t ffbio-api ./backend
   docker run --rm -e "DATABASE_URL=postgres://USER:PASS@HOST/DB?sslmode=require" \
     --entrypoint /app/seed ffbio-api -n 120000
   ```
   It creates the tables and indexes (including `pg_trgm`) and inserts 120,000 rows (about 12 MB of text; with indexes expect well under 200 MB, check the Neon dashboard).
   Run it again with `-reset` to reload.

## 2. Redis (Upstash, optional)
Create a database and copy the `rediss://...` URL. Without it the API works but has no cache and no rate limit.

## 3. API (Render)
1. Push this repo to GitHub. In Render choose **New > Blueprint** and select the repo (`render.yaml` is picked up).
2. Fill in the secrets: `DATABASE_URL`, `REDIS_URL` (or leave empty), `ALLOWED_ORIGINS=https://YOURNAME.github.io`.
3. After deploy, open `https://YOUR-API.onrender.com/healthz`. Expect `{"postgres":"ok","redis":"ok"}` (`"disabled"` without Redis).
4. The free Render plan sleeps when idle, so the first request after a break can take about a minute. The app waits up to 40 s and then shows a Retry button.

## 4. Frontend (GitHub Pages)
1. Repo **Settings > Pages > Source: GitHub Actions**.
2. Repo **Settings > Secrets and variables > Actions > Variables**: add `API_BASE = https://YOUR-API.onrender.com/api/v1`.
   With a custom domain also add `BASE_HREF = /`.
3. Push to `main` (or run the workflow manually). The site appears at `https://YOURNAME.github.io/REPO/`.

`ALLOWED_ORIGINS` must be exactly the site origin (scheme + host, no path): `https://YOURNAME.github.io`.

## Other hosts
- **Cloudflare Pages / Netlify**: build with the same `flutter build web ... --dart-define=API_BASE=...` command (in CI) and upload `frontend/build/web`.
- **Fly.io / Railway**: use `backend/Dockerfile`; set the same environment variables (`PORT` is honoured; use `CLIENT_IP_HEADER=X-Forwarded-For`).
