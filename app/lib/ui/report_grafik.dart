import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/db/report_logik.dart';
import 'format.dart';
import 'session_report.dart' show einstufungFarbe;

/// [Änderung M3] WP3.6 Report-Grafik (F9 soll), Paket fl_chart (freigegeben
/// 05.12.2026). Variante A (Nutzerwahl 12.12.2026): pro Gerät zwei
/// waagrechte Balken mit dem Top-Satz in kg – Umriss = letztes Mal,
/// gefüllt = heute in der Farbe der Einstufung. Gerät links angeschrieben,
/// damit auch viele Geräte auf dem schmalen Handy lesbar bleiben. Neue Geräte
/// haben keinen Vergleich und erscheinen nur im Text.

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
  const ReportGrafik({super.key, required this.vergleiche});

  /// Nur verglichene Geräte (ohne „neu“), in der Reihenfolge des Reports.
  final List<GeraetVergleich> vergleiche;

  static String beschriftung(GeraetVergleich v) =>
      '${v.geraet.kuerzel}${v.seite == null ? '' : ' ${v.seite!.name}'}';

  @override
  Widget build(BuildContext context) {
    final farben = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final gruppen = <BarChartGroupData>[
      for (var i = 0; i < vergleiche.length; i++)
        BarChartGroupData(
          x: i,
          barsSpace: 2,
          barRods: [
            // letztes Mal als Umriss, heute gefüllt
            BarChartRodData(
                toY: vergleiche[i].topLetztes!.gewichtKg,
                color: Colors.transparent,
                borderSide: BorderSide(color: farben.outline, width: 1.2),
                width: 7),
            BarChartRodData(
                toY: vergleiche[i].topHeute.gewichtKg,
                color: einstufungFarbe(vergleiche[i].einstufung, farben),
                width: 7),
          ],
        ),
    ];

    final maxKg = vergleiche.fold<double>(
        0, (m, v) => math.max(m, math.max(v.topHeute.gewichtKg, v.topLetztes!.gewichtKg)));
    final schritt = maxKg > 60 ? 20.0 : 10.0;
    final grenze = math.max(schritt, (maxKg * 1.04 / schritt).ceil() * schritt);

    // [Änderung 0.3.2] Platz für die Beschriftung aus der echten Textgrösse
    // (Schrift 130 %): Die Zahlen der Achse wurden unten von den Balken
    // überdeckt, die letzte Zahl rechts abgeschnitten (Rückmeldung 11.12.).
    final achsStil = text.labelSmall?.copyWith(color: farben.onSurfaceVariant);
    final geraetStil = text.labelMedium;
    final achsGroessen = [
      for (var w = 0.0; w <= grenze + 0.001; w += schritt)
        textGroesse(context, formatZahl(w, stellen: 0), achsStil),
    ];
    final achsHoehe = achsGroessen.fold<double>(0, (m, s) => math.max(m, s.height));
    final geraetGroessen = [
      for (final v in vergleiche) textGroesse(context, beschriftung(v), geraetStil),
    ];
    final geraetBreite = geraetGroessen.fold<double>(0, (m, s) => math.max(m, s.width));
    final geraetHoehe = geraetGroessen.fold<double>(0, (m, s) => math.max(m, s.height));
    // Links: Gerätenamen (die „0“ ragt zur Hälfte hinein); rechts: halbe
    // Breite der letzten Achsenzahl.
    final links = math.max(geraetBreite + 10, achsGroessen.first.width / 2 + 4);
    final rechts = achsGroessen.last.width / 2 + 4;
    final zeile = math.max(26.0, geraetHoehe + 6);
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
              minY: 0,
              maxY: grenze,
              barTouchData: BarTouchData(enabled: false),
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                drawVerticalLine: false,
                checkToShowHorizontalLine: (w) => w == 0,
                getDrawingHorizontalLine: (w) =>
                    FlLine(color: farben.onSurfaceVariant, strokeWidth: 1.2),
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
                      child: Text(formatZahl(w, stellen: 0), style: achsStil, softWrap: false),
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
          'Top-Satz in kg: Umriss = letztes Mal, gefüllt = heute (Farbe = Einstufung).',
          style: text.bodySmall?.copyWith(color: farben.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Grafik-Block im Report (Titel + Grafik); leer, wenn kein Gerät einen
/// Vergleich hat (z. B. erste Session).
class ReportGrafikBlock extends StatelessWidget {
  const ReportGrafikBlock({super.key, required this.report});

  final SessionReport report;

  @override
  Widget build(BuildContext context) {
    final vergleiche =
        report.vergleiche.where((v) => v.einstufung != Einstufung.neu).toList();
    if (vergleiche.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Grafik', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ReportGrafik(vergleiche: vergleiche),
        ],
      ),
    );
  }
}
