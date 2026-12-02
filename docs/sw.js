// ProgList PWA Service Worker - v2.3.58
const CACHE_NAME = 'proglist-pwa-v2.3.58';
const PRECACHE_ASSETS = [
  './',
  './index.html',
  './signin.html',
  './oauth-callback.html',
  './style.css?v=2.3.58',
  './app.js?v=2.3.58',
  './preview.png',
  './manifest.webmanifest',
  './icon.png',
  './icon-180.png',
  './icon-192.png',
  './icon-512.png'
];

// Install: Cache critical static assets and activate immediately
self.addEventListener('install', (event) => {
  self.skipWaiting();
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => {
      return cache.addAll(PRECACHE_ASSETS).catch((err) => {
        console.warn('[ProgList SW] Precache partial error:', err);
      });
    })
  );
});

// Activate: Clean up previous cache versions and claim clients immediately
self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((keys) => {
      return Promise.all(
        keys.map((key) => {
          if (key !== CACHE_NAME) {
            return caches.delete(key);
          }
        })
      );
    }).then(() => self.clients.claim())
  );
});

// Fetch: Network-First for same-origin PWA assets; never intercept Firebase Auth / Google OAuth / cross-origin requests
self.addEventListener('fetch', (event) => {
  if (event.request.method !== 'GET') return;

  let url;
  try {
    url = new URL(event.request.url);
  } catch (e) {
    return;
  }

  // Never intercept cross-origin requests or local API endpoints (Firebase Auth, OAuth exchange)
  if (url.origin !== self.location.origin || url.pathname.includes('/api/')) {
    return;
  }

  // Bypass Service Worker for video streaming and HTTP Range requests (Apple Safari HTTP 206 requirement)
  if (event.request.headers.get('range') || url.pathname.endsWith('.mp4')) {
    return;
  }

  // Network-First strategy: always revalidate fresh from server, fall back to cache when offline
  const networkFetch = (event.request.cache !== 'only-if-cached')
    ? fetch(event.request.url, { cache: 'no-cache', credentials: 'same-origin' })
    : fetch(event.request);

  event.respondWith(
    networkFetch
      .then((networkResponse) => {
        if (networkResponse && networkResponse.status === 200 && networkResponse.type === 'basic') {
          const clone = networkResponse.clone();
          caches.open(CACHE_NAME).then((cache) => cache.put(event.request, clone));
        }
        return networkResponse;
      })
      .catch(() => {
        return caches.match(event.request).then((cached) => {
          if (cached) return cached;
          if (event.request.mode === 'navigate') {
            return caches.match('./index.html') || caches.match('./');
          }
        });
      })
  );
});

// Listen for skip waiting messages from app
self.addEventListener('message', (event) => {
  if (event.data && event.data.type === 'SKIP_WAITING') {
    self.skipWaiting();
  }
});
