# ArchitecHH Jahreslied – Setup

Dateien: `index.html` (Teilnehmende), `admin.html` (Moderation), `qr.html` (QR-Code + Link),
`config.js`, `style.css`, `supabase.sql`.

## 0. Läuft in einem bestehenden Projekt
Alle Tabellen und Funktionen heißen `lied_…` (z. B. `lied_questions`, `lied_assignments`,
`lied_claim_question`) und überschreiben nichts Vorhandenes. Das Skript legt nur Neues an.
Achtung: Die Einstellung „Allow anonymous sign-ins“ gilt für das ganze Supabase-Projekt, nicht nur für dieses Spiel.
Prüfe vorher, dass das bestehende Projekt davon nicht berührt wird. Auf GitHub die Dateien in einen
eigenen Unterordner (z. B. `lied-spiel/`) legen, dann bleibt auch dort alles getrennt.

## 1. Supabase (ca. 10 Min.)
1. Bestehendes Projekt öffnen (kein neues anlegen).
2. **Authentication > Sign In / Providers**: *Allow anonymous sign-ins* aktivieren.
3. **SQL Editor**: Inhalt von `supabase.sql` ausführen.
4. **Authentication > Users > Add user**: dein Moderations-Account (E-Mail + Passwort).
5. Im SQL Editor den Block am Ende von `supabase.sql` mit deiner E-Mail ausführen (macht dich zum Admin).
6. **Project Settings > API**: Project URL und `anon`/publishable Key in `config.js` eintragen.
   Den `service_role`/secret Key niemals verwenden oder veröffentlichen.

## 2. GitHub Pages
1. Neues Repo, alle Dateien hochladen (ohne die README, falls gewünscht).
2. **Settings > Pages**: Branch `main`, Ordner `/ (root)`.
3. Die Adresse (`https://NAME.github.io/REPO/`) als `PUBLIC_URL` in `config.js` eintragen.

## 3. Nutzung
- Link/QR: `…/qr.html` auf dem Beamer zeigen (oder als Screenshot in eine Folie).
- Moderation: `…/admin.html`, Login, dann „Alle Sätze kopieren“ und in die KI einfügen.
- Aufgaben werden der Reihe nach vergeben (1 bis 25, danach wieder von vorn).
  Jede Person sieht nur ihre eigene Aufgabe und ihren eigenen Satz (erzwungen per Row Level Security).

## Hinweise
- Die Verbindung läuft pro Gerät/Browser. Wer den Browser-Speicher löscht oder ein privates Fenster
  nutzt, bekommt eine neue Aufgabe.
- Vor dem Einspeisen in eine externe KI: Sätze prüfen (keine Kunden-/Personendaten). Bei Fragen zu
  Datenschutz den Data Privacy Officer einbinden.
- Nach dem Event: Daten löschen (Table Editor > `assignments` leeren) oder das Projekt pausieren.
