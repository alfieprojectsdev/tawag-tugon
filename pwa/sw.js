// Generated into sw.js by build.py. Edit this file, not sw.js.
//
// Offline-first: every request is answered from the cache straight away
// (an emergency page must not wait on a weak signal), and refreshed from
// the network in the background for next time. A new deploy changes the
// cache name, so the new files are fetched on install and old caches go.
const CACHE = 'tawag-tugon-01a6ddc519b7';
const ASSETS = ["./", "index.html", "contacts.json", "manifest.webmanifest", "icons/icon-192.png", "icons/icon-512.png", "icons/maskable-512.png", "icons/apple-touch-icon.png"];

self.addEventListener('install', (event) => {
  // cache: 'reload' skips the browser's HTTP cache (GitHub Pages allows 10
  // minutes), so a fresh deploy never caches yesterday's contacts.json.
  event.waitUntil(
    caches.open(CACHE).then((cache) => cache.addAll(ASSETS.map((url) => new Request(url, { cache: 'reload' })))),
  );
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim()),
  );
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET' || new URL(request.url).origin !== self.location.origin) return;
  // Store under the URL without its query, so Facebook's ?fbclid=... on every
  // shared link doesn't add another copy of the page to the cache.
  const url = new URL(request.url);
  url.search = '';
  event.respondWith(
    caches.open(CACHE).then(async (cache) => {
      const cached = await cache.match(request, { ignoreSearch: true });
      const refresh = fetch(request)
        .then((response) => {
          if (response.ok) cache.put(url.href, response.clone());
          return response;
        })
        .catch(() => undefined);
      if (cached) {
        event.waitUntil(refresh);
        return cached;
      }
      const fresh = await refresh;
      return fresh || (request.mode === 'navigate' ? cache.match('./') : Response.error());
    }),
  );
});
