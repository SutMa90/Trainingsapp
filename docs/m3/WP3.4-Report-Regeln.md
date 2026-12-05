# WP3.4 – Report-Regeln (Logik, ohne Oberfläche)

Stand: 05.12.2026 · Status: 🔄 gebaut; PC-Probe: Beobachtung 1 entschieden (2-%-Regel), Vergleich mit den Chat-Auswertungen läuft weiter

**Abnahmekriterium:** Automatische Tests mit synthetischen Sessions decken ab: mehr kg, gleiche kg mit mehr Wdh, Rückgang, stabil, L/R, assistiert, lbs/kg gemischt, neues Gerät, nicht gemachtes Gerät, erste Session am Standort. **Probe am PC** auf einer Kopie der Handy-Datenbank: Report-Text für alte Sessions mit vorhandener Chat-Auswertung (nur lokal) – der Nutzer vergleicht und meldet Abweichungen.

Datenschutz: hier nur Regeln und Befunde, keine Trainingswerte.

## Regeln (Fragenrunde 1, freigegeben 05.12.2026)
- **Vergleich pro Gerät**, bei links/rechts pro Seite, mit der letzten früheren Session, in der das Gerät (die Seite) benutzt wurde – wie „Letztes Mal hier“. Geräte gehören zu einem Standort, also ist das immer derselbe Standort.
- **Top-Satz** = höchstes effektives kg (assistiert: Körpergewicht − Eingabe), bei Gleichstand mehr Wdh.
- **Einstufung:** mehr kg (> 0,05 kg) → Fortschritt; weniger kg → Rückgang; gleiche kg: mehr Wdh → Fortschritt, weniger Wdh → Rückgang; gleicher Top-Satz: Volumen (Σ kg × Wdh) ≥ +5 % → Fortschritt, ≤ −5 % → Rückgang, sonst stabil. Kein letztes Mal → „neu“.
- **Neuer Höchstwert:** Top-Satz höher als jedes Gewicht an diesem Gerät (dieser Seite) in allen früheren Sessions.
- **Auffällig:** andere Eingabe-Einheit als letztes Mal („Verwechslung?“) oder Top-Gewicht ±15 % oder mehr.
- **Kopf:** Tage seit der letzten Session (irgendwo, mit Ort) und seit der letzten Session hier (nur, wenn das eine andere ist).
- **Pause pro Gerät:** „letztes Mal vor N Tagen“, wenn mehr als 14 Tage.
- **Nicht gemacht:** Geräte der letzten Session hier, die heute fehlen. **Seit mehr als 4 Wochen nicht gemacht:** übrige Geräte des Standorts, deren letztes Mal mehr als 28 Tage zurückliegt.
- Der Report wird bei jedem Öffnen neu berechnet – kein neues Feld, keine Datenbank-Umstellung. Spätere Sessions ändern den Report einer früheren Session nicht.

## Kleinere technische Entscheide (Vorschlag)
- Reihenfolge innerhalb jeder Gruppe = Reihenfolge der ersten Nutzung in der Session.
- Satz im Text: `15 × 100 kg`; lbs mit kg in Klammern `15 × 70 lbs (31,8 kg)`; assistiert `10 × 30 kg ass. (eff. 52 kg)`. Volumen in ganzen Prozent; abweichende Satzzahl als „3 statt 2 Sätze“.
- „Seit mehr als 4 Wochen“ sortiert nach Tagen (kürzeste Pause zuerst).

## PC-Probe
- Werkzeug `app/tool/report_probe/main.dart`: nimmt die neueste Sicherung `Sicherungen/App-Datenbank_*.sqlite` (oder `--db`), arbeitet nur mit einer Kopie, schreibt alle Reports (oder `--datum …`) nach `Sicherungen/Probe/Report-Probe_<Datum>.txt` (gitignored, echte Daten).
- **05.12.:** Lauf auf `App-Datenbank_Stand_2026-11-29_vor-0.2.14.sqlite`: 16 Reports (03.08.–29.11.), ohne Fehler. Vergleich mit den Chat-Auswertungen durch den Nutzer offen.
- **Beobachtungen von Claude (zur Entscheidung beim Vergleich):**
  1. **[entschieden 05.12.: Unterschiede unter 2 % gelten generell als gleich, siehe WP3.5] Einheitenwechsel:** Wird dasselbe Gewicht einmal in lbs und einmal in kg erfasst, entstehen Rundungsunterschiede (z. B. 80 lbs = 36,3 kg gegenüber 36 kg), die als Rückgang bzw. Fortschritt zählen. Vorschlag: bei Einheitenwechsel bis 2 % Unterschied als gleiches Gewicht werten.
  2. **Mehr Wdh, weniger kg (oder umgekehrt):** zählt heute strikt nach kg (z. B. 20 Wdh mit 5 kg weniger = Rückgang trotz mehr Volumen). Alternative: geschätztes Maximalgewicht (1RM nach Epley) als Vergleichsgrösse. Entscheid nach dem Vergleich mit den Chat-Auswertungen.

## Aufbau
| Datei | Inhalt |
|---|---|
| `app/lib/data/db/report_logik.dart` | Regeln: Top-Satz, Volumen, Einstufung, Vergleich pro Gerät/Seite, Tage, nicht gemachte Geräte |
| `app/lib/data/db/report_text.dart` | Report als Text (PC-Probe, später die App) |
| `app/tool/report_probe/main.dart` | PC-Probe auf einer Kopie der Handy-Datenbank |
| `app/test/report_test.dart` | 12 Tests mit synthetischen Sessions |

## Ergebnis
- `flutter test`: 116 von 116 grün (12 neu); `flutter analyze`: keine Befunde. Keine neue Version (keine Installation in diesem Paket).
