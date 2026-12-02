# GitHub-only hosting (no server, no database)

The app runs fully in the browser and is hosted on GitHub Pages. Bios are generated offline inside the app (tabs: Trending, Premium, Premium Coloured, plus one per category).
Favourites and copy history are kept in browser storage. There are no ads.

1. Repo **Settings > Pages > Source: GitHub Actions**.
2. Add `.github/workflows/deploy-frontend.yml` (copy of `docs/deploy-frontend.yml`) through the GitHub web UI.
3. Push to `main` or run **Actions > Deploy to GitHub Pages > Run workflow**.
4. Site: `https://YOURNAME.github.io/REPO/`

The Go backend, PostgreSQL, Redis and Render files are not used by the app; they are left in the repo.
