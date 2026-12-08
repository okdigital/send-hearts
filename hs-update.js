// Herzensspiele: Versionsnummer und Update-Frage. Wird von allen Seiten geladen.
// Neue Version veröffentlichen: VERSION hier UND in sw.js gleich hochzählen, NOTES in sw.js anpassen.
(function () {
  "use strict";
  var VERSION = "3.20";
  var me = document.currentScript && document.currentScript.src;
  var base = me ? me.replace(/hs-update\.js(\?.*)?$/, "") : "./";
  window.HS_VERSION = VERSION;
  // Adresszeile ohne „index.html“, damit kopierte und geteilte Links sauber aussehen.
  try {
    if (/^https?:$/.test(location.protocol) && /\/index\.html$/.test(location.pathname))
      history.replaceState(history.state, "", location.pathname.replace(/index\.html$/, "") + location.search + location.hash);
  } catch (e) {}

  function fill() {
    document.querySelectorAll("[data-hs-version]").forEach(function (n) { n.textContent = "Version " + VERSION; });
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", fill); else fill();

  function ask(worker, info) {
    if (document.getElementById("hs-update")) return;
    var box = document.createElement("div");
    box.id = "hs-update"; box.setAttribute("role", "dialog"); box.setAttribute("aria-label", "Update verfügbar");
    box.style.cssText = "position:fixed;left:50%;transform:translateX(-50%);bottom:calc(16px + env(safe-area-inset-bottom,0px));z-index:50;" +
      "width:min(440px,calc(100% - 32px));background:#26172e;color:#f6eaf0;border:1px solid #ff4f7b;border-radius:16px;padding:14px 16px;" +
      "box-shadow:0 10px 30px #0008;font:15px/1.4 system-ui,-apple-system,'Segoe UI',Roboto,sans-serif;display:grid;gap:10px";
    var t = document.createElement("div");
    t.innerHTML = "<b>Neue Version verfügbar ♥</b>";
    var p = document.createElement("div"); p.style.cssText = "font-size:14px;color:#d9c4d3";
    p.textContent = "Version " + (info && info.version ? info.version : "?") + " ist da (du hast " + VERSION + ")." +
      (info && info.notes ? " Neu: " + info.notes : "") +
      (document.body.dataset.hsGame === "multi" ? " Ein laufendes Spiel wird dabei beendet." : "");
    var row = document.createElement("div"); row.style.cssText = "display:flex;gap:8px;justify-content:flex-end;flex-wrap:wrap";
    var later = document.createElement("button"); later.type = "button"; later.textContent = "Später";
    var now = document.createElement("button"); now.type = "button"; now.textContent = "Jetzt aktualisieren";
    var bs = "appearance:none;border-radius:11px;padding:10px 14px;font:700 14px/1 inherit;cursor:pointer;";
    later.style.cssText = bs + "background:none;color:#f6eaf0;border:1px solid #5a3b63";
    now.style.cssText = bs + "background:#ff4f7b;color:#2a0812;border:0";
    later.onclick = function () { box.remove(); try { sessionStorage.setItem("hs-later", info && info.version || "1"); } catch (e) {} };
    now.onclick = function () { window.__hsUpdating = true; now.disabled = true; now.textContent = "Lädt …"; worker.postMessage({ type: "SKIP_WAITING" }); };
    row.append(later, now); box.append(t, p, row); document.body.append(box);
  }
  function askVersion(worker, cb) {
    try {
      var ch = new MessageChannel(), done = false;
      ch.port1.onmessage = function (e) { done = true; cb(e.data || {}); };
      worker.postMessage({ type: "VERSION" }, [ch.port2]);
      setTimeout(function () { if (!done) cb({}); }, 1500);
    } catch (e) { cb({}); }
  }
  function offer(worker) {
    if (!worker || !navigator.serviceWorker.controller) return; // erste Installation: nichts fragen
    askVersion(worker, function (info) {
      var skipped = null; try { skipped = sessionStorage.getItem("hs-later"); } catch (e) {}
      if (skipped && skipped === (info.version || "1") && !window.__hsManual) return;
      if (info.version && info.version === VERSION) return;
      ask(worker, info);
    });
  }

  var reg = null;
  window.hsCheckUpdate = function (report) {
    if (!reg) { report && report("Updates gibt es nur in der installierten Web-App."); return; }
    window.__hsManual = true;
    report && report("Suche nach Updates …");
    reg.update().then(function () {
      setTimeout(function () {
        if (reg.waiting) { offer(reg.waiting); report && report(""); }
        else if (reg.installing) report && report("Neue Version wird geladen …");
        else report && report("Du hast die neueste Version.");
      }, 600);
    }).catch(function () { report && report("Keine Verbindung. Versuch es mit Internet nochmal."); });
  };

  if (!("serviceWorker" in navigator) || !window.isSecureContext) return;
  var reloading = false;
  // Nur neu laden, wenn der Spieler das Update bestätigt hat (nicht bei der allerersten Installation).
  navigator.serviceWorker.addEventListener("controllerchange", function () { if (reloading || !window.__hsUpdating) return; reloading = true; location.reload(); });
  navigator.serviceWorker.register(base + "sw.js", { scope: base }).then(function (r) {
    reg = r;
    if (r.waiting) offer(r.waiting);
    r.addEventListener("updatefound", function () {
      var w = r.installing; if (!w) return;
      w.addEventListener("statechange", function () { if (w.state === "installed") offer(w); });
    });
    var check = function () { if (navigator.onLine !== false) r.update().catch(function () {}); };
    check();
    document.addEventListener("visibilitychange", function () { if (document.visibilityState === "visible") check(); });
  }).catch(function () {});
})();
