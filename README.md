# Herzensspiele

Spielesammlung für Handys: Send Hearts, Domino und Pfeilwerk. Die Mehrspieler-Spiele (2–4 Spieler) laufen im selben WLAN ganz ohne Internet. Die Handys verbinden sich, indem sie einen QR-Code scannen.

Spielen: https://okdigital.github.io/send-hearts/

- Einmal mit Internet öffnen und „Zum Startbildschirm hinzufügen“. Danach läuft alles offline.
- Neue Version veröffentlichen: in `sw.js` und `hs-update.js` dieselbe `VERSION` hochzählen (z. B. 1.3 → 1.4) und in `sw.js` bei `NOTES` kurz schreiben, was neu ist. Die Handys fragen dann „Jetzt aktualisieren?“.
- `pfeilwerk/` ist eine Kopie aus dem Pfeilwerk-Projekt. Neu übernehmen mit `python pfeilwerk-uebernehmen.py`.
- Challenges in Send Hearts (Friedrichstadt): „Inhouse-Challenge“ ohne Server (Runde über `houseRound`) und „Challenge accepted“ mit Server. Einstellungen in `challenge-config.js`, Einrichtung des Servers in `challenge/ANLEITUNG.md`. Ohne Einstellungen gibt es nur den Probelauf.
- Sicherheit: Alle Seiten haben eine Content-Security-Policy. Sie erlaubt nur eigene Dateien, Google-Schriften und Supabase (`*.supabase.co`). Neue fremde Adressen müssen dort ergänzt werden.
