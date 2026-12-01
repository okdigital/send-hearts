# Challenges in Send Hearts

Im Menü gibt es zwei Varianten:

- **🏠 Inhouse-Challenge**: ohne Server, ohne Anmeldung, sofort nutzbar. Alle bekommen dieselbe Bootsaufstellung.
  Am Ende zeigt die App einen Ergebniscode mit Name und Herzen, den man per WhatsApp schickt oder vorzeigt.
  Du prüfst ihn in der App unter „Ergebniscode prüfen“ und kürst den Gewinner selbst.
  Neue Runde mit neuer Aufstellung: in `challenge-config.js` `houseRound` ändern (z. B. `"2"`) und Version hochzählen.
  Optional `housePrize` und `houseEnds` eintragen. Der Code ist nicht einfach abzutippen oder zu ändern,
  wer sich mit Technik auskennt, könnte ihn aber fälschen oder die Boote im Code nachsehen. Pro Handy gibt es einen Versuch;
  wer die App-Daten löscht, kann neu anfangen.
- **🏆 Challenge accepted**: die offizielle Variante mit Anmeldung (Name und E-Mail) und Bestenliste. Sie braucht den Server unten.

# Challenge accepted: was du selbst einrichten musst

Die App ist fertig. Solange `challenge-config.js` leer ist, gibt es in Send Hearts unter
„🏆 Challenge accepted“ nur den **Probelauf** (zählt nicht). Damit echte Ergebnisse
gespeichert werden, brauchst du einen kostenlosen Supabase-Zugang. Das dauert etwa 20 Minuten.

## 1. Supabase-Projekt anlegen
1. Auf https://supabase.com mit deinem Konto anmelden (am besten mit Zwei-Faktor-Anmeldung).
2. **New project** anlegen. Name z. B. `herzensspiele`. Ein sicheres Datenbank-Passwort vergeben und gut aufheben.
3. Bei **Region** „Central EU (Frankfurt)“ wählen. Das ist wichtig für den Datenschutz.

## 2. Datenbank einrichten
1. Links **SQL Editor** öffnen, **New query**.
2. Den ganzen Inhalt von `challenge/supabase-setup.sql` hineinkopieren.
3. Ganz unten Titel und Ende der ersten Runde anpassen:
   `select challenge_private.new_round('Challenge accepted: Friedrichstadt', '2026-12-31 23:59+01', 1);`
   (`+01` = deutsche Winterzeit, `+02` = Sommerzeit).
4. **Run**. Unten sollte eine Zahl erscheinen (die Nummer der Runde).

Die Flotte des Computers wird dabei in der Datenbank zufällig erzeugt. Sie steht nirgends
im Code und nicht auf GitHub, und auch du siehst sie nur, wenn du gezielt nachschaust.

## 3. Schlüssel eintragen
1. In Supabase **Project Settings → API** (oder **API Keys**) öffnen.
2. **Project URL** kopieren (sieht aus wie `https://abcdefgh.supabase.co`).
3. Den **öffentlichen** Schlüssel kopieren: „anon public“ oder „publishable“.
   **Niemals** den `service_role`- oder `secret`-Schlüssel verwenden. Der darf alles und gehört nicht in die App.
4. In `challenge-config.js` eintragen: `supabaseUrl`, `supabaseKey`, dazu `organizer`
   (dein Name und Anschrift), `contact` (E-Mail), `prize`, `endsText`, `termsDate`.

Der öffentliche Schlüssel darf auf GitHub stehen. Mit ihm kann man nur die fünf
Challenge-Funktionen aufrufen, nicht die Tabellen lesen.

## 4. Rechtliches prüfen lassen
- `challenge/bedingungen.html` enthält **Entwürfe** für Teilnahmebedingungen und Datenschutzhinweis.
  Bitte von jemandem prüfen lassen, der sich damit auskennt (z. B. Verbraucherzentrale oder Anwalt).
- In Supabase unter **Organization → Legal Documents** den Vertrag zur Auftragsverarbeitung (DPA) abschließen.
- Gewinnspiele mit Sachpreisen sind für Privatleute meist unkompliziert. Bei teuren Preisen oder
  wenn es um Werbung für ein Geschäft geht, gelten strengere Regeln.

## 5. Veröffentlichen
Dateien wie gewohnt auf GitHub hochladen. Wenn du nur `challenge-config.js` änderst,
trotzdem `VERSION` in `sw.js` **und** `hs-update.js` hochzählen, sonst sehen installierte Apps
die neue Einstellung nicht.

Nutzt du für Supabase eine eigene Domain statt `*.supabase.co`, musst du sie in allen
HTML-Dateien in der Zeile `Content-Security-Policy` bei `connect-src` ergänzen.

## 6. Gewinner ermitteln
Im SQL Editor:

```sql
select name, email, shots, finished_at, finished_at - created_at as dauer
from challenge_private.challenge_entry
where round_id = 1 and finished_at is not null
order by shots, finished_at
limit 20;
```

Plausibel prüfen, bevor du jemanden benachrichtigst:
- **31 Herzen** ist das absolute Minimum (jedes Bootsfeld genau einmal, kein Fehlschuss).
  Wer bei 31 oder knapp darüber liegt, kannte die Boote wahrscheinlich.
- Sehr kurze **dauer** (unter etwa einer Minute) spricht für ein Programm.
- Viele Anmeldungen mit ähnlichen Namen oder E-Mails sprechen für Mehrfachteilnahme.

Die Herzen zählt immer der Server. Die App kann keine eigene Zahl melden.

## 7. Neue Runde
```sql
select challenge_private.new_round('Challenge Januar', '2027-01-31 23:59+01', 1);
```
Die alte Runde wird beendet, ihre Ergebnisse bleiben bis zum Löschen gespeichert.
Mit einer größeren Zahl am Ende (z. B. `20`) bekommt jede Person zufällig eine von 20 Flotten.
Dann bringt es nichts, Bootspositionen weiterzusagen, dafür hat nicht mehr jeder genau dieselbe Aufgabe.

## 8. Daten löschen (spätestens 3 Monate nach dem Ende)
```sql
delete from challenge_private.challenge_entry where round_id = 1;
```
Einzelne Person auf Wunsch löschen:
```sql
delete from challenge_private.challenge_entry where lower(email) = lower('name@example.org');
```

## Grenzen
- Die E-Mail-Adresse wird nicht bestätigt. Wer mehrere Adressen hat, könnte mehrmals spielen.
  Dagegen helfen nur die Teilnahmebedingungen und deine Prüfung vor der Gewinnvergabe.
- Bei einer Flotte für alle können Teilnehmende sich die Bootspositionen verraten (siehe Punkt 7).
- Wer die App-Daten im Browser löscht, kann sein angefangenes Spiel nicht fortsetzen.
  Du kannst den Eintrag dann löschen (Punkt 8), damit die Person neu anfangen kann.
