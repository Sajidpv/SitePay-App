/* SitePay service worker – offline app shell + instant start.
 *
 * Flutter 3.50's own flutter_service_worker.js is only a kill switch, so SitePay ships this one.
 * tool/gen_sw_manifest.py (run by tool/build_web.sh AFTER `flutter build web`) replaces the three
 * placeholders below with the exact file list of the build and a content hash:
 *   - SP_VERSION  content hash → cache name `sitepay-<hash>` (every build gets its own cache)
 *   - SP_PRECACHE every file of the app shell (index.html, main.dart.js, canvaskit/chromium, assets/…)
 *
 * Strategy
 *   precached files     cache-first (instant, works offline)
 *   other same-origin GET  stale-while-revalidate (e.g. canvaskit variants used by Safari/Firefox)
 *   navigations         app routes fall back to the cached index.html (SPA deep links work offline);
 *                       the branded 403/404/500 pages are served as themselves
 *   non-GET / cross-origin / Range requests   never touched
 * Update: a new worker installs in the background and WAITS. The page (web/index.html) tells the app,
 * the app shows "New version available – Reload"; only then `skipWaiting` is called (message SKIP_WAITING).
 * Old caches are deleted on activate.
 */
'use strict';

const SP_VERSION = '__SP_VERSION__';
const SP_PRECACHE = /*__SP_PRECACHE__*/[];
const DEV = SP_VERSION.indexOf('__') === 0; // un-generated copy (flutter run): do nothing

const CACHE = 'sitepay-' + SP_VERSION;
const SCOPE = new URL('./', self.registration ? self.registration.scope : self.location.href).pathname; // base-href aware
const INDEX = SCOPE + 'index.html';
const STATIC_EXT = /\.(js|mjs|wasm|json|css|png|jpe?g|gif|webp|svg|ico|ttf|otf|woff2?|txt|html|map)$/i;

self.addEventListener('install', (event) => {
  if (DEV) return;
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    // revalidate against the server (304 when unchanged) so the cache never holds a stale HTTP-cached copy
    await Promise.all(SP_PRECACHE.map(async (rel) => {
      const url = new URL(rel, self.registration.scope).href;
      const res = await fetch(new Request(url, { cache: 'no-cache', credentials: 'same-origin' }));
      if (!res.ok) throw new Error('precache ' + rel + ' → ' + res.status);
      await cache.put(url, res);
    }));
    // NO skipWaiting here: an update waits until the user taps "Reload" in the app.
  })());
});

self.addEventListener('activate', (event) => {
  if (DEV) return;
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter((k) => k.indexOf('sitepay-') === 0 && k !== CACHE).map((k) => caches.delete(k)));
    if (self.registration.navigationPreload) { try { await self.registration.navigationPreload.disable(); } catch (e) {} }
    await self.clients.claim();
  })());
});

self.addEventListener('message', (event) => {
  const d = event.data;
  if (!d) return;
  if (d.type === 'SKIP_WAITING') self.skipWaiting();
  else if (d.type === 'GET_VERSION' && event.source) event.source.postMessage({ type: 'VERSION', version: SP_VERSION });
});

async function fromCache(cache, req, opts) {
  return cache.match(req, opts || {});
}

async function staleWhileRevalidate(event, cache, req) {
  const hit = await cache.match(req);
  const refresh = fetch(req).then((res) => {
    if (res && res.status === 200 && res.type === 'basic') cache.put(req, res.clone());
    return res;
  });
  if (hit) { event.waitUntil(refresh.catch(() => {})); return hit; }
  return refresh;
}

self.addEventListener('fetch', (event) => {
  if (DEV) return;
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;
  if (req.headers.has('range')) return;
  if (url.pathname.indexOf(SCOPE) !== 0) return;
  if (url.pathname === SCOPE + 'sitepay_sw.js' || url.pathname === SCOPE + 'version.json') return; // always from the network

  event.respondWith((async () => {
    const cache = await caches.open(CACHE);

    if (req.mode === 'navigate') {
      // a real file (403.html …) is served as itself, every app route gets the shell
      const exact = await cache.match(url.pathname + (url.pathname.endsWith('/') ? 'index.html' : ''), { ignoreSearch: true });
      if (exact && url.pathname !== SCOPE) return exact;
      if (!STATIC_EXT.test(url.pathname)) {
        const shell = await cache.match(INDEX);
        if (shell) return shell;
      }
      try { return await fetch(req); } catch (e) {
        return (await cache.match(SCOPE + '404.html')) || Response.error();
      }
    }

    // precached → cache first
    const hit = await cache.match(req, { ignoreSearch: true });
    if (hit && SP_PRECACHE.indexOf(url.pathname.slice(SCOPE.length)) !== -1) return hit;

    // canvaskit variants that are not precached are versioned by the engine: cache first, fetched once
    if (url.pathname.indexOf(SCOPE + 'canvaskit/') === 0) {
      if (hit) return hit;
      const res = await fetch(req);
      if (res.status === 200 && res.type === 'basic') cache.put(req, res.clone());
      return res;
    }

    try { return await staleWhileRevalidate(event, cache, req); }
    catch (e) { return hit || Response.error(); }
  })());
});
