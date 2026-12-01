// Carnet de Rouille — service worker: app shell offline + map tiles cache
const SHELL_CACHE = "rouille-shell-v2";
const TILE_CACHE = "rouille-tiles";
const TILE_MAX = 6000;
const SHELL = [
  "./",
  "./index.html",
  "./manifest.webmanifest",
  "./icon-180.png",
  "./icon-192.png",
  "./icon-512.png",
  "./config.js",
  "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2.45.4/dist/umd/supabase.min.js",
  "https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.js",
  "https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.css"
];
const TILE_HOSTS = ["wmts.geo.admin.ch", "tile.openstreetmap.org"];

self.addEventListener("install", (e) => {
  e.waitUntil(caches.open(SHELL_CACHE).then((c) => c.addAll(SHELL)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (e) => {
  e.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== SHELL_CACHE && k !== TILE_CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

let puts = 0;
async function trimTiles() {
  const c = await caches.open(TILE_CACHE);
  const keys = await c.keys();
  if (keys.length > TILE_MAX) {
    for (const k of keys.slice(0, keys.length - TILE_MAX)) await c.delete(k);
  }
}

async function tileFirst(req) {
  const c = await caches.open(TILE_CACHE);
  const hit = await c.match(req.url);
  if (hit) return hit;
  try {
    const res = await fetch(req);
    if (res.ok) {
      c.put(req.url, res.clone());
      if (++puts % 200 === 0) trimTiles();
    }
    return res;
  } catch (err) {
    return new Response("", { status: 504 });
  }
}

async function staleWhileRevalidate(req) {
  const c = await caches.open(SHELL_CACHE);
  const hit = await c.match(req);
  const net = fetch(req).then((res) => {
    if (res && (res.ok || res.type === "opaque")) c.put(req, res.clone());
    return res;
  }).catch(() => hit);
  return hit || net;
}

async function networkFirstPage(req) {
  const c = await caches.open(SHELL_CACHE);
  try {
    const res = await fetch(req);
    if (res.ok) c.put("./index.html", res.clone());
    return res;
  } catch (err) {
    return (await c.match("./index.html")) || (await c.match("./")) || new Response("Hors ligne", { status: 503 });
  }
}

self.addEventListener("fetch", (e) => {
  const req = e.request;
  if (req.method !== "GET") return;
  const url = new URL(req.url);
  if (TILE_HOSTS.includes(url.hostname)) { e.respondWith(tileFirst(req)); return; }
  if (req.mode === "navigate") { e.respondWith(networkFirstPage(req)); return; }
  if (url.origin === self.location.origin && url.pathname.endsWith("/config.js")) {
    e.respondWith(fetch(req).then((res) => { caches.open(SHELL_CACHE).then((c) => c.put(req, res.clone())); return res; })
      .catch(() => caches.match(req)));
    return;
  }
  if (url.origin === self.location.origin || url.hostname === "cdnjs.cloudflare.com" || url.hostname === "cdn.jsdelivr.net" ||
      url.hostname === "fonts.googleapis.com" || url.hostname === "fonts.gstatic.com") {
    e.respondWith(staleWhileRevalidate(req));
  }
});
