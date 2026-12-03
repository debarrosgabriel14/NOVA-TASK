"""Run after flutter build web. Cache application files, never API replies."""
import hashlib
import json
import sys
from pathlib import Path

root = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / 'build/web'
files = sorted(p for p in root.rglob('*') if p.is_file() and p.name not in ('nova-sw.js', 'flutter_service_worker.js') and p.suffix != '.map')
version = hashlib.sha256(b''.join(hashlib.sha256(p.read_bytes()).digest() for p in files)).hexdigest()[:16]
urls = ['/' + p.relative_to(root).as_posix() for p in files]
worker = ''''use strict';
const CACHE = 'nova-web-VERSION';
const FILES = URLS;
self.addEventListener('install', event => event.waitUntil(caches.open(CACHE).then(cache => cache.addAll(FILES))));
self.addEventListener('activate', event => event.waitUntil((async () => {
  for (const key of await caches.keys()) {
    if ((key.startsWith('nova-web-') || key.startsWith('flutter-')) && key !== CACHE) await caches.delete(key);
  }
  await self.clients.claim();
})()));
self.addEventListener('fetch', event => {
  const url = new URL(event.request.url);
  if (event.request.method !== 'GET' || url.origin !== self.location.origin || url.pathname.startsWith('/api/')) return;
  const path = event.request.mode === 'navigate' ? '/index.html' : url.pathname;
  if (!FILES.includes(path)) return;
  event.respondWith(caches.open(CACHE).then(async cache => (await cache.match(path)) || fetch(event.request)));
});
'''.replace('VERSION', version).replace('URLS', json.dumps(urls))
(root / 'nova-sw.js').write_text(worker, encoding='utf-8')
print(f'Offline cache: {len(files)} files, version {version}')
