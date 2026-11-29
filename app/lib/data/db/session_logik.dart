// WP2.1 Session starten / beenden (F4) – Regeln gemäss DATENMODELL R1.4
// [Änderung M2]. Reine Dart-Datei (kein Flutter), dadurch ohne Bildschirm
// testbar. „heute“ wird immer von aussen übergeben (Text JJJJ-MM-TT).

import 'package:drift/drift.dart';

import '../../version.dart';
import 'datenbank.dart';

/// Kalendertag als Text `JJJJ-MM-TT` (Ortszeit).
String isoDatum(DateTime t) => '${t.year.toString().padLeft(4, '0')}-'
    '${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';

/// [Änderung M2] I-31: Zeitpunkt als Text `JJJJ-MM-TT HH:MM:SS` (Ortszeit).
String zeitText(DateTime t) =>
    '${isoDatum(t)} ${t.hour.toString().padLeft(2, '0')}:'
    '${t.minute.toString().padLeft(2, '0')}:'
    '${t.second.toString().padLeft(2, '0')}';

/// Zeitpunkt-Text → DateTime (Ortszeit); null bei leer oder ungültig.
DateTime? ausZeitText(String? t) =>
    t == null ? null : DateTime.tryParse(t.replaceFirst(' ', 'T'));

/// Summe der beendeten Abschnitte; null, wenn es keine gibt (z. B. importiert).
Duration? dauerDerAbschnitte(List<SessionAbschnitt> abschnitte) {
  Duration? summe;
  for (final a in abschnitte) {
    final s = ausZeitText(a.start), e = ausZeitText(a.ende);
    if (s == null || e == null) continue;
    summe = (summe ?? Duration.zero) + e.difference(s);
  }
  return summe;
}

/// Vorbelegung des Start-Bildschirms.
class StartVorschlag {
  final List<Standort> standorte;

  /// Standort der zuletzt erfassten Session (falls vorhanden).
  final int? letzterStandortId;

  /// Letztes bekanntes Körpergewicht (R2.6).
  final double? letztesKoerpergewichtKg;

  const StartVorschlag({
    required this.standorte,
    this.letzterStandortId,
    this.letztesKoerpergewichtKg,
  });
}

/// Laufende (nicht abgeschlossene) Session mit Standort.
class LaufendeSession {
  final TrainingsSession session;
  final Standort standort;
  const LaufendeSession({required this.session, required this.standort});
}

/// Ergebnis von „Session beenden“.
enum BeendenErgebnis { beendet, leerVerworfen }

extension SessionLogik on Datenbank {
  /// Keine Session über mehrere Tage: Sessions vor [heute], die noch laufen,
  /// werden abgeschlossen – oder verworfen, wenn sie keine Sätze haben.
  /// Gibt die Anzahl betroffener Sessions zurück.
  Future<int> schliesseVergangeneSessions(String heute) {
    return transaction(() async {
      final alte = await (select(sessions)
            ..where((s) =>
                s.abgeschlossen.equals(false) & s.datum.isSmallerThanValue(heute)))
          .get();
      for (final s in alte) {
        await _beende(s.id, jetzt: DateTime.now(), automatisch: true);
      }
      return alte.length;
    });
  }

  /// Die laufende Session (höchstens eine) als Live-Abfrage.
  Stream<LaufendeSession?> beobachteLaufendeSession() {
    final q = select(sessions).join([
      innerJoin(standorte, standorte.id.equalsExp(sessions.standortId)),
    ])
      ..where(sessions.abgeschlossen.equals(false))
      ..orderBy([OrderingTerm.desc(sessions.id)])
      ..limit(1);
    return q.watchSingleOrNull().map((r) => r == null
        ? null
        : LaufendeSession(
            session: r.readTable(sessions), standort: r.readTable(standorte)));
  }

  Future<LaufendeSession?> laufendeSession() =>
      beobachteLaufendeSession().first;

  /// Eine Session als Live-Abfrage (z. B. um ein automatisches Ende zu sehen).
  Stream<TrainingsSession?> beobachteSession(int id) =>
      (select(sessions)..where((s) => s.id.equals(id))).watchSingleOrNull();

  /// Standorte, letzter Standort und letztes Körpergewicht.
  Future<StartVorschlag> startVorschlag() async {
    final alle = await (select(standorte)
          ..orderBy([(s) => OrderingTerm.asc(s.name)]))
        .get();
    final letzte = await (select(sessions)
          ..orderBy([
            (s) => OrderingTerm.desc(s.datum),
            (s) => OrderingTerm.desc(s.id),
          ])
          ..limit(1))
        .getSingleOrNull();
    final mitGewicht = await (select(sessions)
          ..where((s) => s.koerpergewichtKg.isNotNull())
          ..orderBy([
            (s) => OrderingTerm.desc(s.datum),
            (s) => OrderingTerm.desc(s.id),
          ])
          ..limit(1))
        .getSingleOrNull();
    return StartVorschlag(
      standorte: alle,
      letzterStandortId: letzte?.standortId,
      letztesKoerpergewichtKg: mitGewicht?.koerpergewichtKg,
    );
  }

  /// Legt einen neuen Standort an (R1.1, erweiterbar) und gibt die id zurück.
  Future<int> legeStandortAn(String name) =>
      into(standorte).insert(StandorteCompanion.insert(name: name.trim()));

  /// Startet eine Session am [standortId] für [heute].
  ///
  /// Gibt es heute am selben Standort schon eine Session, wird sie
  /// weitergeführt (eine Session pro Tag und Standort). Läuft bereits eine
  /// andere Session, wird nichts geändert ([StateError]).
  ///
  /// [Änderung M2] Eine neue Session merkt sich die App-Version ([version]).
  Future<int> starteSession({
    required int standortId,
    required String heute,
    double? koerpergewichtKg,
    String version = appVersion,
    DateTime? jetzt,
  }) {
    final zeit = jetzt ?? DateTime.now();
    return transaction(() async {
      final laufend = await (select(sessions)
            ..where((s) => s.abgeschlossen.equals(false)))
          .get();
      final andere = laufend.where(
          (s) => !(s.datum == heute && s.standortId == standortId));
      if (andere.isNotEmpty) {
        throw StateError('Es läuft bereits eine andere Session.');
      }
      final bestehend = await (select(sessions)
            ..where((s) => s.datum.equals(heute) & s.standortId.equals(standortId))
            ..orderBy([(s) => OrderingTerm.asc(s.id)])
            ..limit(1))
          .getSingleOrNull();
      if (bestehend != null) {
        await (update(sessions)..where((s) => s.id.equals(bestehend.id))).write(
          SessionsCompanion(
            abgeschlossen: const Value(false),
            koerpergewichtKg: koerpergewichtKg == null
                ? const Value.absent()
                : Value(koerpergewichtKg),
          ),
        );
        await _oeffneAbschnitt(bestehend.id, zeit);
        return bestehend.id;
      }
      final id = await into(sessions).insert(SessionsCompanion.insert(
        datum: heute,
        standortId: standortId,
        koerpergewichtKg: Value(koerpergewichtKg),
        abgeschlossen: const Value(false),
        appVersion: Value(version),
      ));
      await _oeffneAbschnitt(id, zeit);
      return id;
    });
  }

  /// Beendet die Session bewusst. Ohne Sätze wird sie verworfen.
  Future<BeendenErgebnis> beendeSession(int id, {DateTime? jetzt}) =>
      transaction(() => _beende(id, jetzt: jetzt ?? DateTime.now()));

  /// Nimmt eine versehentlich beendete Session wieder auf – nur am selben Tag
  /// und nur, wenn keine andere Session läuft.
  Future<void> nimmSessionWiederAuf(int id, String heute, {DateTime? jetzt}) {
    final zeit = jetzt ?? DateTime.now();
    return transaction(() async {
      final s = await (select(sessions)..where((x) => x.id.equals(id)))
          .getSingle();
      if (s.datum != heute) {
        throw StateError('Nur Sessions von heute lassen sich wieder aufnehmen.');
      }
      final andere = await (select(sessions)
            ..where((x) => x.abgeschlossen.equals(false) & x.id.equals(id).not()))
          .get();
      if (andere.isNotEmpty) {
        throw StateError('Es läuft bereits eine andere Session.');
      }
      await (update(sessions)..where((x) => x.id.equals(id)))
          .write(const SessionsCompanion(abgeschlossen: Value(false)));
      await _oeffneAbschnitt(id, zeit);
    });
  }

  /// [Änderung M2] Löscht eine von der App erzeugte Session samt Sätzen.
  /// Importierte Sessions (ohne App-Version) sind geschützt ([StateError]).
  Future<void> loescheSession(int id) {
    return transaction(() async {
      final s = await (select(sessions)..where((x) => x.id.equals(id)))
          .getSingle();
      if (s.appVersion == null) {
        throw StateError('Importierte Sessions sind geschützt.');
      }
      await (delete(saetze)..where((x) => x.sessionId.equals(id))).go();
      await (delete(sessions)..where((x) => x.id.equals(id))).go();
    });
  }

  Future<BeendenErgebnis> _beende(int id,
      {required DateTime jetzt, bool automatisch = false}) async {
    final anzahl = saetze.id.count();
    final n = await (selectOnly(saetze)
          ..addColumns([anzahl])
          ..where(saetze.sessionId.equals(id)))
        .map((r) => r.read(anzahl) ?? 0)
        .getSingle();
    if (n == 0) {
      await (delete(sessions)..where((s) => s.id.equals(id))).go();
      return BeendenErgebnis.leerVerworfen;
    }
    await (update(sessions)..where((s) => s.id.equals(id)))
        .write(const SessionsCompanion(abgeschlossen: Value(true)));
    await _schliesseAbschnitt(id, jetzt, automatisch: automatisch);
    return BeendenErgebnis.beendet;
  }

  // ------------------------------------------- [Änderung M2] I-31 Abschnitte

  /// Abschnitte einer Session in ihrer Reihenfolge.
  Future<List<SessionAbschnitt>> abschnitteDerSession(int sessionId) =>
      (select(sessionAbschnitte)
            ..where((a) => a.sessionId.equals(sessionId))
            ..orderBy([(a) => OrderingTerm.asc(a.nr)]))
          .get();

  /// Abschnitte einer Session als Live-Abfrage.
  Stream<List<SessionAbschnitt>> beobachteAbschnitteDerSession(int sessionId) =>
      (select(sessionAbschnitte)
            ..where((a) => a.sessionId.equals(sessionId))
            ..orderBy([(a) => OrderingTerm.asc(a.nr)]))
          .watch();

  /// Abschnitte aller Sessions (für Dauer in der Session-Liste).
  Stream<Map<int, List<SessionAbschnitt>>> beobachteAbschnitte() =>
      (select(sessionAbschnitte)..orderBy([(a) => OrderingTerm.asc(a.nr)]))
          .watch()
          .map((l) {
        final m = <int, List<SessionAbschnitt>>{};
        for (final a in l) {
          (m[a.sessionId] ??= []).add(a);
        }
        return m;
      });

  /// Beginnt einen Abschnitt, falls keiner offen ist.
  Future<void> _oeffneAbschnitt(int sessionId, DateTime jetzt) async {
    final alle = await abschnitteDerSession(sessionId);
    if (alle.any((a) => a.ende == null)) return;
    await into(sessionAbschnitte).insert(SessionAbschnitteCompanion.insert(
      sessionId: sessionId,
      nr: alle.length + 1,
      start: zeitText(jetzt),
    ));
  }

  /// Schliesst den offenen Abschnitt. Automatisch (Tageswechsel): Ende = Zeit
  /// des letzten Satzes im Abschnitt, sonst sein Start.
  Future<void> _schliesseAbschnitt(int sessionId, DateTime jetzt,
      {required bool automatisch}) async {
    for (final a in await abschnitteDerSession(sessionId)) {
      if (a.ende != null) continue;
      var ende = zeitText(jetzt);
      if (automatisch) {
        final letzte = saetze.zeitpunkt.max();
        final q = selectOnly(saetze)
          ..addColumns([letzte])
          ..where(saetze.sessionId.equals(sessionId) &
              saetze.zeitpunkt.isBiggerOrEqualValue(a.start));
        ende = await q.map((r) => r.read(letzte)).getSingle() ?? a.start;
      }
      await (update(sessionAbschnitte)..where((x) => x.id.equals(a.id))).write(
          SessionAbschnitteCompanion(
              ende: Value(ende), automatisch: Value(automatisch)));
    }
  }
}
