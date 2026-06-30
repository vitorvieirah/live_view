const CACHE_NAME = 'mem-live-v1';
const ASSETS = [
    '/',
    '/home.html',
    '/view_cantor_v4.html',
    '/view_keys_v2.1.html',
    '/qr.html',
    '/manifest.json',
    '/register-sw.js'
];

// Instalação: Salva os arquivos no cache
self.addEventListener('install', (e) => {
    e.waitUntil(caches.open(CACHE_NAME).then(cache => cache.addAll(ASSETS)));
});

// Interceptação: Sempre serve a versão do cache (ideal para instabilidade)
self.addEventListener('fetch', (e) => {
    e.respondWith(caches.match(e.request).then(response => response || fetch(e.request)));
});