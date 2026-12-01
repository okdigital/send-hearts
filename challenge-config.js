/* Einstellungen für "Challenge accepted" in Send Hearts.
   Solange supabaseUrl und supabaseKey leer sind, gibt es nur den Probelauf (zählt nicht).
   Anleitung: challenge/ANLEITUNG.md */
window.HS_CHALLENGE = {
  supabaseUrl: "",      // z. B. "https://abcdefgh.supabase.co"  (Project Settings > API > Project URL)
  supabaseKey: "",      // der öffentliche Schlüssel: "anon public" oder "publishable" (niemals den service_role/secret-Schlüssel!)
  organizer: "",        // wer veranstaltet, mit Anschrift, z. B. "Olaf Muster, Musterweg 1, 25840 Friedrichstadt"
  contact: "",          // E-Mail für Fragen und Löschwünsche
  prize: "eine Grachtenfahrt für 2 Personen", // was es zu gewinnen gibt (Vorschlag, gern ändern)
  endsText: "",         // Ende in Worten, z. B. "31. Dezember 2026, 23:59 Uhr"
  minAge: 16,           // Mindestalter für die Teilnahme
  hosting: "GitHub Pages (GitHub Inc., USA)", // wo die App liegt (steht im Datenschutzhinweis)
  termsDate: "",        // Stand der Bedingungen, z. B. "1. Dezember 2026"
};
