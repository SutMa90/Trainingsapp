// [Änderung M2] I-30 (vorgezogen 29.11.2026): Gerätekacheln in der gewohnten
// Reihenfolge der letzten Sessions am Standort.
//
// Regeln (Backlog I-30, Entscheide 22.11.2026):
// - Pro Session zählt die Position der ersten Nutzung eines Geräts, auf 0–1
//   normiert (Position / Anzahl benutzter Geräte); nicht benutzte Geräte
//   zählen in dieser Session als „ganz hinten“ (1).
// - Gewichteter Schnitt der letzten 10 Sessions mit Sätzen am Standort,
//   neuere zählen mehr (1 → 0,8 → 0,64 …).
// - Bei gleichem Wert bleibt die bisherige Reihenfolge (Kürzel).
// - Berechnet nur beim Öffnen der Session (ohne deren eigene Sätze): während
//   der Session verschiebt sich nichts; neu angelegte Geräte kommen ans Ende.
// Kein neues Feld im Datenmodell. Reine Dart-Datei (kein Flutter).

import 'package:drift/drift.dart';

import 'datenbank.dart';

const reihenfolgeAnzahlSessions = 10;
const reihenfolgeGewichtFaktor = 0.8;

/// Wert pro Gerät (kleiner = weiter vorne) aus den Nutzungsfolgen der
/// Sessions [folgen] (neueste zuerst; je Session die Geräte in der
/// Reihenfolge ihrer ersten Nutzung).
Map<int, double> reihenfolgeWerte(
  List<List<int>> folgen,
  Iterable<int> geraete, {
  double faktor = reihenfolgeGewichtFaktor,
}) {
  final werte = <int, double>{};
  for (final g in geraete) {
    var summe = 0.0, gewichte = 0.0, w = 1.0;
    for (final folge in folgen) {
      final i = folge.indexOf(g);
      summe += w * (i < 0 ? 1.0 : i / folge.length);
      gewichte += w;
      w *= faktor;
    }
    werte[g] = gewichte == 0 ? 1.0 : summe / gewichte;
  }
  return werte;
}

extension ReihenfolgeLogik on Datenbank {
  /// Werte für alle Geräte des Standorts aus den letzten Sessions mit
  /// Sätzen dort (ohne die Session [ohneSessionId]).
  Future<Map<int, double>> gewohnteReihenfolge(
    int standortId, {
    int? ohneSessionId,
    int anzahl = reihenfolgeAnzahlSessions,
  }) async {
    final alle = await (select(sessions)
          ..where((s) =>
              s.standortId.equals(standortId) &
              (ohneSessionId == null
                  ? const Constant(true)
                  : s.id.equals(ohneSessionId).not()))
          ..orderBy([(s) => OrderingTerm.desc(s.datum), (s) => OrderingTerm.desc(s.id)]))
        .get();
    final folgen = <List<int>>[];
    for (final s in alle) {
      if (folgen.length >= anzahl) break;
      final saetzeDerSession = await (select(saetze)
            ..where((x) => x.sessionId.equals(s.id))
            ..orderBy([(x) => OrderingTerm.asc(x.id)]))
          .get();
      final folge = <int>[];
      for (final x in saetzeDerSession) {
        if (!folge.contains(x.geraetId)) folge.add(x.geraetId);
      }
      if (folge.isNotEmpty) folgen.add(folge);
    }
    final geraeteHier = await (select(geraete)
          ..where((g) => g.standortId.equals(standortId)))
        .get();
    return reihenfolgeWerte(folgen, geraeteHier.map((g) => g.id));
  }
}
