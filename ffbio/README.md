# FF Bio Studio (GitHub Pages edition)

Free Fire bio code website built with Flutter Web. Bio codes load only from the JSON files on GitHub Pages
(see `docs/GITHUB_ONLY.md`). No backend, database, Docker or API keys.

## Run locally
```bash
cd frontend
flutter pub get
flutter test
flutter run -d chrome
```

## Deploy
Push to `main`; `.github/workflows/deploy-frontend.yml` builds and publishes to GitHub Pages.

## Layout
```
frontend/lib/{core,data,ui}   app code (data/bio_api.dart is the only bio source)
frontend/test/                tests
frontend/web/                 index.html, icons, manifest
.github/workflows/            Pages deploy
docs/GITHUB_ONLY.md           hosting notes
```
Not compiled or tested in the environment that produced this ZIP (no Flutter available); run `flutter test` first.
