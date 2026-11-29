import 'package:flutter/material.dart';

import '../data/db/datenbank.dart';
import '../data/db/satz_logik.dart' show tageZwischen;
import '../data/db/verlauf_logik.dart';
import 'format.dart';

/// [Änderung M2] I-01 Stufe 1: Verlauf eines Geräts als Tabelle.
Future<void> zeigeVerlauf(
  BuildContext context, {
  required Datenbank db,
  required Geraet geraet,
  required String heute,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute(
      builder: (_) => GeraetVerlauf(db: db, geraet: geraet, heute: heute),
    ),
  );
}

class GeraetVerlauf extends StatefulWidget {
  const GeraetVerlauf({
    super.key,
    required this.db,
    required this.geraet,
    required this.heute,
  });

  final Datenbank db;
  final Geraet geraet;

  /// Heutiges Datum `JJJJ-MM-TT` (für „vor X Tagen“).
  final String heute;

  @override
  State<GeraetVerlauf> createState() => _GeraetVerlaufState();
}

class _GeraetVerlaufState extends State<GeraetVerlauf> {
  bool _andere = false;
  List<Geraet> _anderswo = const [];
  List<VerlaufEintrag>? _eintraege;

  @override
  void initState() {
    super.initState();
    _lade();
  }

  Future<void> _lade() async {
    final anderswo = await widget.db.gleicheFunktionAnderswo(widget.geraet);
    final e = await widget.db.verlaufAmGeraet(
      widget.geraet,
      andereStandorte: _andere,
    );
    if (!mounted) return;
    setState(() {
      _anderswo = anderswo;
      _eintraege = e;
    });
  }

  String _vorTagen(String datum) {
    if (widget.heute.length != 10) return formatDatum(datum);
    final t = tageZwischen(datum, widget.heute);
    return switch (t) {
      0 => 'heute',
      1 => 'gestern',
      _ => 'vor $t Tagen',
    };
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.geraet;
    final text = Theme.of(context).textTheme;
    final farben = Theme.of(context).colorScheme;
    final grau = farben.onSurfaceVariant;
    final eintraege = _eintraege;
    return Scaffold(
      appBar: AppBar(
        title: Text('Verlauf ${g.kuerzel}${g.funktion != null ? ' · ${g.funktion}' : ''}'),
      ),
      body: eintraege == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                16 + MediaQuery.of(context).viewPadding.bottom,
              ),
              children: [
                if (_anderswo.isNotEmpty)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Auch ${_anderswo.map((a) => a.kuerzel).join(', ')} '
                      'am anderen Standort (gleiche Funktion)',
                    ),
                    value: _andere,
                    onChanged: (v) {
                      setState(() => _andere = v);
                      _lade();
                    },
                  ),
                if (eintraege.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text('Noch keine Sätze an diesem Gerät.'),
                  ),
                for (final e in eintraege)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: e.andererStandort
                        ? farben.secondaryContainer
                        : farben.surfaceContainerHigh,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${formatDatum(e.session.datum)} · ${e.standort.name}'
                            '${e.andererStandort ? ' · ${e.geraet.kuerzel}' : ''}',
                            style: text.titleSmall,
                          ),
                          Text(
                            '${_vorTagen(e.session.datum)} · '
                            'max. ${formatZahl(e.maxKg)} kg',
                            style: text.bodySmall?.copyWith(color: grau),
                          ),
                          const SizedBox(height: 6),
                          for (final s in e.saetze) ...[
                            Text(
                              'Satz ${s.satzNr}'
                              '${s.seite == null ? '' : ' ${s.seite!.name}'}: '
                              '${s.wiederholungen} × '
                              '${formatZahl(s.eingabewert)} ${s.eingabeeinheit.name}',
                              style: text.bodyMedium,
                            ),
                            Text(
                              '   ${e.geraet.assistiert ? 'effektiv ' : ''}'
                              '${formatZahl(s.gewichtKg)} kg, '
                              '${formatZahl(ausKg(s.gewichtKg, Einheit.lbs))} lbs'
                              '${s.notiz == null ? '' : ' · ${s.notiz}'}',
                              style: text.bodySmall?.copyWith(color: grau),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
