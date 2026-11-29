// [Änderung M2] I-01 Stufe 1 (vorgezogen 29.11.2026): Verlauf pro Gerät als
// Tabelle – alle Sessions mit diesem Gerät, neueste zuerst; auf Wunsch auch
// Geräte mit gleicher Funktion an anderen Standorten (Regel wie WP2.3:
// Gross-/Kleinschreibung und Leerzeichen aussen egal).
// Nur lesen – keine Änderung an Daten oder Datenmodell.
// Reine Dart-Datei (kein Flutter), ohne Bildschirm testbar.

import 'package:drift/drift.dart';

import 'datenbank.dart';

/// Eine Session im Verlauf eines Geräts.
class VerlaufEintrag {
  final TrainingsSession session;
  final Standort standort;
  final Geraet geraet;
  final List<Satz> saetze;

  /// true = Gerät mit gleicher Funktion an einem anderen Standort.
  final bool andererStandort;

  const VerlaufEintrag({
    required this.session,
    required this.standort,
    required this.geraet,
    required this.saetze,
    required this.andererStandort,
  });

  /// Höchstes effektives Gewicht dieser Session in kg.
  double get maxKg => saetze.fold(0, (m, s) => s.gewichtKg > m ? s.gewichtKg : m);
}

String? _funktionsSchluessel(String? f) {
  final s = f?.trim().toLowerCase();
  return (s == null || s.isEmpty) ? null : s;
}

extension VerlaufLogik on Datenbank {
  /// Geräte mit gleicher Funktion an anderen Standorten.
  Future<List<Geraet>> gleicheFunktionAnderswo(Geraet geraet) async {
    final f = _funktionsSchluessel(geraet.funktion);
    if (f == null) return const [];
    final andere = await (select(geraete)
          ..where((g) => g.standortId.equals(geraet.standortId).not()))
        .get();
    return andere.where((g) => _funktionsSchluessel(g.funktion) == f).toList();
  }

  /// Verlauf des Geräts [geraet], neueste Session zuerst; mit
  /// [andereStandorte] auch Geräte gleicher Funktion an anderen Standorten.
  Future<List<VerlaufEintrag>> verlaufAmGeraet(Geraet geraet,
      {bool andereStandorte = false}) async {
    final ids = <int, Geraet>{geraet.id: geraet};
    if (andereStandorte) {
      for (final g in await gleicheFunktionAnderswo(geraet)) {
        ids[g.id] = g;
      }
    }
    final q = select(saetze).join([
      innerJoin(sessions, sessions.id.equalsExp(saetze.sessionId)),
      innerJoin(standorte, standorte.id.equalsExp(sessions.standortId)),
    ])
      ..where(saetze.geraetId.isIn(ids.keys))
      ..orderBy([
        OrderingTerm.desc(sessions.datum),
        OrderingTerm.desc(sessions.id),
        OrderingTerm.asc(saetze.id),
      ]);
    final eintraege = <VerlaufEintrag>[];
    final schluessel = <String, int>{}; // Session + Gerät → Index
    for (final r in await q.get()) {
      final satz = r.readTable(saetze);
      final s = r.readTable(sessions);
      final k = '${s.id}/${satz.geraetId}';
      final i = schluessel[k];
      if (i != null) {
        eintraege[i].saetze.add(satz);
        continue;
      }
      schluessel[k] = eintraege.length;
      eintraege.add(VerlaufEintrag(
        session: s,
        standort: r.readTable(standorte),
        geraet: ids[satz.geraetId]!,
        saetze: [satz],
        andererStandort: satz.geraetId != geraet.id,
      ));
    }
    return eintraege;
  }
}
