# GitHub-only hosting (no server, no database)

The app reads the bios from static JSON files in `frontend/web/data/` (120,000 bios in 120 files plus
`meta.json`). Search, categories and paging run inside the app. Nothing else needs to be hosted.

1. Repo **Settings > Pages > Source: GitHub Actions**.
2. Add `.github/workflows/deploy-frontend.yml` (copy of `docs/deploy-frontend.yml`) through the GitHub web UI.
   Files pushed by another workflow cannot add workflow files, so this one step is manual.
3. Push to `main` or run **Actions > Deploy to GitHub Pages > Run workflow**.
4. Site: `https://YOURNAME.github.io/REPO/`

Regenerate the data (needs Go): `cd backend && go run ./cmd/export -out ../frontend/web/data`

The Go API, PostgreSQL, Redis and Render files are no longer needed for this setup; they are left in the repo.
