// SCALA TRANSPORTES · guarda la app en el celular para abrir rápido y gastar pocos datos.
// La página siempre se pide primero a internet (así está siempre actualizada);
// si no hay señal, se abre la copia guardada. La librería y los íconos se guardan una vez.
// Al publicar cambios grandes, suba el número de VERSION.
const VERSION = "scala-v2";
const BASE = ["./", "index.html", "config.js", "js/supabase.js", "manifest.webmanifest",
  "icons/icon-192.png", "icons/icon-512.png", "icons/icon-180.png"];

self.addEventListener("install", e => {
  e.waitUntil(caches.open(VERSION).then(c => c.addAll(BASE)).then(() => self.skipWaiting()));
});
self.addEventListener("activate", e => {
  e.waitUntil(caches.keys()
    .then(ks => Promise.all(ks.filter(k => k !== VERSION).map(k => caches.delete(k))))
    .then(() => self.clients.claim()));
});
self.addEventListener("fetch", e => {
  const r = e.request, u = new URL(r.url);
  if (r.method !== "GET" || u.origin !== location.origin) return; // la base de datos nunca se guarda aquí
  const fija = /\/js\/|\/icons\//.test(u.pathname);
  if (fija) {
    e.respondWith(caches.match(r).then(c => c || fetch(r).then(res => {
      const copia = res.clone(); caches.open(VERSION).then(ca => ca.put(r, copia)); return res;
    })));
  } else {
    e.respondWith(fetch(r).then(res => {
      if (res.ok) { const copia = res.clone(); caches.open(VERSION).then(ca => ca.put(r, copia)); }
      return res;
    }).catch(() => caches.match(r).then(c => c || caches.match("index.html"))));
  }
});
