const scope = new URL(self.registration.scope);
const prefix = `flight-app:${encodeURIComponent(scope.pathname)}:`;
const buildCache = `${prefix}${version}`;

self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(buildCache);
    try {
      await cache.addAll(Object.entries(files).map(([file, integrity]) =>
        new Request(new URL(file, scope), {cache: 'reload', integrity})));
    } catch (error) {
      await caches.delete(buildCache);
      throw error;
    }
  })());
});

self.addEventListener('activate', event => {
  event.waitUntil((async () => {
    const names = await caches.keys();
    await Promise.all(names.filter(name =>
      name.startsWith(prefix) && name !== buildCache).map(name => caches.delete(name)));
    await self.clients.claim();
  })());
});

self.addEventListener('message', event => {
  if (event.data !== 'flight-offline-status' || !event.ports[0]) return;
  const reply = event.ports[0];
  event.waitUntil((async () => {
    try {
      if (!await caches.has(buildCache)) {
        reply.postMessage(false);
        return;
      }
      const cache = await caches.open(buildCache);
      reply.postMessage((await cache.keys()).length === Object.keys(files).length);
    } catch (error) {
      reply.postMessage(false);
    }
  })());
});

self.addEventListener('fetch', event => {
  const url = new URL(event.request.url);
  if (event.request.method !== 'GET' || url.origin !== scope.origin ||
      !url.pathname.startsWith(scope.pathname)) return;
  const path = url.pathname.slice(scope.pathname.length) || 'index.html';
  if (!Object.hasOwn(files, path)) return;
  const asset = new URL(path, scope);
  event.respondWith((async () => {
    const cache = await caches.open(buildCache);
    const response = await cache.match(asset);
    if (response) return response;
    try {
      const fresh = await fetch(new Request(asset, {integrity: files[path]}));
      if (fresh.ok) return fresh;
    } catch (error) {
      console.warn('Verified app asset unavailable:', asset.pathname, error);
    }
    return new Response('Verified app asset unavailable.', {status: 503});
  })());
});
