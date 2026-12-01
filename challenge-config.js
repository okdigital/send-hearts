/* Einstellungen für "Challenge accepted" in Send Hearts.
   Solange supabaseUrl und supabaseKey leer sind, gibt es nur den Probelauf (zählt nicht).
   Anleitung: challenge/ANLEITUNG.md */
window.HS_CHALLENGE = {
  supabaseUrl: "",      // z. B. "https://abcdefgh.supabase.co"  (Project Settings > API > Project URL)
  supabaseKey: "",      // der öffentliche Schlüssel: "anon public" oder "publishable" (niemals den service_role/secret-Schlüssel!)
  organizer: "",        // wer veranstaltet, mit Anschrift, z. B. "Olaf Muster, Musterweg 1, 25840 Friedrichstadt"
  contact: "",          // E-Mail für Fragen und Löschwünsche
  prize: "",            // was es zu gewinnen gibt, z. B. "Eine Grachtenfahrt für zwei"
  endsText: "",         // Ende in Worten, z. B. "31. Dezember 2026, 23:59 Uhr"
  minAge: 16,           // Mindestalter für die Teilnahme
  hosting: "GitHub Pages (GitHub Inc., USA)", // wo die App liegt (steht im Datenschutzhinweis)
  termsDate: "",        // Stand der Bedingungen, z. B. "1. Dezember 2026"

  /* Inhouse-Challenge (ohne Server und Anmeldung). Eine neue Runde, z. B. "2", gibt allen eine neue Bootsaufstellung. */
  houseRound: "1",
  housePrize: "",       // optional, z. B. "Ein Stück Kuchen"
  houseEnds: "",        // optional, z. B. "Sonntag, 18 Uhr"
};
