# API reference (v1)

Base path: `/api/v1`. All responses are JSON (UTF-8). Errors: `{"error": "message"}`.
No API keys: the API is public and read-only, protected by rate limiting (default 240 requests/min/IP, `429` + `Retry-After`).

## GET /healthz
`200 {"postgres":"ok","redis":"ok"}`. `503` when PostgreSQL is down. Redis down reports `"redis":"down"` but still `200` (the API degrades to PostgreSQL).

## GET /api/v1/meta
Categories with counts and the bio character limit. Cached 10 min.
```json
{ "bioMaxLen": 100, "total": 120000,
  "categories": [ { "id": 1, "slug": "attitude", "name": "Attitude", "count": 15012 } ] }
```

## GET /api/v1/bios
Keyset-paginated list.

| Param | Default | Rules |
|---|---|---|
| `limit` | 30 | 1-100 |
| `cursor` | 0 | return rows with `id > cursor`; use `nextCursor` from the previous page |
| `category` | all | category slug from `/meta`; unknown slug = `400` |
| `q` | none | case-insensitive substring of the colour-free text, max 64 chars |

```json
{ "items": [ { "id": 7, "category": "gaming", "code": "[FF0000]B[FF1F00]o...", "plain": "Booyah", "length": 58 } ],
  "nextCursor": 37 }
```
`nextCursor` is `null` on the last page. Response header `X-Cache: HIT|MISS` shows Redis usage.
Caching: pages without `q` 10 min, with `q` 60 s.

## POST /api/v1/generate
Builds a colour code with the same algorithm the web app uses locally.
```json
{ "text": "Booyah", "colors": ["#FF0000", "#FF9900"], "mode": "gradient", "segment": 0, "bold": false, "italic": false }
```
- `text` 1-200 chars; `colors` 1-8 hex colours; `mode` `gradient` (default) or `cycle`;
- `segment` 0 = auto (smallest step that fits the limit) or 1-50 characters per colour step.

```json
{ "code": "[FF0000]B[FF1F00]o...", "segment": 1, "length": 58, "fits": true }
```
Body limit 8 KB; unknown fields are rejected (`400`).

## Status codes
`200` ok, `400` invalid input, `404` unknown route, `405` wrong method, `429` rate limited, `500` internal (details are logged, never returned), `503` database down.
