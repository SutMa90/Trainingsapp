# Zusatz M2 – Verlauf (I-01), Kachel-Reihenfolge (I-30), Zeitstempel (I-31)

Stand: 29.11.2026 · Status: ✅ I-01 und I-30 abgenommen (0.2.13); 🔄 I-31 gebaut (0.2.14), Test im Training offen

Vom Nutzer am 29.11.2026 aus dem Ideen-Backlog vorgezogen (Vorschlag übernommen): zwei Anpassungen, die sich direkt am Handy testen lassen, und eine, die ein Training als Test braucht. 0.2.12 (Hinweisleiste im Dunkelmodus) wurde nicht einzeln installiert und geht mit.

**Abnahmekriterien (Vorschlag):**
- **I-01:** Am Handy zeigt „Verlauf“ (im Erfassungsfenster und im Geräteformular) alle Sessions des Geräts, neueste zuerst, mit Sätzen, kg/lbs und Notizen; der Schalter blendet das Gerät gleicher Funktion am anderen Standort ein.
- **I-30:** Am Handy stehen nach „Session starten“ die Kacheln in der gewohnten Reihenfolge; nach einem Satz verschiebt sich keine Kachel.
- **I-31:** nach der Fragenrunde festzulegen (Test im Training).

## I-01 Stufe 1 – Verlauf pro Gerät (Tabelle)
- **Bedienung:** Erfassungsfenster → Symbol 🕘 neben ✕; oder Geräteformular (⋮ → Geräte → Gerät, bzw. langer Druck auf die Kachel) → 🕘 oben rechts. Zurück-Pfeil führt wieder ins Erfassungsfenster.
- **Inhalt:** pro Session eine Karte „Datum · Standort“, darunter „vor X Tagen · max. xx kg“ und jeder Satz wie bei „Letztes Mal hier“ (Wdh × Eingabe + Einheit, darunter „xx kg, yy lbs · Notiz“). Schalter „Auch … am anderen Standort (gleiche Funktion)“ – nur sichtbar, wenn es ein solches Gerät gibt; dessen Karten sind andersfarbig und nennen das Kürzel.
- **Kleinere technische Entscheide (Vorschlag):** „gleiche Funktion“ wie WP2.3 (Gross-/Kleinschreibung, Leerzeichen aussen egal); Schalter startet aus; nur lesen, kein neues Feld.
- Grafik (Stufe 2) bleibt im Backlog.

## I-30 – Kacheln in gewohnter Reihenfolge
- **Regel:** pro Standort aus den letzten 10 Sessions mit Sätzen; je Session die Position der ersten Nutzung, auf 0–1 normiert (nicht benutzt = 1); gewichteter Schnitt, jede ältere Session zählt 0,8-mal so viel; bei Gleichstand Kürzel-Reihenfolge.
- **Entscheide 22.11. umgesetzt:** berechnet einmal beim Öffnen der laufenden Session (ohne deren eigene Sätze) – während der Session verschiebt sich nichts, auch nicht nach dem App-Neustart; neu angelegte Geräte stehen am Ende. Die Geräteverwaltung bleibt nach Kürzel sortiert.
- Importierte Sessions zählen mit (Reihenfolge = Zeilenfolge der Excel). Kein neues Feld.

## I-31 – Zeitstempel: Entscheide des Nutzers (29.11.2026, alle Vorschläge OK)
Reihenfolge: zuerst Handy-Test von I-01/I-30 (0.2.13), danach Umsetzung I-31 (0.2.14).
| # | Punkt | Entscheid |
|---|---|---|
| 1 | Datenmodell [Änderung M2], DB-Version 4 | Satz: Feld „Zeitpunkt“ (Datum + Uhrzeit auf die Sekunde, Ortszeit). Neue Tabelle „Session-Abschnitt“ (Start, Ende, automatisch ja/nein); „Session starten“ und „Wieder aufnehmen“ beginnen je einen Abschnitt. Alte/importierte Daten ohne Zeit; vorher Sicherung der Handy-Datenbank. |
| 2 | „Wie letztes Mal“ | alle übernommenen Sätze bekommen den Zeitpunkt des Tipps |
| 3 | Automatisches Ende beim Tageswechsel | Ende = Zeit des letzten Satzes im Abschnitt, markiert „automatisch“ |
| 4 | Anzeige | Session-Liste: Dauer (Summe der Abschnitte); Session-Ansicht: Start/Ende je Abschnitt, bei jedem Satz Uhrzeit + Pause seit dem vorherigen Satz („18:42 · +2:15“). Pausentimer bleibt I-07. |
| 5 | Excel | Tab Log: Spalte L „Uhrzeit“ (HH:MM:SS); neuer Tab „Sessions“ (Datum, Ort, Abschnitt, Start, Ende, automatisch); das Umwandlungsskript liest beides |
| 6 | Abnahme (Training) | Uhrzeiten der Sätze ±1 min wie die Uhr; nach Beenden + Wiederaufnehmen 2 Abschnitte; Rückübertragung schreibt Uhrzeit und Abschnitte; erneuter Import ergibt dieselben Zeiten |
| – | bereits 26.11. | Wiederaufnahme = neuer Abschnitt; Uhrzeit als eigene Spalte in der Excel; Satz bearbeiten behält die Originalzeit |

### I-31 Umsetzung (0.2.14)
- **Datenbank-Version 4** (automatische Umstellung beim ersten Start; vorher Sicherung der Handy-Datenbank): Satz.zeitpunkt, Tabelle SessionAbschnitte → `DATENMODELL.md` R1.4a/R1.5 [Änderung M2].
- **Anzeige:** Session-Liste „Grüze · 0.2.14 · 1 h 12 min“; Session-Ansicht oben „Dauer …“ und „Abschnitt 1: 18:00–18:40“ (bzw. „läuft“, „(automatisch beendet)“); jeder Satz in Session-Ansicht und laufender Session mit „18:42 · +2:15“ (Pause seit dem vorherigen Satz im selben Abschnitt).
- **Excel:** Spalte „Uhrzeit“ im Log, Tab „Sessions“ (siehe `WP2.6-Rueckuebertragung.md`); das Umwandlungsskript liest beides.
- **Kleinere technische Entscheide (Vorschlag):** Zeit als Text in Ortszeit (wie das Datum); erneutes „Session starten“ bei laufender Session öffnet keinen weiteren Abschnitt; leere Session wird samt Abschnitt verworfen; Pause wird nicht über eine Wiederaufnahme hinweg gerechnet.
- **Geprüft am PC:** 104 Tests grün (u. a. Umstellung 3 → 4, Abschnitte, Tageswechsel, Anzeige, Rückübertragung mit erneutem Import = gleiche Zeiten und Abschnitte); echte Excel importiert weiter ohne Fehler (355 Sätze); Kopie der Handy-Datenbank stellt auf Version 4 um, Rückübertragung meldet „nichts zu übertragen“.

- **Handy 29.11.:** Sicherung `Sicherungen/App-Datenbank_Stand_2026-11-29_vor-0.2.14.sqlite` (geprüft: 16 Sessions, 355 Sätze, keine laufende) → 0.2.14 „drüber“ installiert, Gymi gestartet → Datenbank auf Version 4 umgestellt; Kopie vom Handy: alle Sessions vorhanden, Rückübertragung „nichts zu übertragen“. Abnahme im nächsten Training offen.

## Aufbau
| Datei | Inhalt |
|---|---|
| `app/lib/data/db/verlauf_logik.dart` | Verlauf eines Geräts, Geräte gleicher Funktion anderswo |
| `app/lib/ui/geraet_verlauf.dart` | Seite „Verlauf“ |
| `app/lib/ui/satz_erfassen.dart`, `geraet_formular.dart` | Knopf 🕘 „Verlauf“ |
| `app/lib/data/db/reihenfolge_logik.dart` | Berechnung der gewohnten Reihenfolge |
| `app/lib/ui/laufende_session.dart` | Kacheln sortiert, Reihenfolge fest während der Session |
| `app/test/verlauf_test.dart`, `reihenfolge_test.dart` | Regeln + Oberfläche (Handy-Simulation) |
| `app/lib/data/db/tabellen.dart`, `datenbank.dart`, `session_logik.dart`, `satz_logik.dart` | I-31: Zeitpunkt, Abschnitte, Umstellung auf Version 4 |
| `app/lib/ui/zeit_anzeige.dart`, `format.dart`, `session_details.dart`, `session_liste.dart`, `laufende_session.dart` | I-31: Anzeige |
| `app/tool/rueckuebertragung/…`, `app/tool/import_excel/importer.dart` | I-31: Uhrzeit, Tab Sessions |
| `app/test/zeitstempel_test.dart`, `zeitstempel_ui_test.dart`, `rueckuebertragung_test.dart`, `session_test.dart` | I-31: Tests |

## Ergebnis
- `flutter test`: 92 von 92 grün; `flutter analyze`: keine Befunde. Android-Debug-Build erfolgreich.
- Handy 0.2.13 (29.11.): Sicherung `Sicherungen/App-Datenbank_Stand_2026-11-29_vor-0.2.13.sqlite` (geprüft lesbar, alle App-Sessions bereits in der Excel) → „drüber“ installiert. Test durch den Nutzer offen.
- **Test durch den Nutzer (29.11.):** Verlauf und Kachel-Reihenfolge „beides passt“; die dunkle Hinweisleiste (0.2.12) ebenfalls bestanden. ✅ I-01 Stufe 1 und I-30 abgenommen.
