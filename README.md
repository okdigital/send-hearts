# Herzensspiele

Spielesammlung für Handys: Send Hearts, Domino und Pfeilwerk. Die Mehrspieler-Spiele (2–4 Spieler) laufen im selben WLAN ganz ohne Internet. Die Handys verbinden sich, indem sie einen QR-Code scannen.

Spielen: https://okdigital.github.io/send-hearts/

- Einmal mit Internet öffnen und „Zum Startbildschirm hinzufügen“. Danach läuft alles offline.
- Neue Version veröffentlichen: in `sw.js` und `hs-update.js` dieselbe `VERSION` hochzählen (z. B. 1.3 → 1.4) und in `sw.js` bei `NOTES` kurz schreiben, was neu ist. Die Handys fragen dann „Jetzt aktualisieren?“.
- `pfeilwerk/` ist eine Kopie aus dem Pfeilwerk-Projekt. Neu übernehmen mit `python pfeilwerk-uebernehmen.py`.
