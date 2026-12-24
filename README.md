# SitePay (Flutter)

Construction-site accounts app (attendance, wages, supplier payments, estimates, reports/PDFs) for web, Android and iOS,
rewritten from the original single-page web app. Data stays on the device (local storage); JSON backup/restore.

* Architecture: MVVM with Bloc/Cubit only (no `setState`), go_router path URLs (404/403 pages), English-text-as-key i18n (en/ml). See `ARCHITECTURE.md`, design tokens in `DESIGN.md`.
* Hosting (Apache `.htaccess`, nginx, Netlify headers, service worker/offline): `HOSTING.md`.
* Android/iOS: `ANDROID_IOS_BUILD.md`. What was and wasn't verified: `VERIFICATION.md`.

## Run / test / build
```bash
flutter pub get
flutter run -d chrome                 # or an emulator/device
flutter analyze && flutter test
tool/build_web.sh                     # release web build + service worker manifest -> build/web
python3 tool/serve.py 8099 build/web  # local static server with SPA fallback
flutter build apk --release | appbundle | ipa    # see ANDROID_IOS_BUILD.md
```
## Restoring a backup from the old web app
Old app: More → Backup → download/copy JSON. New app: More → Restore → paste the JSON (or choose the file) → review the plan → Replace.

## Folder map
`lib/core` theme, l10n, routing, widgets, state · `lib/domain` models and calculations · `lib/data` repositories/storage ·
`lib/features/<name>/{view,widgets,...}` screens · `lib/platform` web/mobile adapters (share, download, update) ·
`web/` index.html loader, service worker template, `.htaccess`, `_headers` · `deploy/` nginx example · `tool/` build, serve, golden-data scripts ·
`test/` unit, widget, golden and fixture tests.
