# WP2.8 – Abnahme im Gym und Abschluss M2

Stand: 29.11.2026 · Status: ✅ abgeschlossen (offene Tests → M3)

**Abnahmekriterium:** Echte Session ohne Chat erfasst; Satz mit Vorbefüllung ≤ 5 s (Stoppuhr: Kachel antippen bis gespeichert); Rückübertragung ergänzt in der echten Excel genau so viele Zeilen wie Sätze, Sicherung vorhanden, 2. Lauf ergänzt nichts; [Änderung M2] Datenpflege I-19 in den ersten echten Sessions vom Nutzer in der App nachgetragen; Zusammenfassung + Retrospektive in `ROADMAP.md`, Backlog durchgesehen.

Datenschutz: hier nur Befunde und Entscheidungen, keine Trainingswerte.

## Befunde aus dem Training

### 22.11.2026 (Dielsdorf) – hängender Tastaturbereich
- **Beobachtung (Screenshots des Nutzers):** In der laufenden Session endeten die Kacheln etwa in der Bildschirmmitte, darunter war nichts mehr zu sehen (Kachel „＋ Neu“ und Satzliste verdeckt), „Session beenden“ lag unter den Android-Tasten. Im Erfassungsfenster war „Satz speichern“ weit nach oben geschoben. Keine Tastatur sichtbar, kein Feld angewählt.
- **Ursache (sehr wahrscheinlich):** Android meldete der App unten noch einen Tastaturbereich, obwohl die Tastatur zu war; beide Bilder enden auf derselben Höhe. Meldet Android eine Tastatur, entfällt auch der Platz für die Android-Tasten – darum rutschte „Session beenden“ darunter. Auslöser vermutlich Bildschirm aus oder App-Wechsel (Spotify) bei offener Tastatur; noch nicht bestätigt, der Nutzer beobachtet weiter.
- **[Änderung 0.2.11] Korrektur (Vorschlag, vom Nutzer gewünscht):** Tastatur-Wächter für die ganze App (`app/lib/ui/tastatur_waechter.dart`):
  - Gymi geht in den Hintergrund → Feldauswahl aufheben, Tastatur schliessen.
  - Gymi kommt zurück → Tastatur schliessen, wenn kein Feld angewählt ist (Android meldet den Bereich dann neu).
  - Tipp neben ein Eingabefeld schliesst die Tastatur; Knöpfe und Felder reagieren wie bisher.
- **Tests:** `app/test/tastatur_test.dart` (Hintergrund/Rückkehr, Tipp daneben, Knopf weiterhin auslösbar; Handy-Simulation). `flutter test`: 82 von 82 grün, `flutter analyze` ohne Befunde.
- **Grenze:** Der Fehler entsteht in Android selbst; ob die Korrektur ihn ganz verhindert, zeigt erst der Test am Handy im Training.
- **Handy 25.11.:** Sicherung `Sicherungen/App-Datenbank_Stand_2026-11-25_vor-0.2.11.sqlite` (geprüft lesbar; Session 22.11. ist bereits per Rückübertragung in der Excel) → 0.2.11 „drüber“ installiert. Prüfung im nächsten Training offen.

### 26.11.2026 (Grüze) – Hinweisleiste im Dunkelmodus wirkt wie ein Fehler
- **Beobachtung (Screenshot des Nutzers):** Nach „Session beenden“ erschien unten eine grosse, fast weisse Fläche „Session beendet. · Wieder aufnehmen“. Im Dunkelmodus wirkte sie durch den starken Kontrast wie ein Fehler.
- **Ursache:** kein Fehler. Material 3 zeigt Hinweisleisten im Dunkelmodus absichtlich mit umgekehrten Farben (hell auf dunkel).
- **[Änderung 0.2.12] Anpassung (Nutzerwunsch, Farbwahl Vorschlag):** im Dunkelmodus dunkelgraue Leiste (eine Stufe heller als der Hintergrund, feiner Rand), heller Text, „Wieder aufnehmen“ türkis; als schwebende Karte mit abgerundeten Ecken und Abstand zum Rand. Heller Modus unverändert.
- **Tests:** `app/test/dunkelmodus_test.dart` – Leiste dunkel, Kontrast Text und Knopf ≥ 4,5 : 1, vom Hintergrund verschieden, liegt über den Android-Tasten, „Wieder aufnehmen“ antippbar. `flutter test`: 84 von 84 grün.

## Erfassungsdauer pro Satz (Abnahmekriterium „≤ 5 s“)
- **29.11.2026: vom Nutzer als erfüllt akzeptiert** („Stand jetzt bin ich damit zufrieden“) – ohne Stoppuhr-Messung, nach mehreren echten Trainings mit Gymi.
- Vorbehalt des Nutzers: Nach der Gruppierung der Kacheln (Backlog I-29) wird die Dauer nochmals angeschaut, weil jede zusätzliche Ebene einen Tipp mehr kosten kann.
- **Handy 0.2.12/0.2.13 (29.11.):** dunkle Hinweisleiste vom Nutzer bestätigt. ✅

## Abschluss (29.11.2026, Nutzerentscheid: M2 abschliessen, Tests nach M3)
| Kriterium | Ergebnis |
|---|---|
| Echte Session ohne Chat erfasst | ✅ 22.11. Dielsdorf, 26.11. Grüze, 29.11. Dielsdorf |
| Satz mit Vorbefüllung ≤ 5 s | ✅ vom Nutzer akzeptiert (ohne Stoppuhr); nach I-29 erneut prüfen |
| Rückübertragung ergänzt die echte Excel vollständig, Sicherung vorhanden, 2. Lauf ergänzt nichts | ✅ App und Excel: 16 Sessions, 355 Sätze; Sicherungen `Krafttraining_Log_Stand_…` vorhanden; Probelauf 29.11. „nichts zu übertragen“ |
| Datenpflege I-19 | teilweise: D1 Dielsdorf kg, Funktion B3/C1 Grüze nachgetragen; Muskelgruppen-Vorschläge T1/T2/C3 noch offen → M3 |
| Zusammenfassung + Retrospektive in `ROADMAP.md`, Backlog durchgesehen | ✅ |

In M3 mitgenommen: Abnahme I-31 (Zeitstempel) im Training, Tastatur-Wächter beobachten, Rest I-19.
