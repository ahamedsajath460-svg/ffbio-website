# GitHub-only hosting (no server, no database)

The app runs fully in the browser and is hosted on GitHub Pages. The ready-made bio library has been removed;
the app currently shows only the Saved screen (favourites and copy history, kept in browser storage).

1. Repo **Settings > Pages > Source: GitHub Actions**.
2. Add `.github/workflows/deploy-frontend.yml` (copy of `docs/deploy-frontend.yml`) through the GitHub web UI.
3. Push to `main` or run **Actions > Deploy to GitHub Pages > Run workflow**.
4. Site: `https://YOURNAME.github.io/REPO/`

The Go backend, PostgreSQL, Redis and Render files are not used by the app; they are left in the repo.
