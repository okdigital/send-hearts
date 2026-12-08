// Herzensspiele: Knopf „App teilen“ (Link teilen, kopieren oder QR-Code zeigen). Geht auch offline.
// Jedes Element mit data-hs-share öffnet den Dialog. Neben den ⌂-Knöpfen (a.hs-home, .top > a.home) wird er automatisch eingesetzt.
(function () {
  "use strict";
  var URL_APP = "https://herzensspiele.ok-digital.net/";
  var TEXT = "Schau mal: Herzensspiele, kleine Spiele für dich und deine Liebsten. Kostenlos, ohne Anmeldung und auch offline.";
  var me = document.currentScript && document.currentScript.src;
  var base = me ? me.replace(/hs-update\.js(\?.*)?$/, "") : "./";
  var ICON = '<svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 15V3"/><path d="M7 8l5-5 5 5"/><path d="M5 12v7a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-7"/></svg>';
  window.HS_SHARE_ICON = ICON;
  var css = ".hs-share{appearance:none;background:none;padding:0;cursor:pointer;color:inherit;line-height:1;vertical-align:middle}" +
    ".hs-share svg{display:block}" +
    "#hs-share-dlg{border:1px solid #ff4f7b;border-radius:20px;padding:0;background:#26172e;color:#f6eaf0;width:min(360px,calc(100% - 32px));box-shadow:0 20px 50px #000a;font:15px/1.45 system-ui,-apple-system,'Segoe UI',Roboto,sans-serif}" +
    "#hs-share-dlg::backdrop{background:#0d0810b3}" +
    "#hs-share-dlg .in{display:grid;gap:12px;padding:20px;justify-items:center;text-align:center}" +
    "#hs-share-dlg h2{margin:0;font-size:21px;font-weight:900;letter-spacing:-.01em}#hs-share-dlg h2 span{color:#ff4f7b}" +
    "#hs-share-dlg p{margin:0;font-size:14px;color:#d9c4d3}" +
    "#hs-share-dlg canvas{width:200px;height:200px;border-radius:14px;image-rendering:pixelated;background:#fff}" +
    "#hs-share-dlg .u{font:600 14px/1.3 ui-monospace,'SF Mono',Menlo,Consolas,monospace;color:#e8c36a;word-break:break-all;user-select:all}" +
    "#hs-share-dlg .r{display:flex;gap:8px;flex-wrap:wrap;justify-content:center;width:100%}" +
    "#hs-share-dlg button{appearance:none;border-radius:12px;padding:12px 15px;font:700 15px/1 system-ui,-apple-system,'Segoe UI',Roboto,sans-serif;cursor:pointer;border:1px solid #5a3b63;background:none;color:#f6eaf0;flex:1 1 auto}" +
    "#hs-share-dlg button.p{background:#ff4f7b;border-color:#ff4f7b;color:#2a0812}" +
    "#hs-share-dlg button:focus-visible{outline:2px solid #e8c36a;outline-offset:2px}" +
    "#hs-share-dlg .s{min-height:1.3em;font-size:14px;color:#e8c36a;font-weight:700}";
  function addCss() { if (document.getElementById("hs-share-css")) return; var st = document.createElement("style"); st.id = "hs-share-css"; st.textContent = css; document.head.append(st); }
  function loadQr(cb) {
    if (window.qrcode) return cb();
    var sc = document.createElement("script"); sc.src = base + "vendor/qrcode.js"; sc.onload = cb; sc.onerror = cb; document.head.append(sc);
  }
  function drawQr(canvas) {
    if (!window.qrcode) { canvas.hidden = true; return; }
    var q = window.qrcode(0, "M"); q.addData(URL_APP); q.make();
    var n = q.getModuleCount(), m = 3, sc = 8, g = canvas.getContext("2d");
    canvas.width = canvas.height = (n + m * 2) * sc;
    g.fillStyle = "#fff"; g.fillRect(0, 0, canvas.width, canvas.height); g.fillStyle = "#1a1020";
    for (var r = 0; r < n; r++) for (var k = 0; k < n; k++) if (q.isDark(r, k)) g.fillRect((k + m) * sc, (r + m) * sc, sc, sc);
  }
  function copy(status) {
    function ok() { status.textContent = "Link kopiert ♥"; }
    function fallback() {
      var t = document.createElement("textarea"); t.value = URL_APP; t.setAttribute("readonly", ""); t.style.cssText = "position:fixed;opacity:0";
      document.body.append(t); t.select();
      var done = false; try { done = document.execCommand("copy"); } catch (e) {}
      t.remove(); status.textContent = done ? "Link kopiert ♥" : "Bitte den Link oben markieren und kopieren.";
    }
    if (navigator.clipboard && window.isSecureContext) navigator.clipboard.writeText(URL_APP).then(ok, fallback); else fallback();
  }
  function open() {
    addCss();
    var d = document.getElementById("hs-share-dlg");
    if (!d) {
      d = document.createElement("dialog"); d.id = "hs-share-dlg"; d.setAttribute("aria-labelledby", "hs-share-t");
      var inn = document.createElement("div"); inn.className = "in";
      var h = document.createElement("h2"); h.id = "hs-share-t"; h.innerHTML = "Herzens<span>♥</span>spiele teilen";
      var p = document.createElement("p"); p.textContent = "Mit der Handykamera den Code scannen oder den Link weiterschicken.";
      var c = document.createElement("canvas"); c.setAttribute("role", "img"); c.setAttribute("aria-label", "QR-Code zur Adresse " + URL_APP);
      var u = document.createElement("div"); u.className = "u"; u.textContent = URL_APP.replace(/^https:\/\//, "").replace(/\/$/, "");
      var s = document.createElement("div"); s.className = "s"; s.setAttribute("aria-live", "polite");
      var r = document.createElement("div"); r.className = "r";
      if (navigator.share) {
        var sh = document.createElement("button"); sh.type = "button"; sh.className = "p"; sh.textContent = "Teilen …";
        sh.onclick = function () { navigator.share({ title: "Herzensspiele", text: TEXT, url: URL_APP }).catch(function () {}); };
        r.append(sh);
      }
      var cp = document.createElement("button"); cp.type = "button"; cp.textContent = "Link kopieren"; if (!navigator.share) cp.className = "p";
      cp.onclick = function () { copy(s); };
      var x = document.createElement("button"); x.type = "button"; x.textContent = "Schließen"; x.onclick = function () { d.close(); };
      r.append(cp, x);
      inn.append(h, p, c, u, s, r); d.append(inn);
      d.addEventListener("click", function (e) { if (e.target === d) d.close(); });
      document.body.append(d);
      loadQr(function () { drawQr(c); });
    }
    d.querySelector(".s").textContent = "";
    if (d.showModal) { if (!d.open) d.showModal(); } else d.setAttribute("open", "");
  }
  window.hsShare = open;
  document.addEventListener("click", function (e) {
    var t = e.target.closest && e.target.closest("[data-hs-share]");
    if (t) { e.preventDefault(); open(); }
  });
  function inject() {
    addCss();
    document.querySelectorAll("a.hs-home, .top > a.home").forEach(function (home) {
      var nx = home.nextElementSibling; if (nx && nx.hasAttribute("data-hs-share")) return;
      var b = document.createElement("button"); b.type = "button"; b.className = home.className + " hs-share";
      b.setAttribute("data-hs-share", ""); b.title = "App teilen"; b.setAttribute("aria-label", "App teilen"); b.innerHTML = ICON;
      home.after(b);
    });
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", inject); else inject();
})();

// Herzensspiele: Versionsnummer und Update-Frage. Wird von allen Seiten geladen.
// Neue Version veröffentlichen: VERSION hier UND in sw.js gleich hochzählen, NOTES in sw.js anpassen.
(function () {
  "use strict";
  var VERSION = "3.21";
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
