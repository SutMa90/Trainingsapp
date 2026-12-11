import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/db/report_logik.dart';
import 'format.dart';
import 'session_report.dart' show einstufungFarbe;

/// [Änderung M3] WP3.6 Report-Grafik (F9 soll), Paket fl_chart (freigegeben
/// 05.12.2026). Zwei Varianten zur Wahl durch den Nutzer:
/// A = Balken „letztes Mal“ (grau) und „heute“ (Farbe der Einstufung),
///     Top-Satz in kg;
/// B = ein Balken pro Gerät: Veränderung des Top-Gewichts in %, rechts =
///     mehr, links = weniger; Farbe = Einstufung.
/// Waagrechte Balken (Gerät links angeschrieben), damit auch viele Geräte
/// auf dem schmalen Handy lesbar bleiben. Neue Geräte haben keinen Vergleich
/// und erscheinen nur im Text.
enum GrafikVariante { a, b }

/// Begrenzung der Variante B, damit ein Ausreisser die anderen nicht staucht.
const grafikMaxProzent = 40.0;

/// Wert eines Geräts in Variante B: Veränderung des Top-Gewichts in %;
/// unter 2 % (gilt als gleich) ein kurzer Balken in Richtung der Einstufung.
double grafikWertB(GeraetVergleich v) {
  final p = v.topKgProzent ?? 0;
  if (p.abs() >= gleichesGewichtProzent) {
    return p.clamp(-grafikMaxProzent, grafikMaxProzent).toDouble();
  }
  return switch (v.einstufung) {
    Einstufung.fortschritt => 1.5,
    Einstufung.rueckgang => -1.5,
    _ => 0,
  };
}

/// Beschriftung der Werte-Achse: A `0`, `20` …; B `−20 %`, `0 %`, `+10 %`.
String achsText(double w, bool a) {
  if (a) return formatZahl(w, stellen: 0);
  final z = formatZahl(w.abs(), stellen: 0);
  return w > 0 ? '+$z %' : w < 0 ? '−$z %' : '0 %';
}

/// Grösse eines Textes mit der Schriftgrösse des Handys (z. B. 130 %).
Size textGroesse(BuildContext context, String t, TextStyle? stil) {
  final p = TextPainter(
    text: TextSpan(text: t, style: stil),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final s = p.size;
  p.dispose();
  return s;
}

class ReportGrafik extends StatelessWidget {
  const ReportGrafik({super.key, required this.vergleiche, required this.variante});

  /// Nur verglichene Geräte (ohne „neu“), in der Reihenfolge des Reports.
  final List<GeraetVergleich> vergleiche;
  final GrafikVariante variante;

  static String beschriftung(GeraetVergleich v) =>
      '${v.geraet.kuerzel}${v.seite == null ? '' : ' ${v.seite!.name}'}';

  @override
  Widget build(BuildContext context) {
    final farben = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final grau = farben.outline;
    final a = variante == GrafikVariante.a;

    final gruppen = <BarChartGroupData>[
      for (var i = 0; i < vergleiche.length; i++)
        BarChartGroupData(
          x: i,
          barsSpace: 2,
          barRods: a
              ? [
                  // letztes Mal als Umriss, heute gefüllt
                  BarChartRodData(
                      toY: vergleiche[i].topLetztes!.gewichtKg,
                      color: Colors.transparent,
                      borderSide: BorderSide(color: grau, width: 1.2),
                      width: 7),
                  BarChartRodData(
                      toY: vergleiche[i].topHeute.gewichtKg,
                      color: einstufungFarbe(vergleiche[i].einstufung, farben),
                      width: 7),
                ]
              : [
                  BarChartRodData(
                    fromY: grafikWertB(vergleiche[i]) == 0 ? -0.6 : 0,
                    toY: grafikWertB(vergleiche[i]) == 0 ? 0.6 : grafikWertB(vergleiche[i]),
                    color: einstufungFarbe(vergleiche[i].einstufung, farben),
                    width: 12,
                  ),
                ],
        ),
    ];

    final maxKg = vergleiche.fold<double>(
        0, (m, v) => math.max(m, math.max(v.topHeute.gewichtKg, v.topLetztes!.gewichtKg)));
    final maxB = vergleiche.fold<double>(5, (m, v) => math.max(m, grafikWertB(v).abs()));
    final grenzeB = (maxB / 10).ceil() * 10.0;
    final schrittA = maxKg > 60 ? 20.0 : 10.0;
    final grenzeA = math.max(schrittA, (maxKg * 1.04 / schrittA).ceil() * schrittA);

    // [Änderung 0.3.2] Platz für die Beschriftung aus der echten Textgrösse
    // (Schrift 130 %): Die Zahlen der Achse wurden unten von den Balken
    // überdeckt, die letzte Zahl rechts abgeschnitten (Rückmeldung 11.12.).
    final achsStil = text.labelSmall?.copyWith(color: farben.onSurfaceVariant);
    final geraetStil = text.labelMedium;
    final schritt = a ? schrittA : grenzeB / 2;
    final achsWerte = [
      for (var w = a ? 0.0 : -grenzeB; w <= (a ? grenzeA : grenzeB) + 0.001; w += schritt) w,
    ];
    final achsGroessen = [for (final w in achsWerte) textGroesse(context, achsText(w, a), achsStil)];
    final achsHoehe = achsGroessen.fold<double>(0, (m, s) => math.max(m, s.height));
    final geraetGroessen = [
      for (final v in vergleiche) textGroesse(context, beschriftung(v), geraetStil),
    ];
    final geraetBreite = geraetGroessen.fold<double>(0, (m, s) => math.max(m, s.width));
    final geraetHoehe = geraetGroessen.fold<double>(0, (m, s) => math.max(m, s.height));
    // Links: Gerätenamen; die erste Achsenzahl (z. B. „−20 %“) ragt zur Hälfte
    // in diesen Bereich. Rechts: halbe Breite der letzten Achsenzahl.
    final links = math.max(geraetBreite + 10, achsGroessen.first.width / 2 + 4);
    final rechts = achsGroessen.last.width / 2 + 4;
    final zeile = math.max(a ? 26.0 : 22.0, geraetHoehe + 6);
    final oben = achsHoehe + 8;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: vergleiche.length * zeile + oben + 4,
          padding: EdgeInsets.only(right: rechts),
          child: BarChart(
            BarChartData(
              rotationQuarterTurns: 1,
              alignment: BarChartAlignment.spaceAround,
              barGroups: gruppen,
              minY: a ? 0 : -grenzeB,
              maxY: a ? grenzeA : grenzeB,
              barTouchData: BarTouchData(enabled: false),
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                drawVerticalLine: false,
                horizontalInterval: a ? null : grenzeB / 2,
                checkToShowHorizontalLine: (w) => !a || w == 0,
                getDrawingHorizontalLine: (w) => FlLine(
                  color: w == 0 ? farben.onSurfaceVariant : farben.outlineVariant,
                  strokeWidth: w == 0 ? 1.2 : 0.6,
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: oben,
                    interval: schritt,
                    getTitlesWidget: (w, meta) => SideTitleWidget(
                      meta: meta,
                      space: 4,
                      child: Text(achsText(w, a), style: achsStil, softWrap: false),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: links,
                    getTitlesWidget: (w, meta) {
                      final i = w.toInt();
                      if (i < 0 || i >= vergleiche.length) return const SizedBox.shrink();
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(beschriftung(vergleiche[i]), style: geraetStil, softWrap: false),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          a
              ? 'Top-Satz in kg: Umriss = letztes Mal, gefüllt = heute (Farbe = Einstufung).'
              : 'Veränderung des Top-Gewichts in % (rechts mehr, links weniger; '
                  'Farbe = Einstufung; unter 2 % = kurzer Balken).',
          style: text.bodySmall?.copyWith(color: farben.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Grafik-Block im Report mit Umschalter A/B (bis der Nutzer gewählt hat).
class ReportGrafikBlock extends StatefulWidget {
  const ReportGrafikBlock({super.key, required this.report});

  final SessionReport report;

  @override
  State<ReportGrafikBlock> createState() => _ReportGrafikBlockState();
}

class _ReportGrafikBlockState extends State<ReportGrafikBlock> {
  GrafikVariante _variante = GrafikVariante.a;

  @override
  Widget build(BuildContext context) {
    final vergleiche =
        widget.report.vergleiche.where((v) => v.einstufung != Einstufung.neu).toList();
    if (vergleiche.isEmpty) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Grafik', style: text.titleMedium)),
              // Vorläufig: Variante wählen (WP3.6), danach entfällt der Schalter.
              SegmentedButton<GrafikVariante>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: GrafikVariante.a, label: Text('A'), tooltip: 'Variante A'),
                  ButtonSegment(value: GrafikVariante.b, label: Text('B'), tooltip: 'Variante B'),
                ],
                selected: {_variante},
                onSelectionChanged: (s) => setState(() => _variante = s.first),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ReportGrafik(vergleiche: vergleiche, variante: _variante),
        ],
      ),
    );
  }
}
