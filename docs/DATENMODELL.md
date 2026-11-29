# Trainings-App – Datenmodell V1

Stand: 11.11.2026 · Status: **Runde 1 + 2 abgestimmt – Datenmodell V1 freigegeben**
Strukturelle Entscheidung → Änderungen nur nach Abstimmung, geänderte Abschnitte markieren.

## Runde 1 (abgestimmt 11.11.2026)

**R1.1 Standort** – eigene Tabelle (Dielsdorf, Grüze, erweiterbar).

**R1.2 Gerät** – eindeutig über Standort + Kürzel. Felder: Funktion, Hauptmuskelgruppe (Liste, siehe R2.4), Hersteller, Modell, Einheit kg/lbs, Einstellung 1–3, Notiz.

**R1.3 Geräteeigenschaften** – zwei unabhängige Schalter: *assistiert* (ja/nein), *links/rechts getrennt* (ja/nein).

**R1.4 Session** – Datum, Standort, Körpergewicht des Tages (für assistierte Geräte).
Keine Start-/Endzeit in V1 (→ Backlog I-17, relevant mit Cardio). **[Änderung M2] aufgehoben 29.11.2026 durch I-31, siehe unten.**
- **[Änderung M2] Feld „abgeschlossen“ (ja/nein)** (13.11.2026, Datenbank-Version 2): Importierte Sessions gelten als abgeschlossen. Regeln:
  - Eine Session wird **bewusst beendet** (Knopf „Session beenden“). Versehentlich beendet → am selben Tag **wieder aufnehmen**.
  - **Keine Session über mehrere Tage:** Läuft eine Session beim Tageswechsel noch, endet sie automatisch (Datum = Starttag).
  - **Eine Session pro Tag und Standort:** Erneuter Start am selben Tag und Ort führt die bestehende Session weiter.
  - Eine Session **ohne Sätze** wird beim Beenden verworfen.
  - Die Rückübertragung (I-21) überträgt nur abgeschlossene Sessions.
- **[Änderung M2] Feld „App-Version“ (Text, leer erlaubt)** (14.11.2026, Datenbank-Version 3, Prio soll – zumindest in der Testphase): Versionsnummer der App beim **Anlegen** der Session, z. B. `0.2.5`. Leer = importiert, Anzeige „imp“. Wird nicht in die Excel übertragen.
- **[Änderung M2] Session löschen** (14.11.2026, Prio muss): nur von der App erzeugte Sessions; importierte („imp“) sind geschützt, bis der Nutzer das widerruft. Löscht die Sätze der Session mit.

**R1.5 Satz** – Session, Gerät, Satz-Nr., Seite (L/R/leer), Wiederholungen, Eingabewert + Eingabeeinheit (Original), Gewicht kg (berechnet), Notiz. Kein RPE in V1.
- **[Änderung M2] Zeitpunkt** (29.11.2026, I-31, Datenbank-Version 4): Ortszeit `JJJJ-MM-TT HH:MM:SS` beim Speichern; „wie letztes Mal“ = Zeitpunkt des Tipps für alle Sätze; „Satz bearbeiten“ behält ihn; alte/importierte Sätze ohne Zeitpunkt.

**R1.4a Session-Abschnitt [Änderung M2]** (29.11.2026, I-31, Datenbank-Version 4) – Session, Nr., Start, Ende, automatisch (ja/nein). „Session starten“ und „Wieder aufnehmen“ beginnen je einen Abschnitt, „Session beenden“ schliesst ihn; beim automatischen Ende (Tageswechsel) gilt die Zeit des letzten Satzes im Abschnitt. Dauer der Session = Summe der Abschnitte. Importierte Sessions ohne Zeitangaben haben keine Abschnitte. Löschen einer Session löscht ihre Abschnitte mit.

**R1.6 Gerätebezug und Korrekturen** – Satz verweist intern auf das Gerät, nicht auf das Kürzel.
- Umbenennen wirkt auch auf die Anzeige alter Sätze.
- **[Änderung M2] Umbenennen und Löschen** (14.11.2026, WP2.5): Kürzel umbenennen und Gerät löschen nur, solange das Gerät **keine Sätze** hat. Grund: Die Excel führt das Kürzel in jeder Log-Zeile; ein umbenanntes Kürzel würde nach der Rückübertragung (WP2.6) beim erneuten Import zu zwei Geräten. Alle anderen Angaben (Funktion, Muskelgruppe, Hersteller, Modell, Einheit, assistiert, links/rechts, Einstellungen, Notiz) bleiben jederzeit änderbar und gelten nur für neue Sätze.
- Verwechslung (z. B. E1/E2) → neues Gerät anlegen; alte Logs bleiben unverändert.
- **Einheit jederzeit umschaltbar** in den Geräteeigenschaften (Geräte mit kg- und lbs-Anzeige). Alte Sätze bleiben unverändert, weil jeder Satz seine eigene Eingabeeinheit speichert. Die Einheit des Geräts gilt nur als Vorgabe für neue Sätze.
- **[Änderung M0] Anzeige letzter Werte (abgestimmt):** immer beide Einheiten, „xx kg, yy lbs“ – unabhängig von der Geräteeinheit.

## Runde 2 (abgestimmt 11.11.2026)

**R2.1 Doppel-Kürzel wegen Einheit zusammenlegen** – A4/A4.1, A5/A5.1 usw. werden beim Import zu einem Gerät zusammengeführt; jeder Satz behält seine Original-Einheit.
- Umsetzung: **kg/lbs-Schalter direkt im Erfassungsbildschirm**. Umschalten gilt für den aktuellen Satz und wird als neue Vorgabe ins Gerät übernommen.
- Offen für M1: Die genaue Liste der Paare wird beim Import aus den Daten erstellt und vom Nutzer bestätigt.
- **[Änderung M1] Liste bestätigt (12.11.2026):** In den Daten gibt es genau zwei Paare, beide in Grüze:
  - **A4 + A4.1 → A4** (Leg Extension)
  - **A5 + A5.1 → A5** (Seated Leg Curl), obwohl die Hersteller verschieden sind (Cybex lbs / LifeFitness kg) – bewusst so entschieden, der kg/lbs-Schalter deckt die Einheit ab.
  - Regel: Kürzel, Hersteller, Modell und Vorgabe-Einheit kommen vom Basis-Kürzel (ohne „.1“). Abweichende Angaben des „.1“-Geräts werden in die Geräte-Notiz übernommen (z. B. „zusammengeführt mit A5.1 – LifeFitness, kg“).

**R2.2 Ein Gerät, mehrere Übungen** – Jedes Kürzel bleibt ein eigenes Gerät. **Keine** Verknüpfung „gleiches physisches Gerät“, auch nicht später.
- Stattdessen: Beim Anlegen eines Geräts **Vorschläge aus bestehenden Einträgen** für Hersteller (danach Modell zu diesem Hersteller).

**R2.3 Zusatzgewicht** – Kein eigenes Feld. Das eingegebene Trainingsgewicht enthält Zusatzgewichte bereits; Sonderfälle nur als Notiz.

**R2.4 Muskelgruppen** – eigene, **erweiterbare** Liste. Startwerte: Beine, Gesäss/Hüfte, Waden, Brust, Rücken, Schultern, Bizeps, Trizeps, Core.

**R2.5 Eingabe Gewicht/Wdh** – Zahlenfelder mit einer Nachkommastelle, vorbefüllt mit den letzten Werten. Kein Stepper in V1 (→ I-18).

**R2.6 Körpergewicht** – wird beim Session-Start vom letzten Wert übernommen und lässt sich dort ändern.

**R2.7 Satz-Nr.** – zählt pro Gerät, Seite und Session automatisch hoch; beim Löschen nummeriert die App neu.
