# GitHub Pages hosting

The app runs fully in the browser. Every bio code is loaded from one place only: the static JSON API on GitHub Pages
(`frontend/lib/data/bio_api.dart`, `BioApi.base`). There is no server, database or cache.

1. Repo **Settings > Pages > Source: GitHub Actions**.
2. Push to `main`, or run **Actions > Deploy to GitHub Pages > Run workflow**
   (`.github/workflows/deploy-frontend.yml`).
3. Site: `https://YOURNAME.github.io/REPO/`

## Where bios come from
- Trending tab: `{base}/bios/N.json`
- Category tabs: `{base}/category/<slug>/N.json`
- Search: `{base}/all.json`
- Premium / Premium Coloured tabs: filtered views of the Trending list.

To add a category tab, add its slug to `libCategories` in `frontend/lib/core/lib_data.dart`.
Favourites and copy history stay in the browser (local storage). The editor builds custom bios locally.
