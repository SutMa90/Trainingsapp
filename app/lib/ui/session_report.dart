import 'package:flutter/material.dart';

import '../data/db/datenbank.dart';
import '../data/db/report_logik.dart';
import '../data/db/report_text.dart';
import '../data/db/session_logik.dart';
import 'format.dart';
import 'laufende_session.dart';
import 'report_grafik.dart';

/// [Änderung M3] WP3.5 Farbe einer Einstufung, in hell und dunkel mit
/// Kontrast ≥ 3 : 1 zum Hintergrund (Vorschlag: grün / grau / orange / Akzent).
Color einstufungFarbe(Einstufung e, ColorScheme farben) {
  final dunkel = farben.brightness == Brightness.dark;
  return switch (e) {
    Einstufung.fortschritt => dunkel ? const Color(0xFF81C784) : const Color(0xFF2E7D32),
    Einstufung.stabil => farben.onSurfaceVariant,
    Einstufung.rueckgang => dunkel ? const Color(0xFFFFAB91) : const Color(0xFFD84315),
    Einstufung.neu => farben.primary,
  };
}

IconData einstufungSymbol(Einstufung e) => switch (e) {
  Einstufung.fortschritt => Icons.trending_up,
  Einstufung.stabil => Icons.trending_flat,
  Einstufung.rueckgang => Icons.trending_down,
  Einstufung.neu => Icons.fiber_new_outlined,
};

/// Öffnet den Report der Session [sessionId].
Future<void> zeigeSessionReport(
  BuildContext context, {
  required Datenbank db,
  required int sessionId,
  DateTime Function() jetzt = DateTime.now,
}) =>
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SessionReportSeite(db: db, sessionId: sessionId, jetzt: jetzt),
    ));

/// [Änderung M3] WP3.5 Session-Report als Text (F9). Öffnet sich nach
/// „Session beenden“ ([nachBeenden], dann mit „Wieder aufnehmen“) und über
/// „Report“ in der Session-Ansicht.
class SessionReportSeite extends StatefulWidget {
  const SessionReportSeite({
    super.key,
    required this.db,
    required this.sessionId,
    this.jetzt = DateTime.now,
    this.nachBeenden = false,
  });

  final Datenbank db;
  final int sessionId;
  final DateTime Function() jetzt;
  final bool nachBeenden;

  @override
  State<SessionReportSeite> createState() => _SessionReportSeiteState();
}

class _SessionReportSeiteState extends State<SessionReportSeite> {
  late final Future<SessionReport> _report = widget.db.sessionReport(widget.sessionId);

  Future<void> _wiederAufnehmen() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.db.nimmSessionWiederAuf(
        widget.sessionId,
        isoDatum(widget.jetzt()),
        jetzt: widget.jetzt(),
      );
      navigator.pushReplacement(MaterialPageRoute(
        builder: (_) => LaufendeSessionSeite(
          db: widget.db,
          sessionId: widget.sessionId,
          jetzt: widget.jetzt,
        ),
      ));
    } on StateError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SessionReport>(
      future: _report,
      builder: (context, snap) {
        final r = snap.data;
        // [Änderung WP3.6] zweizeilig: bei grosser Schrift wurde der Ort abgeschnitten
        final untertitel =
            r == null ? null : '${formatDatum(r.session.datum)} · ${r.standort.name}';
        final wiederAufnehmen = widget.nachBeenden &&
            r != null &&
            r.session.abgeschlossen &&
            r.session.datum == isoDatum(widget.jetzt());
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Report'),
                if (untertitel != null)
                  Text(untertitel, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
          bottomNavigationBar: widget.nachBeenden
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        if (wiederAufnehmen) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _wiederAufnehmen,
                              icon: const Icon(Icons.replay),
                              label: const Text('Wieder aufnehmen'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                            ),
                            child: const Text('Fertig'),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
          body: snap.hasError
              ? Center(child: Text('Fehler beim Erstellen des Reports: ${snap.error}'))
              : r == null
                  ? const Center(child: CircularProgressIndicator())
                  : _ReportInhalt(report: r),
        );
      },
    );
  }
}

class _ReportInhalt extends StatelessWidget {
  const _ReportInhalt({required this.report});

  final SessionReport report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final text = Theme.of(context).textTheme;
    final farben = Theme.of(context).colorScheme;
    final kinder = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(reportKopf(r).join('\n'), style: text.bodyLarge),
      ),
      // [Änderung M3] WP3.7: Dauer, Abschnitte, Ø Pause (nur mit Zeitangaben)
      if (reportZeiten(r).isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.schedule, size: 20, color: farben.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                // Zahl und Einheit nicht trennen („3:01 min“), nur bei „·“ umbrechen
                child: Text(
                  reportZeiten(r)
                      .map((z) => z.split(' · ').map((t) => t.replaceAll(' ', ' ')).join(' · '))
                      .join('\n'),
                  style: text.bodyMedium?.copyWith(color: farben.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
    ];

    // [Änderung M3] WP3.6: Grafik unter dem Kopf
    kinder.add(ReportGrafikBlock(report: r));

    for (final e in Einstufung.values) {
      final liste = r.mit(e);
      if (liste.isEmpty) continue;
      final farbe = einstufungFarbe(e, farben);
      kinder.add(Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Row(
          children: [
            Icon(einstufungSymbol(e), color: farbe),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${einstufungTitel[e]} (${liste.length})',
                style: text.titleMedium?.copyWith(color: farbe, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ));
      for (final v in liste) {
        kinder.add(_GeraetZeile(vergleich: v, farbe: farbe));
      }
    }

    if (r.auffaellig.isNotEmpty) {
      kinder.add(_Abschnitt(
        symbol: Icons.warning_amber_rounded,
        titel: 'Auffällig',
        zeilen: [
          for (final v in r.auffaellig)
            for (final h in v.auffaelligkeiten) '${reportGeraet(v.geraet, v.seite)}: $h',
        ],
      ));
    }
    if (r.nichtGemacht.isNotEmpty) {
      kinder.add(_Abschnitt(
        symbol: Icons.remove_circle_outline,
        titel: 'Nicht gemacht',
        untertitel: 'waren in der letzten Session hier',
        zeilen: [for (final n in r.nichtGemacht) reportGeraet(n.geraet)],
      ));
    }
    if (r.laengerNichtGemacht.isNotEmpty) {
      kinder.add(_Abschnitt(
        symbol: Icons.history,
        titel: 'Seit mehr als 4 Wochen nicht gemacht',
        zeilen: [
          for (final n in r.laengerNichtGemacht) '${reportGeraet(n.geraet)} (${n.tage} Tage)',
        ],
      ));
    }
    if (r.vergleiche.isEmpty) {
      kinder.add(const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Keine Sätze in dieser Session.'),
      ));
    }
    kinder.add(const SizedBox(height: 16));
    return ListView(children: kinder);
  }
}

/// Ein Gerät (bzw. eine Seite) im Report: Kürzel + Funktion, darunter
/// „heute … – letztes Mal …“ und Volumen, Pause, Höchstwert.
class _GeraetZeile extends StatelessWidget {
  const _GeraetZeile({required this.vergleich, required this.farbe});

  final GeraetVergleich vergleich;
  final Color farbe;

  @override
  Widget build(BuildContext context) {
    final v = vergleich;
    final text = Theme.of(context).textTheme;
    final grau = Theme.of(context).colorScheme.onSurfaceVariant;
    final details = <String>[];
    final p = v.volumenProzent;
    if (v.topLetztes != null) {
      if (p != null) details.add('Volumen ${formatProzent(p)}');
      if (v.heute.length != v.letztes.length) {
        details.add('${v.heute.length} statt ${v.letztes.length} Sätze');
      }
      if (v.tageSeitLetztemMal! > pauseHinweisTage) {
        details.add('letztes Mal vor ${v.tageSeitLetztemMal} Tagen');
      }
    } else {
      details.add(v.heute.length == 1 ? '1 Satz' : '${v.heute.length} Sätze');
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(48, 6, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(reportGeraet(v.geraet, v.seite), style: text.titleSmall),
              ),
              if (v.neuerHoechstwert)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.emoji_events_outlined, size: 18, color: farbe),
                    const SizedBox(width: 2),
                    Text('Höchstwert', style: text.labelMedium?.copyWith(color: farbe)),
                  ],
                ),
            ],
          ),
          Text('heute ${reportSatz(v.topHeute, v.geraet)}', style: text.bodyMedium),
          if (v.topLetztes != null)
            Text(
              'letztes Mal ${reportSatz(v.topLetztes!, v.geraet)}',
              style: text.bodyMedium?.copyWith(color: grau),
            ),
          Text(details.join(' · '), style: text.bodySmall?.copyWith(color: grau)),
        ],
      ),
    );
  }
}

class _Abschnitt extends StatelessWidget {
  const _Abschnitt({
    required this.symbol,
    required this.titel,
    required this.zeilen,
    this.untertitel,
  });

  final IconData symbol;
  final String titel;
  final String? untertitel;
  final List<String> zeilen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final grau = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(symbol, color: grau),
              const SizedBox(width: 8),
              Expanded(child: Text(titel, style: text.titleMedium)),
            ],
          ),
          if (untertitel != null)
            Padding(
              padding: const EdgeInsets.only(left: 32),
              child: Text(untertitel!, style: text.bodySmall?.copyWith(color: grau)),
            ),
          for (final z in zeilen)
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 4, 0, 0),
              child: Text(z, style: text.bodyMedium),
            ),
        ],
      ),
    );
  }
}
