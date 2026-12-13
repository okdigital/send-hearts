// Herzensspiele: hält alle Spiele offline bereit.
// Neue Version veröffentlichen: VERSION hier UND in hs-update.js gleich hochzählen, NOTES kurz beschreiben.
const VERSION = "3.33";
const NOTES = "Neu: Herzen und Kommentare. Bewerte die App und jedes Spiel mit 0 bis 5 Herzen und schreib einen Kommentar.";
const CACHE = "herzensspiele-" + VERSION;
const FILES = ["./", "index.html", "hs-update.js", "manifest.webmanifest", "icon.svg", "icon-192.png", "icon-512.png",
  "vendor/qrcode.js", "vendor/jsQR.js", "challenge-config.js", "challenge/bedingungen.html", "challenge/admin.html", "hilfe/", "hilfe/index.html", "hearts/", "hearts/index.html", "domino/", "domino/index.html", "pfeilwerk/", "pfeilwerk/index.html", "leitwerk/", "leitwerk/index.html", "gleisweichen/", "gleisweichen/index.html", "kletterwerk/", "kletterwerk/index.html", "marktplatz/", "marktplatz/index.html", "bewerten/", "bewerten/index.html", "bewerten/rate.js", "bewerten/start.js",
  "fonts/barlow-latin-41c195.woff2", "fonts/barlow-latin-4f52d6.woff2", "fonts/barlow-latin-5cfda6.woff2", "fonts/barlow-latin-873972.woff2", "fonts/barlow-latin-ext-820d3f.woff2", "fonts/barlow-latin-ext-82b5af.woff2", "fonts/barlow-latin-ext-b3908b.woff2", "fonts/barlow-latin-ext-f87323.woff2", "fonts/bricolage-grotesque-latin-a97232.woff2", "fonts/bricolage-grotesque-latin-ext-a4fe79.woff2", "fonts/fonts.css", "fonts/inter-latin-567244.woff2", "fonts/inter-latin-ext-395290.woff2", "fonts/rubik-latin-ext-b7b482.woff2", "fonts/rubik-latin-f673d8.woff2"];

// Neue Version wird im Hintergrund geladen und wartet, bis der Spieler „Jetzt aktualisieren“ tippt.
self.addEventListener("install", e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES.map(f => new Request(f, { cache: "reload" })))));
});
self.addEventListener("message", e => {
  if (!e.data) return;
  if (e.data.type === "SKIP_WAITING") self.skipWaiting();
  if (e.data.type === "VERSION" && e.ports[0]) e.ports[0].postMessage({ version: VERSION, notes: NOTES });
});
self.addEventListener("activate", e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim()));
});
// Erst aus dem eigenen Speicher, damit alles offline geht. Fremde Adressen (z. B. Supabase) gehen direkt ins Netz.
self.addEventListener("fetch", e => {
  if (e.request.method !== "GET") return;
  if (new URL(e.request.url).origin !== location.origin) return;
  e.respondWith(caches.open(CACHE).then(c => c.match(e.request, { ignoreSearch: true }).then(hit => hit || fetch(e.request))));
});
