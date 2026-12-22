/* SitePay service worker: network first, cached copy when offline. Never touches localStorage data. */
const CACHE = 'sitepay-shell-v11';
const SHELL = ['./', './index.html', './styles.css', './theme.css', './app.js', './i18n-ml.js', './manifest.json',
  './fonts.css', './fonts/manrope-latin-wght-normal.woff2', './fonts/manrope-latin-ext-wght-normal.woff2', './fonts/noto-sans-malayalam-malayalam-wght-normal.woff2', './fonts/noto-sans-malayalam-latin-wght-normal.woff2', './vendor/jspdf.js', './vendor/html2canvas.js', './apple-touch-icon.png', './icon-512.png',
  './vendor/react.js', './vendor/react-dom.js', './vendor/htm.js', './icon-192.png'];
self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => Promise.all(SHELL.map((u) => c.add(u).catch(() => {})))).then(() => self.skipWaiting()));
});
self.addEventListener('activate', (e) => {
  e.waitUntil(caches.keys().then((ks) => Promise.all(ks.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim()));
});
/* Cache first (instant, works offline); the cached copy is refreshed in the background for the next open. */
self.addEventListener('fetch', (e) => {
  const req = e.request;
  if (req.method !== 'GET' || new URL(req.url).origin !== location.origin) return;
  e.respondWith(caches.open(CACHE).then(async (c) => {
    const cached = await c.match(req, { ignoreSearch: true });
    const net = fetch(req).then((res) => { if (res && res.ok) c.put(req, res.clone()); return res; }).catch(() => null);
    if (cached) { e.waitUntil(net); return cached; }
    return (await net) || (await c.match('./index.html')) || Response.error();
  }));
});
