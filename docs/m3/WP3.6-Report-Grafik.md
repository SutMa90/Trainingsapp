# WP3.6 – Report-Grafik (F9 soll)

Stand: 06.12.2026 · Status: 🔄 0.3.1 gebaut – Nutzer wählt Variante A oder B am Handy

**Abnahmekriterium:** Zwei Varianten am Handy gezeigt, Nutzer wählt eine; jede Balkenfarbe entspricht der Einstufung im Text; Farben in hell und dunkel mit Kontrast ≥ 3 : 1 zum Hintergrund; Tests grün.

## [Änderung M3] Paket
- `fl_chart` 1.3.2 (frei, offline; freigegeben 05.12.2026, Fragenrunde 1 Punkt 4). Wird auch für die Verlaufsgrafik (WP3.8) genutzt.

## Die zwei Varianten (im Report oben, Schalter A / B)
- **A – heute vs. letztes Mal:** pro Gerät (bzw. Seite) zwei waagrechte Balken mit dem Top-Satz in kg: **Umriss = letztes Mal**, **gefüllt = heute** in der Farbe der Einstufung.
- **B – Veränderung in %:** pro Gerät ein Balken mit der Veränderung des Top-Gewichts, rechts = mehr, links = weniger, Farbe = Einstufung. Unter 2 % (gilt als gleich) ein kurzer Balken in Richtung der Einstufung (z. B. mehr Wdh = kurz nach rechts), stabil = Punkt. Begrenzt auf ±40 %, damit ein Ausreisser die anderen nicht staucht.
- Beide: nur Geräte mit Vergleich (neue Geräte stehen nur im Text), Reihenfolge wie im Text (erste Nutzung), Gerät links angeschrieben (Kürzel, bei links/rechts mit Seite).
- Der Schalter ist vorläufig: Nach der Wahl des Nutzers bleibt nur die gewählte Variante.

## Kleinere technische Entscheide (Vorschlag)
- Waagrechte Balken (gedrehtes Balkendiagramm), damit auch 15 Geräte auf dem schmalen Handy lesbar bleiben.
- Achse A in Schritten von 20 kg (bis 60 kg: 10 kg), Achse B in Fünfer-/Zehner-Schritten in %.
- Keine Berührungs-Infos (Tooltips) – die Werte stehen im Text darunter.
- Titel der Report-Seite zweizeilig („Report“, darunter Datum · Ort): einzeilig wurde der Ort bei Schrift 130 % abgeschnitten.

## Aufbau
| Datei | Inhalt |
|---|---|
| `app/lib/ui/report_grafik.dart` | Grafik, Varianten A/B, Umschalter |
| `app/lib/ui/session_report.dart` | Grafik unter dem Kopf; Titel zweizeilig |
| `app/test/report_ui_test.dart` | ergänzt: Balkenfarben = Einstufung (A und B, hell und dunkel), Werte, Umriss für „letztes Mal“, Umschalten |

## Ergebnis
- `flutter test`: 120 von 120 grün (Report-Oberflächentest erweitert); `flutter analyze`: keine Befunde; Android-Debug-Build 0.3.1+17 erfolgreich.
- Vorab am PC als Bild geprüft (hell/dunkel, A/B, mit synthetischen Daten): Beschriftung lesbar, Farben unterscheidbar.
