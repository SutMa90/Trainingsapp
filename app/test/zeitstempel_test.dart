// [Änderung M2] I-31 Zeitstempel: Zeitpunkt pro Satz, Session-Abschnitte
// (Start/Ende, Wiederaufnahme, automatisches Ende), Dauer.

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainingsapp/data/db/datenbank.dart';
import 'package:trainingsapp/data/db/satz_logik.dart';
import 'package:trainingsapp/data/db/session_logik.dart';

void main() {
  late Datenbank db;
  late int nord, a2;

  setUp(() async {
    db = Datenbank(NativeDatabase.memory());
    nord = await db.legeStandortAn('Nordstadt');
    a2 = await db.into(db.geraete).insert(GeraeteCompanion.insert(
        standortId: nord, kuerzel: 'A2', einheit: Einheit.kg));
  });
  tearDown(() => db.close());

  DateTime um(int h, int m, [int s = 0]) => DateTime(2026, 11, 30, h, m, s);

  Future<int> satz(int session, DateTime t, [double kg = 80]) => db.speichereSatz(
      sessionId: session,
      geraetId: a2,
      wiederholungen: 15,
      eingabewert: kg,
      einheit: Einheit.kg,
      jetzt: t);

  Future<Satz> lies(int id) =>
      (db.select(db.saetze)..where((s) => s.id.equals(id))).getSingle();

  test('Zeittext und Dauer', () {
    expect(zeitText(DateTime(2026, 1, 2, 3, 4, 5)), '2026-01-02 03:04:05');
    expect(ausZeitText('2026-01-02 03:04:05'), DateTime(2026, 1, 2, 3, 4, 5));
    expect(ausZeitText(null), isNull);
  });

  test('Start, Satz-Zeitpunkt, Beenden, Wiederaufnahme = 2 Abschnitte', () async {
    final s = await db.starteSession(standortId: nord, heute: '2026-11-30', jetzt: um(18, 0));
    final id = await satz(s, um(18, 5, 30));
    expect((await lies(id)).zeitpunkt, '2026-11-30 18:05:30');
    await db.beendeSession(s, jetzt: um(18, 40));
    await db.nimmSessionWiederAuf(s, '2026-11-30', jetzt: um(19, 0));
    // Erneutes „Session starten“ bei laufender Session: kein weiterer Abschnitt
    await db.starteSession(standortId: nord, heute: '2026-11-30', jetzt: um(19, 1));
    await satz(s, um(19, 10));
    await db.beendeSession(s, jetzt: um(19, 20));

    final a = await db.abschnitteDerSession(s);
    expect(a.map((x) => (x.nr, x.start, x.ende, x.automatisch)), [
      (1, '2026-11-30 18:00:00', '2026-11-30 18:40:00', false),
      (2, '2026-11-30 19:00:00', '2026-11-30 19:20:00', false),
    ]);
    expect(dauerDerAbschnitte(a), const Duration(minutes: 60));
  });

  test('Start am selben Tag nach dem Beenden = neuer Abschnitt', () async {
    final s = await db.starteSession(standortId: nord, heute: '2026-11-30', jetzt: um(8, 0));
    await satz(s, um(8, 10));
    await db.beendeSession(s, jetzt: um(8, 30));
    expect(await db.starteSession(standortId: nord, heute: '2026-11-30', jetzt: um(17, 0)), s);
    expect((await db.abschnitteDerSession(s)).length, 2);
  });

  test('Tageswechsel: Ende = letzter Satz im Abschnitt, „automatisch“', () async {
    final s = await db.starteSession(standortId: nord, heute: '2026-11-30', jetzt: um(20, 0));
    await satz(s, um(20, 10));
    await satz(s, um(20, 25, 12));
    expect(await db.schliesseVergangeneSessions('2026-12-01'), 1);
    final a = (await db.abschnitteDerSession(s)).single;
    expect(a.ende, '2026-11-30 20:25:12');
    expect(a.automatisch, isTrue);
  });

  test('Leere Session wird verworfen – samt Abschnitt', () async {
    final s = await db.starteSession(standortId: nord, heute: '2026-11-30', jetzt: um(9, 0));
    expect(await db.beendeSession(s, jetzt: um(9, 5)), BeendenErgebnis.leerVerworfen);
    expect(await db.select(db.sessionAbschnitte).get(), isEmpty);
  });

  test('„Wie letztes Mal“: gleicher Zeitpunkt; Bearbeiten behält die Zeit', () async {
    final alt = await db.starteSession(standortId: nord, heute: '2026-11-29', jetzt: um(7, 0));
    await satz(alt, um(7, 1));
    await satz(alt, um(7, 3), 85);
    await db.beendeSession(alt, jetzt: um(7, 30));
    final s = await db.starteSession(standortId: nord, heute: '2026-11-30', jetzt: um(18, 0));
    final ids = await db.wieLetztesMal(s, a2, jetzt: um(18, 2, 7));
    final saetze = [for (final i in ids) await lies(i)];
    expect(saetze.map((x) => x.zeitpunkt).toSet(), {'2026-11-30 18:02:07'});

    await db.aendereSatz(
        satzId: ids.first,
        heute: '2026-11-30',
        wiederholungen: 12,
        eingabewert: 82.5,
        einheit: Einheit.kg);
    final geaendert = await lies(ids.first);
    expect(geaendert.wiederholungen, 12);
    expect(geaendert.zeitpunkt, '2026-11-30 18:02:07');
  });

  test('Session löschen löscht die Abschnitte mit', () async {
    final s = await db.starteSession(standortId: nord, heute: '2026-11-30', jetzt: um(9, 0));
    await satz(s, um(9, 1));
    await db.loescheSession(s);
    expect(await db.select(db.sessionAbschnitte).get(), isEmpty);
  });
}
