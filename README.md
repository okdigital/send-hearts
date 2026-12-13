# Herzensspiele

Spielesammlung für Handys: Send Hearts, Domino, Pfeilwerk, Leitwerk, Gleisweichen und Kletterwerk. Die Mehrspieler-Spiele (2–4 Spieler) laufen im selben WLAN ganz ohne Internet. Die Handys verbinden sich, indem sie einen QR-Code scannen.

Spielen: https://herzensspiele.ok-digital.net/ (eigene Domain, Datei `CNAME`; die alte Adresse okdigital.github.io/send-hearts leitet automatisch weiter)
- Link-Vorschau beim Teilen (WhatsApp & Co.): Die Seiten zeigen immer auf `og-image.jpg` (1200×630). Davon gibt es zwei Fassungen: `og-image-allgemein.jpg` und `og-image-challenge.jpg` (mit Friedrichstadt-Störer). Die GitHub-Action `.github/workflows/link-vorschau.yml` fragt einmal am Tag bei Supabase, ob eine Challenge läuft, und kopiert das passende Bild auf `og-image.jpg`. Von Hand: GitHub > Actions > Link-Vorschau > Run workflow, oder die passende Datei selbst auf `og-image.jpg` kopieren. Die Texte stehen im Kopf jeder Seite zwischen `<!-- Link-Vorschau -->` und `<!-- /Link-Vorschau -->`.
- Weil die Action selbst Änderungen hochlädt: vor dem eigenen Arbeiten immer erst `git pull`.
- Logo: `logo/herzensspiele-logo.svg` (helle Schrift für dunklen Grund) und `logo/herzensspiele-logo-dunkel.svg` (für hellen Grund), dazu PNG mit 2000 px Breite. Schrift ist Inter Display Black (SIL Open Font License), als Pfade eingebettet. Text-Schreibweise: „Herzens♥spiele“, Herz in #ff4f7b.

- Einmal mit Internet öffnen und „Zum Startbildschirm hinzufügen“. Danach läuft alles offline.
- Neue Version veröffentlichen: in `sw.js` und `hs-update.js` dieselbe `VERSION` hochzählen (z. B. 1.3 → 1.4) und in `sw.js` bei `NOTES` kurz schreiben, was neu ist. Die Handys fragen dann „Jetzt aktualisieren?“.
- `pfeilwerk/` ist eine Kopie aus dem Pfeilwerk-Projekt. Neu übernehmen mit `python pfeilwerk-uebernehmen.py`.
- „Challenge accepted“ in Send Hearts (Friedrichstadt): Einstellungen in `challenge-config.js`, Einrichtung des Servers in `challenge/ANLEITUNG.md`. Ohne Einstellungen gibt es nur den Probelauf.
- Marketplace (`marktplatz/`): Memory, Schiebepuzzles und Kartenspiele aus dem [micr|ok] Spiele-Ersteller. Katalog und Spiele kommen von `https://spiele.ok-digital.net/api/marktplatz`. Die Spiele laufen in einem abgeschotteten iframe (`sandbox` ohne `allow-same-origin`) und werden mit „Offline merken“ in IndexedDB gespeichert. Diese Seite erlaubt zusätzlich `spiele.ok-digital.net` in ihrer CSP.
- Sicherheit: Alle Seiten haben eine Content-Security-Policy. Sie erlaubt nur eigene Dateien und Supabase (`*.supabase.co`). Neue fremde Adressen müssen dort ergänzt werden. Schriften liegen lokal in `fonts/` (fonts.css, SIL Open Font License), nie von Google Fonts laden.
