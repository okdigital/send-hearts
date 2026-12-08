/* Einstellungen für "Challenge accepted" in Send Hearts.
   Solange supabaseUrl und supabaseKey leer sind, gibt es nur den Probelauf (zählt nicht).
   Anleitung: challenge/ANLEITUNG.md */
window.HS_CHALLENGE = {
  supabaseUrl: "https://wvimhzirdhjeleswkwec.supabase.co",      // z. B. "https://abcdefgh.supabase.co"  (Project Settings > API > Project URL)
  supabaseKey: "sb_publishable_Mipk8hBSF-lZBkgqVYB8Fg_xOe2wEyr",      // der öffentliche Schlüssel: "anon public" oder "publishable" (niemals den service_role/secret-Schlüssel!)
  organizer: "SchröderLinie, Am Markt 17, 25840 Friedrichstadt",        // wer veranstaltet, mit Anschrift, z. B. "Olaf Muster, Musterweg 1, 25840 Friedrichstadt"
  contact: "dev@ok-digital.net",          // E-Mail für Fragen und Löschwünsche
  prize: "eine Grachtenfahrt für 2 Personen", // Ersatz, falls bei der Runde in der Verwaltung (challenge/admin.html) kein Gewinn steht
  endsText: "1. März 2027, 23:59 Uhr",         // nur Ersatz, wenn der Server nicht erreichbar ist (sonst gilt das Ende aus der Verwaltung)
  endsAt: "2027-03-01T23:59:00+01:00",   // nur Ersatz ohne Serverdaten: danach verschwindet das Friedrichstadt-Banner auf der Startseite (Format JJJJ-MM-TTThh:mm:ss+01:00)
  minAge: 16,           // Mindestalter für die Teilnahme
  hosting: "GitHub Pages (GitHub Inc., USA)", // wo die App liegt (steht im Datenschutzhinweis)
  termsDate: "1. Dezember 2026",        // Stand der Bedingungen, z. B. "1. Dezember 2026"
};
