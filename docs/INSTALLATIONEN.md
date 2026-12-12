# Installationsprotokoll Gymi

Eine Zeile pro Version, die gebaut wird. Neueste oben.
Massgebend für die aktuelle Version ist `app/pubspec.yaml` (`version: <Anzeige>+<Build>`); die Anzeige-Nummer steht auch in der App.

**Status-Spalten** (Datum eintragen, sobald erledigt; „–“ = nicht zutreffend, „offen“ = noch nicht erledigt)
- **Erstellt:** Version in `pubspec.yaml` gesetzt und gebaut
- **Committet / Gepusht:** Commit mit dieser Version im lokalen Repository / auf GitHub (`origin/main`)
- **Installiert:** auf dem Handy installiert. Erst eintragen, wenn die Version am Handy ausgelesen wurde (in der App oder per `adb`), nicht nach Plan
- **Getestet:** Handy-Test durch den Nutzer: ✅ bestanden · ❌ Befund (→ Folgeversion) · ⏳ offen

**Regel ab 01.12.2026:** Claude Code trägt jede neue Version hier ein und aktualisiert die Spalten im selben Arbeitsschritt. „Installiert“ nur nach Auslesen der Version vom Handy, „Getestet“ nur nach Rückmeldung des Nutzers.

| Version | Build | Erstellt | Commit | Gepusht | Installiert | Getestet | Inhalt / Bemerkung |
|---|---|---|---|---|---|---|---|
| 0.3.3 | 19 | 12.12. | 3988f26 | 12.12. | 12.12. (Sicherung vor-0.3.3, DB 4 unverändert; versionName 0.3.3 ausgelesen) | ⏳ offen (Zeiten im Report erst nach dem nächsten Training) | WP3.6 nur Variante A (Schalter entfernt); WP3.7 Zeiten im Report (Dauer, Abschnitte, Ø Pause, Vergleich) |
| 0.3.2 | 18 | 11.12. | 0e90fa9 | 11.12. | 12.12. (Sicherung vor-0.3.2, DB 4 unverändert; versionName 0.3.2 ausgelesen) | ✅ 12.12. (Beschriftung ok; Variante A gewählt) | WP3.6 Korrektur: Platz für Achsenzahlen und Gerätenamen aus der echten Schriftgrösse, rechter Rand für die letzte Zahl, Minuszeichen „−“; Test gegen verdeckte/abgeschnittene Beschriftung |
| 0.3.1 | 17 | 06.12. | 8e84d33 | 06.12. | – (nicht installiert: Befund in der Vorschau, → 0.3.2) | ❌ 11.12. Befund in den Vorschaubildern: Achsenzahlen unten von den Balken verdeckt, letzte Zahl rechts abgeschnitten → 0.3.2 | WP3.6 Report-Grafik, Varianten A und B zur Wahl (Schalter im Report); Titel zweizeilig |
| 0.3.0 | 16 | 05.12. | 1873a26 | 05.12. | 05.12. (Sicherung vor-0.3.0, DB 4 unverändert; versionName 0.3.0 ausgelesen) | ✅ 06.12. (ohne Training: Test-Session angelegt, Report geprüft, Session wieder gelöscht) | WP3.5 Session-Report als Text (nach „Session beenden“ + Knopf „Report“ in der Session-Ansicht), 2-%-Regel, I-34 Vorbefüllung = letzter Satz |
| 0.2.14 | 15 | 29.11. | 4926472 | 29.11. | 29.11. (Sicherung vor-0.2.14, DB 3 → 4) | ⏳ offen (WP3.1, nächstes Training) | I-31 Zeitstempel, Rückübertragung mit Uhrzeit + Tab Sessions |
| 0.2.13 | 14 | 29.11. | 0e78264 | 29.11. | 29.11. (Sicherung vor-0.2.13) | ✅ 29.11. | I-01 Verlauf, I-30 Kachel-Reihenfolge; enthält 0.2.12 |
| 0.2.12 | 13 | 27.11. | cafc842 | 29.11. | – (nicht einzeln installiert, in 0.2.13 enthalten) | ✅ 29.11. (mit 0.2.13) | Hinweisleiste im Dunkelmodus |
| 0.2.11 | 12 | 25.11. | c57622f | 29.11. | 25.11. (Sicherung vor-0.2.11) | ⏳ Beobachtung 0 von 3 Trainings (WP3.2) | Tastatur-Wächter |
| 0.2.10 | 11 | 15.11. | 0e4a810 | 29.11. | 15.11. (letzte Deinstallation + Neuinstallation, Umstieg) | ✅ 15.11. | Muskelgruppen-Vorschläge, neue Startdatenbank |
| 0.2.9 | 10 | 15.11. | e849826 | 29.11. | 15.11. | ✅ 15.11. (Probelauf Rückübertragung) | WP2.6 Rückübertragung |
| 0.2.8 | 9 | 14.11. | c3534d9 | 29.11. | 14.11. | ✅ 14.11. | Hinweis „Wieder aufnehmen“ nicht in Geräteverwaltung |
| 0.2.7 | 8 | 14.11. | 32ee6d6 | 29.11. | 14.11. | ❌ 14.11. Befund → 0.2.8 | Löschknopf mit Erklärung |
| 0.2.6 | 7 | 14.11. | cf30d90 | 29.11. | 14.11. | ✅ 14.11. | WP2.5 Geräte |
| 0.2.5 | 6 | 14.11. | a8c6f38 | 29.11. | 14.11. (DB 2 → 3) | ✅ 14.11. | WP2.4 Korrigieren/Löschen, App-Version pro Session |
| 0.2.4 | 5 | 13.11. | c5da193 | 29.11. | 13.11. | ✅ 13.11. | WP2.3 Letzte Werte |
| 0.2.3 | 4 | 13.11. | c834aab | 29.11. | 13.11. | ✅ 13.11. | Speicherknopf über Android-Tasten |
| 0.2.2 | 3 | 13.11. | 68b8504 | 29.11. | 13.11. | ❌ 13.11. Befund → 0.2.3 | WP2.2 Satz erfassen |
| 0.2.1 | 2 | 13.11. | 15d5d20 | 29.11. | 13.11. (DB 1 → 2) | ✅ 13.11. | WP2.1 Session |
| 1.0.0 | 1 | 12.11. | a942a62 / 370bcd8 | 29.11. | 12./13.11. | ✅ 13.11. (M1) | M1-Stand vor dem Versionsschema |

**Nachgetragen am 01.12.2026** aus Git-Verlauf und Doku (`M1.md`, `M2.md`, WP-Dokumente).
- **Gepusht:** Für die alten Versionen ist der Push-Zeitpunkt nicht protokolliert. Sicher ist nur: Am 01.12. war der lokale Stand gleich `origin/main` (letzter Commit 9f26a2a vom 29.11.), also sind alle Versionen bis 0.2.14 gepusht. Das Datum 29.11. bedeutet „spätestens“.
- **Installiert:** stammt aus den Handy-Einträgen in der Doku. Ausgelesen wurde die Version damals nicht.
