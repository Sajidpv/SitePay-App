# Hosting SitePay (Flutter web)

```
tool/build_web.sh            # = flutter build web --release --no-web-resources-cdn
                             #   + copies .htaccess/_headers/_redirects/403/404/500 if missing
                             #   + python3 tool/gen_sw_manifest.py build/web   (service-worker file list + hash)
# sub-folder: tool/build_web.sh --base-href /sitepay/
```
**Always build with `tool/build_web.sh`** (or run the same three steps by hand, in this order). A plain
`flutter build web` leaves `sitepay_sw.js` un-generated; it is then inert (no offline mode) but harmless.
Upload the **contents** of `build/web/` to the web root. The app uses clean URLs (`/sites/abc`), so the server must return `index.html` for unknown paths.

## Apache / cPanel (shared hosting)
`web/.htaccess` is copied into `build/web/` automatically. It provides the SPA fallback (`mod_rewrite`), branded 403/404/500 pages (`403.html`, `404.html`, `500.html`), HTTPS redirect (commented), blocked dot-files and sources, gzip, MIME types (`.wasm`, `.otf`, `.webmanifest`) and cache headers (`index.html`, `flutter_bootstrap.js`, `manifest.json` never cached; `/assets`, `/canvaskit`, `/icons` cached 1 year – use `--web-content-hash` if you want cache-busted filenames).
Real missing files (e.g. `/assets/x.png`) return the branded 404; unknown **app** routes (`/sites/xyz`, `/nope`) get `index.html` and Flutter renders its own 404 / not-found page.

## Offline mode and instant start (service worker)
Flutter 3.50's own `flutter_service_worker.js` is only a kill switch, so SitePay ships `web/sitepay_sw.js`:
* `tool/gen_sw_manifest.py` writes the exact file list of the build (index.html, flutter_bootstrap.js, main.dart.js,
  `canvaskit/chromium/*`, `assets/*`, icons, manifest, 403/404/500 pages ≈ 12 MB, 38 files) and a content hash into the worker;
  cache name `sitepay-<hash>`. Old caches are deleted when a new worker activates.
* Precached files are served cache-first; other same-origin GETs stale-while-revalidate; `canvaskit/` variants that are not
  precached (Safari/Firefox load `canvaskit/canvaskit.*`) are fetched once and then cache-first. Non-GET, cross-origin and
  Range requests are never touched. Navigations to app routes (`/sites`, `/pay/history` …) get the cached `index.html`
  (deep links work offline); `403.html`/`404.html`/`500.html` are served as themselves.
* Registered from `index.html` **after the first Flutter frame** (idle callback), never delaying boot.
* **Update flow**: a new build installs in the background and *waits*. The app shows "New version available – Reload"
  (`UpdateBanner`, `AppUpdateCubit`, `platform/update_service_web.dart`). Only the Reload button sends `SKIP_WAITING`
  → new worker activates → page reloads. The browser re-checks the worker file on every start, every 30 min and when the tab becomes visible.
* The worker file must be served **uncached** (`Cache-Control: no-cache`) with `Service-Worker-Allowed: /`
  (set in `.htaccess`, `_headers`, `deploy/nginx.conf.example`, `tool/serve.py`). HTTPS (or localhost) is required.
* `worker-src 'self' blob:` is part of the CSP. Without the generated list (e.g. `flutter run`) the worker does nothing.
* To force-remove it on a user's browser: deploy a worker that calls `registration.unregister()`.
* PWA: manifest (`manifest.json`, any + maskable icons 192/512, shortcuts) passes Chrome's installability check
  (`Page.getInstallabilityErrors` → `[]` in a persistent profile).

## Sub-folder
`tool/build_web.sh --base-href /sitepay/` and put the files in `/sitepay/`. In `.htaccess` change `ErrorDocument` paths and add `RewriteBase /sitepay/`, and in `manifest.json` set `start_url`/`id` to `/sitepay/`.

## Netlify / Cloudflare Pages
`web/_redirects` (`/* /index.html 200`) and `web/_headers` (security + cache headers) are included.

## nginx
`deploy/nginx.conf.example` (try_files fallback + caching + gzip).

## Content-Security-Policy
`index.html` carries a CSP meta tag (`script-src 'self' 'wasm-unsafe-eval' 'unsafe-inline'` – the inline loader/theme script needs `unsafe-inline`; `connect-src 'self'`). `frame-src 'self' blob:` / `object-src 'self' blob:` are needed by Print (the `printing` plugin shows the generated PDF from a blob: URL in a frame). Tighten via a response header with a nonce if you control the server.

## Loader / no white gap
`index.html` paints an inline branded splash (theme chosen from `localStorage.sitepay_theme` / OS scheme before first paint). `flutter_bootstrap.js` reports load stages; the splash is removed after the first Flutter frame (`flutter-first-frame` + 2 rAF). After 25 s, or on a load error, it shows a Reload panel; `<noscript>` explains JavaScript is required.

## HTTPS / Android App Links / iOS
* Serve over HTTPS (PWA install, Web Share, clipboard).
* Android deep links use host `app.sitepay.example` (**placeholder**, `AndroidManifest.xml`); change it and publish `/.well-known/assetlinks.json` (`.htaccess` allows `/.well-known/`).
* iOS: custom scheme `sitepay://` is configured; Universal Links need the *Associated Domains* capability + `apple-app-site-association` (not configured).


## Security hardening
`tool/build_web.sh` now also runs `tool/harden_web.py` (no source maps; CSP script hashes instead of `unsafe-inline`). If you edit `index.html` by hand after a build, rerun `python3 tool/harden_web.py build/web` or the page's inline scripts will be blocked. See SECURITY.md.
