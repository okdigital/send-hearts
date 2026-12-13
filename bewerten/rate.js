// Herzensspiele: Herzen & Kommentare. Gemeinsamer Teil für Startseite und Bewertungsseite.
// Server: challenge/bewertungen.sql (Supabase). Ohne Internet wird eine Bewertung gemerkt und später gesendet.
// localStorage: hs-rate-dev (zufälliger Geräteschlüssel), hs-rate-name (zuletzt benutzter Name),
//   hs-rate-info (Schnitt aller Spiele), hs-rate-out (noch nicht gesendete Bewertungen), hs-rate-mine (eigene Bewertungen)
(function () {
  "use strict";
  var C = window.HS_CHALLENGE || {};
  var TARGETS = [
    ["app", "Die App", "Herzensspiele allgemein"], ["hearts", "Send Hearts"], ["domino", "Domino"], ["pfeilwerk", "Pfeilwerk"],
    ["leitwerk", "Leitwerk"], ["gleisweichen", "Gleisweichen"], ["kletterwerk", "Kletterwerk"], ["community", "Community"]
  ];
  function get(k) { try { return localStorage.getItem(k); } catch (e) { return null; } }
  function put(k, v) { try { v == null ? localStorage.removeItem(k) : localStorage.setItem(k, v); } catch (e) {} }
  function json(k, d) { try { var v = JSON.parse(get(k)); return v == null ? d : v; } catch (e) { return d; } }
  function dev() {
    var d = get("hs-rate-dev");
    if (!/^[0-9a-f]{32}$/.test(d || "")) {
      var a = new Uint8Array(16); crypto.getRandomValues(a);
      d = Array.prototype.map.call(a, function (b) { return (b + 256).toString(16).slice(1); }).join("");
      put("hs-rate-dev", d);
    }
    return d;
  }
  var ready = !!(C.supabaseUrl && C.supabaseKey);
  // Ruft eine Funktion auf dem Server auf. Fehler: {net:true} ohne Verbindung, {missing:true} wenn bewertungen.sql fehlt.
  function rpc(fn, body) {
    if (!ready) return Promise.reject({ missing: true });
    var h = { "Content-Type": "application/json", apikey: C.supabaseKey };
    if (/^eyJ/.test(C.supabaseKey)) h.Authorization = "Bearer " + C.supabaseKey;
    return fetch(C.supabaseUrl.replace(/\/+$/, "") + "/rest/v1/rpc/" + fn, { method: "POST", headers: h, cache: "no-store", body: JSON.stringify(body || {}) })
      .then(function (r) {
        return r.json().catch(function () { return null; }).then(function (j) {
          if (!r.ok) throw (j && (j.code === "PGRST202" || j.code === "42883") ? { missing: true } : { status: r.status });
          return j;
        });
      }, function () { throw { net: true }; });
  }
  function info() { return json("hs-rate-info", {}); }
  function loadInfo() {
    return rpc("rating_info").then(function (j) { if (j && typeof j === "object") put("hs-rate-info", JSON.stringify(j)); return info(); });
  }
  function fmt(avg) { return (Math.round(avg * 10) / 10).toFixed(1).replace(".", ","); }
  function mine() { return json("hs-rate-mine", {}); }
  function setMine(t, m) { var all = mine(); if (m) all[t] = m; else delete all[t]; put("hs-rate-mine", JSON.stringify(all)); }
  // Bewertung senden. Ohne Internet: merken (hs-rate-out) und beim nächsten Öffnen senden.
  function submit(t, stars, name, body) {
    if (name) put("hs-rate-name", name);
    var out = json("hs-rate-out", {}); out[t] = { stars: stars, name: name, body: body }; put("hs-rate-out", JSON.stringify(out));
    setMine(t, { stars: stars, name: name, body: body, status: "out" });
    return send(t);
  }
  function send(t) {
    var out = json("hs-rate-out", {}), o = out[t];
    if (!o) return Promise.resolve({ ok: true });
    return rpc("rating_submit", { p_device: dev(), p_target: t, p_stars: o.stars, p_name: o.name || "", p_body: o.body || "" })
      .then(function (j) {
        var o2 = json("hs-rate-out", {}); delete o2[t]; put("hs-rate-out", JSON.stringify(o2));
        if (j && j.ok) setMine(t, { stars: o.stars, name: o.name, body: o.body, status: j.status });
        else setMine(t, null);
        return j || { ok: false };
      }, function (e) { if (e && e.net) return { ok: false, queued: true }; throw e; });
  }
  function flush() {
    var ts = Object.keys(json("hs-rate-out", {}));
    return ts.reduce(function (p, t) { return p.then(function () { return send(t).catch(function () {}); }); }, Promise.resolve());
  }
  window.HSRate = { TARGETS: TARGETS, ready: ready, dev: dev, rpc: rpc, info: info, loadInfo: loadInfo, fmt: fmt,
    mine: mine, setMine: setMine, submit: submit, flush: flush, get: get, put: put };
})();
