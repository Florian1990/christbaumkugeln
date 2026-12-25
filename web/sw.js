// Keeps one complete version of the game on the device, for playing offline. tools/build_web.sh
// fills in VERSION and FILES (name -> SHA-256). A new version is downloaded in the background and
// stays out of the way until start.js switches to it.

const VERSION = '@VERSION@';
const FILES = {/*@FILES@*/};
const PREFIX = 'christbaumkugeln-';  // other pages of the same host have caches, too

const key = (file) => new URL(`${file}?${encodeURIComponent(FILES[file])}`, registration.scope).href;

/** Checked, so that files of two versions never mix while a new one is being published. */
async function load(file) {
  const kept = await caches.match(key(file));  // the same as in the version before
  if (kept) return kept;
  const integrity = `sha256-${FILES[file]}`;
  let response = await fetch(file, { integrity }).catch(() => null);
  response ??= await fetch(key(file), { integrity, cache: 'reload' });
  if (!response.ok) throw new Error(`${file}: ${response.status}`);
  return response;
}

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(PREFIX + VERSION);
    await Promise.all(Object.keys(FILES).map(async (file) => cache.put(key(file), await load(file))));
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    for (const name of await caches.keys()) {
      if (name.startsWith(PREFIX) && name !== PREFIX + VERSION) await caches.delete(name);
    }
    await clients.claim();
  })());
});

self.addEventListener('message', (event) => {
  if (event.data === 'activate') skipWaiting();
});

self.addEventListener('fetch', (event) => {
  const url = event.request.url.split(/[?#]/)[0];
  const file = url.slice(registration.scope.length) || 'index.html';
  if (event.request.method === 'GET' && url.startsWith(registration.scope) && Object.hasOwn(FILES, file)) {
    event.respondWith(caches.match(key(file)).then((kept) => kept ?? fetch(event.request)));
  }
});
