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
   `select challenge_private.new_round('Challenge accepted: Friedrichstadt', '2027-03-01 23:59+01', 1);`
   (`+01` = deutsche Winterzeit, `+02` = Sommerzeit).
4. **Run**. Unten sollte eine Zahl erscheinen (die Nummer der Runde).
5. Danach gleich den Admin-Zugang einrichten (Punkt 7), dann legst du künftige Runden in der App an.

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
where round_id = 1 and finished_at is not null  -- Nummer der Runde steht in der Verwaltung (#1, #2 …)
order by shots, finished_at
limit 20;
```

Plausibel prüfen, bevor du jemanden benachrichtigst:
- **31 Versuche** ist das absolute Minimum (jedes Bootsfeld genau einmal, kein Herz daneben).
  Wer bei 31 oder knapp darüber liegt, kannte die Boote wahrscheinlich.
- Sehr kurze **dauer** (unter etwa einer Minute) spricht für ein Programm.
- Viele Anmeldungen mit ähnlichen Namen oder E-Mails sprechen für Mehrfachteilnahme.

Die Versuche zählt immer der Server. Die App kann keine eigene Zahl melden.

## 7. Neue Runde: in der App (Admin-Zugang)
Neue Challenges legst du direkt in der App an, ohne SQL. Dafür einmalig einrichten:

1. In Supabase **SQL Editor → New query** öffnen, den ganzen Inhalt von `challenge/admin.sql`
   hineinkopieren und **Run** drücken.
2. **Neue** Abfrage öffnen und dein Admin-Passwort setzen (mindestens 16 Zeichen, am besten ein langer Satz):
   ```sql
   select challenge_private.set_admin_token('hier-dein-langes-geheimes-passwort');
   ```
   **Run**, danach diese Abfrage im SQL Editor löschen. Das Passwort gut aufheben (z. B. im Passwort-Manager).
   Es steht nirgends in der App und nicht auf GitHub. Die Datenbank speichert nur einen Prüfwert.

Danach öffnest du die Verwaltung unter **`…/challenge/admin.html`**
(z. B. `https://herzensspiele.ok-digital.net/challenge/admin.html`). Sie ist nirgends verlinkt. Dort kannst du:
- **Neue Challenge anlegen:** Titel, Ende, Gewinn und Anzahl Flotten. Sie startet sofort, eine laufende wird beendet.
- **Laufende Runde ändern:** Titel, Ende (z. B. verlängern) und Gewinn.
- **Runde sofort beenden.**
- Alle Runden mit Anzahl der Anmeldungen sehen.

Gewinn und Ende kommen jetzt vom Server. Startseiten-Banner, Challenge-Seite und Teilnahmebedingungen zeigen
automatisch die Werte der laufenden Runde. `prize`, `endsText` und `endsAt` in `challenge-config.js` gelten nur noch,
solange der Server nicht erreichbar ist oder bei der Runde kein Gewinn eingetragen ist. Nach dem Ende verschwindet
das Banner von selbst.

Schutz gegen Raten: Jeder falsche Versuch dauert 1 Sekunde. Nach 10 falschen Versuchen in 15 Minuten ist der
Admin-Zugang 15 Minuten lang gesperrt, auch für dich. Wer sofort wieder hinein will, setzt das Passwort
wie in Schritt 2 neu, das hebt die Sperre auf. Passwort vergessen? Ebenfalls einfach neu setzen.

Wichtig: Prüf bei einer neuen Runde, ob die Teilnahmebedingungen noch passen (Veranstalter, Mindestalter, Stand).

Mit SQL geht es weiterhin:
```sql
select challenge_private.new_round('Challenge Januar', '2027-01-31 23:59+01', 1);
```
Die alte Runde wird beendet, ihre Ergebnisse bleiben bis zum Löschen gespeichert.
Mit einer größeren Zahl an Flotten (z. B. `20`) bekommt jede Person zufällig eine von 20 Flotten.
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

## 9. Pfeilwerk-Bestenliste online
Pfeilwerk hat eine Bestenliste pro Level (🏆 oben neben der Levelanzeige). Auf dem Gerät klappt sie immer, auch offline.
Wer möchte, kann ein Ergebnis zusätzlich **online hochladen**. Die App erklärt vorher, dass Name und Ergebnis
öffentlich erscheinen, und sendet erst nach dem zweiten Tippen „Ja, öffentlich hochladen“. Ohne das wird nichts gesendet.

Einrichten (einmalig, etwa 2 Minuten, gleiches Supabase-Projekt wie die Challenge):
1. In Supabase **SQL Editor → New query** öffnen.
2. Den ganzen Inhalt von `challenge/pfeilwerk-bestenliste.sql` hineinkopieren und **Run** drücken.

Gespeichert werden nur Spitzname, Level, Zeit, übrige Leben und Umpark-Züge. Keine E-Mail.
Die Zeiten meldet die App selbst, sie lassen sich also fälschen. Für ein Gewinnspiel taugt die Liste deshalb nicht.

Einträge löschen (z. B. bei unpassenden Namen oder auf Wunsch):
```sql
delete from pfeilwerk_private.score where name = 'Spitzname';
```

## 10. Leitwerk-Bestenliste online
Leitwerk hat ebenfalls eine Bestenliste pro Level (🏆 oben). Sie funktioniert genauso wie bei Pfeilwerk:
auf dem Gerät immer, online nur nach ausdrücklichem „Ja, öffentlich hochladen“. Schneller zählt zuerst, dann weniger Drehungen.

Einrichten (einmalig, gleiches Supabase-Projekt):
1. In Supabase **SQL Editor → New query** öffnen.
2. Den ganzen Inhalt von `challenge/leitwerk-bestenliste.sql` hineinkopieren und **Run** drücken.

Einträge löschen:
```sql
delete from leitwerk_private.score where name = 'Spitzname';
```

## 11. Gleisweichen-Bestenliste online
Gleisweichen hat ebenfalls eine Bestenliste pro Level (🏆 oben). Sie funktioniert wie bei Pfeilwerk und Leitwerk:
auf dem Gerät immer, online nur nach ausdrücklichem „Ja, öffentlich hochladen“.
Weniger Fehler zählen zuerst, dann die Zeit, dann weniger Weichenstellungen.

Einrichten (einmalig, gleiches Supabase-Projekt):
1. In Supabase **SQL Editor → New query** öffnen.
2. Den ganzen Inhalt von `challenge/gleisweichen-bestenliste.sql` hineinkopieren und **Run** drücken.

Einträge löschen:
```sql
delete from gleisweichen_private.score where name = 'Spitzname';
```

## 12. Nachricht an alle (Banner auf der Startseite)

1. In Supabase **SQL Editor → New query** öffnen, den ganzen Inhalt von `challenge/news.sql` einfügen und **Run** drücken (einmalig, mehrfaches Ausführen schadet nicht). Voraussetzung: Punkt 7 (`admin.sql`) ist erledigt.
2. `challenge/admin.html` öffnen und mit dem Admin-Passwort anmelden. Ganz oben steht „Nachricht an alle“.
3. Text eingeben, optional Link (mit `https://`), Knopftext und Ablaufdatum, dann **Veröffentlichen**.
4. Die App zeigt die Nachricht beim nächsten Öffnen mit Internet oben auf der Startseite, über dem Friedrichstadt-Banner. Wer sie mit × wegtippt, sieht sie nicht wieder. Eine neue Nachricht erscheint bei allen neu.
5. **Zurückziehen** blendet sie beim nächsten Öffnen mit Internet überall aus.

## 13. Herzen & Kommentare (ab Version 3.33)

1. In Supabase **SQL Editor → New query** öffnen, den ganzen Inhalt von `challenge/bewertungen.sql` einfügen und **Run** drücken (einmalig, mehrfaches Ausführen schadet nicht). Voraussetzung: Punkt 7 (`admin.sql`) ist erledigt.
2. Ab dann zeigt die Startseite auf jeder Spielkarte „♥ Bewerten“ bzw. den Schnitt (z. B. „♥ 4,6 (23)“) und unter den Spielen die Zeile „Wie gefallen dir die Herzensspiele?“. Beides führt zur Seite `bewerten/`.
3. Herzen zählen sofort. Der **erste Kommentar** eines Geräts wartet auf Freigabe: `challenge/admin.html` öffnen, anmelden, Abschnitt „Herzen & Kommentare“.
   - **Freigeben**: Kommentar erscheint, und alle weiteren Kommentare dieses Geräts erscheinen künftig sofort.
   - **Ablehnen / Ausblenden**: Kommentar ist weg, die Herzen zählen weiter.
   - **Löschen**: Bewertung ganz entfernen.
   - **Gerät sperren**: alle Bewertungen dieses Geräts zählen nicht mehr, neue werden abgelehnt (unter „Zuletzt …“ kannst du die Sperre wieder aufheben).
4. Schutz vor Spam: pro Gerät höchstens 20 Abgaben pro Stunde, insgesamt 600 pro Stunde, höchstens 500 wartende Kommentare.
