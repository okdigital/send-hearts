// Herzensspiele: Herzen & Kommentare auf der Startseite.
// Setzt auf jede Spielkarte ein kleines „♥ 4,6 (23)“ (Link zur Bewertung) und unter die Spiele die Zeile „App bewerten“.
// Ohne Internet gilt der zuletzt geladene Stand (hs-rate-info).
(function () {
  "use strict";
  var R = window.HSRate; if (!R) return;
  var MAP = { hearts: "hearts", domino: "domino", pfeilwerk: "pfeilwerk", leitwerk: "leitwerk", gleisweichen: "gleisweichen", kletterwerk: "kletterwerk", marktplatz: "community" };
  var css = ".gw{position:relative;display:grid}" +
    ".gw .game h2{padding-right:92px}" +
    ".rchip{position:absolute;top:10px;right:10px;display:inline-flex;align-items:center;gap:4px;padding:6px 9px;border-radius:999px;font:700 12.5px/1 system-ui,-apple-system,'Segoe UI',Roboto,sans-serif;" +
    "text-decoration:none;color:#fff;background:#00000059;border:1px solid #ffffff33;backdrop-filter:blur(4px)}" +
    ".rchip b{color:#ff4f7b;font-weight:900}.g-pfeil+.rchip{background:#ffffffcc;color:#1C2733;border-color:#1c273326}" +
    ".rchip:hover{background:#00000080}.g-pfeil+.rchip:hover{background:#fff}" +
    ".rchip:focus-visible,.ratebar:focus-visible{outline:2px solid #e8c36a;outline-offset:2px}" +
    ".ratebar{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:14px 16px;border-radius:18px;text-decoration:none;color:#f6eaf0;" +
    "border:1px solid #ff4f7b;background:linear-gradient(150deg,#3a1f33,#1d1626)}" +
    ".ratebar span{display:grid;gap:2px}.ratebar strong{font-size:16px}.ratebar small{font-size:13px;color:#b9a3b5}" +
    ".ratebar em{flex:none;font-style:normal;font-weight:700;background:#ff4f7b;color:#fff;border-radius:12px;padding:9px 13px}";
  function chipText(a, s) {
    a.textContent = "";
    var h = document.createElement("b"); h.textContent = "♥"; a.append(h);
    a.append(document.createTextNode(s && s.n ? " " + R.fmt(+s.avg) + " (" + s.n + ")" : " Bewerten"));
  }
  function build() {
    var nav = document.querySelector(".games"); if (!nav || nav.querySelector(".rchip")) return;
    var st = document.createElement("style"); st.textContent = css; document.head.append(st);
    var inf = R.info(), chips = [];
    Array.prototype.slice.call(nav.querySelectorAll("a.game")).forEach(function (g) {
      var m = /^([a-z]+)\//.exec(g.getAttribute("href") || ""), t = m && MAP[m[1]]; if (!t) return;
      var w = document.createElement("div"); w.className = "gw"; g.before(w); w.append(g);
      var a = document.createElement("a"); a.className = "rchip"; a.href = "bewerten/index.html#" + t;
      var name = (g.querySelector("h2") || {}).textContent || "";
      a.setAttribute("aria-label", name + " bewerten"); chipText(a, inf[t]); w.append(a); chips.push([a, t]);
    });
    var bar = document.createElement("a"); bar.className = "ratebar"; bar.href = "bewerten/index.html#app";
    var sp = document.createElement("span"), s1 = document.createElement("strong"), s2 = document.createElement("small"), em = document.createElement("em");
    s1.textContent = "Wie gefallen dir die Herzensspiele?"; em.textContent = "♥ Bewerten";
    function barText(i) { var s = i.app; s2.textContent = s && s.n ? "♥ " + R.fmt(+s.avg) + " von 5 · " + s.n + (s.n == 1 ? " Bewertung" : " Bewertungen") + " · Kommentare lesen" : "Vergib 0 bis 5 Herzen und schreib uns einen Kommentar."; }
    barText(inf); sp.append(s1, s2); bar.append(sp, em); nav.after(bar);
    if (R.ready) R.flush().then(function () { return R.loadInfo(); }).then(function (i) {
      chips.forEach(function (c) { chipText(c[0], i[c[1]]); }); barText(i);
    }, function () {});
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", build); else build();
})();
