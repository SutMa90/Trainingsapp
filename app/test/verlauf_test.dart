// [Änderung M2] I-01 Stufe 1: Verlauf pro Gerät (Logik und Oberfläche).

import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainingsapp/data/db/datenbank.dart';
import 'package:trainingsapp/data/db/session_logik.dart';
import 'package:trainingsapp/data/db/verlauf_logik.dart';
import 'package:trainingsapp/main.dart';

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  late Datenbank db;
  late Geraet a2, l1, c3;

  setUpAll(() async {
    db = Datenbank(DatabaseConnection(NativeDatabase.memory(),
        closeStreamsSynchronously: true));
    final nord = await db.legeStandortAn('Nordstadt');
    final sued = await db.legeStandortAn('Südstadt');
    Future<Geraet> geraet(int ort, String k, String? f,
        {bool lr = false}) async {
      final id = await db.into(db.geraete).insert(GeraeteCompanion.insert(
          standortId: ort,
          kuerzel: k,
          funktion: Value(f),
          einheit: Einheit.kg,
          linksRechtsGetrennt: Value(lr)));
      return (db.select(db.geraete)..where((g) => g.id.equals(id))).getSingle();
    }

    a2 = await geraet(nord, 'A2', 'Leg Press');
    l1 = await geraet(sued, 'L1', ' leg press ');
    c3 = await geraet(nord, 'C3', null, lr: true);
    Future<void> session(int ort, String datum, List<(Geraet, int, double, String?)> s) async {
      final id = await db.into(db.sessions).insert(
          SessionsCompanion.insert(datum: datum, standortId: ort));
      final nr = <int, int>{};
      for (final (g, wdh, kg, notiz) in s) {
        nr[g.id] = (nr[g.id] ?? 0) + 1;
        await db.into(db.saetze).insert(SaetzeCompanion.insert(
            sessionId: id,
            geraetId: g.id,
            satzNr: nr[g.id]!,
            wiederholungen: wdh,
            eingabewert: kg,
            eingabeeinheit: Einheit.kg,
            gewichtKg: kg,
            notiz: Value(notiz)));
      }
    }

    await session(nord, '2026-11-01', [(a2, 15, 80, null), (a2, 12, 85, 'schwer')]);
    await session(sued, '2026-11-05', [(l1, 15, 90, null)]);
    await session(nord, '2026-11-10', [(c3, 10, 20, null), (a2, 15, 90, 'Sitz 4')]);
  });
  tearDownAll(() => db.close());

  test('Verlauf: neueste zuerst, Sätze pro Session, Notizen', () async {
    final v = await db.verlaufAmGeraet(a2);
    expect(v.map((e) => e.session.datum), ['2026-11-10', '2026-11-01']);
    expect(v.first.saetze.map((s) => s.notiz), ['Sitz 4']);
    expect(v.last.saetze.map((s) => s.satzNr), [1, 2]);
    expect(v.last.maxKg, 85);
    expect(v.every((e) => !e.andererStandort), isTrue);
  });

  test('Gleiche Funktion am anderen Standort nur auf Wunsch', () async {
    expect((await db.gleicheFunktionAnderswo(a2)).map((g) => g.kuerzel), ['L1']);
    final v = await db.verlaufAmGeraet(a2, andereStandorte: true);
    expect(v.map((e) => '${e.session.datum} ${e.geraet.kuerzel} ${e.andererStandort}'),
        ['2026-11-10 A2 false', '2026-11-05 L1 true', '2026-11-01 A2 false']);
    expect(await db.gleicheFunktionAnderswo(c3), isEmpty);
  });

  testWidgets('Verlauf aus dem Erfassungsfenster (Handy-Simulation)', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(bottom: 144);
    tester.view.viewPadding = const FakeViewPadding(bottom: 144);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    Future<void> warte() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    Future<void> tippe(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pump();
      await tester.tap(f);
      await warte();
    }

    await tester.runAsync(
        () => db.starteSession(standortId: a2.standortId, heute: '2026-11-12'));
    await tester.pumpWidget(
        TrainingsApp(db: db, jetzt: () => DateTime(2026, 11, 12, 18)));
    await warte();
    await tippe(find.text('A2'));
    await tippe(find.byTooltip('Verlauf'));
    expect(find.text('Verlauf A2 · Leg Press'), findsOneWidget);
    expect(find.text('10.11.2026 · Nordstadt'), findsOneWidget);
    expect(find.textContaining('vor 2 Tagen'), findsOneWidget);
    expect(find.textContaining('· Sitz 4'), findsOneWidget);
    expect(find.textContaining('Südstadt'), findsNothing);

    await tippe(find.byType(Switch));
    expect(find.text('05.11.2026 · Südstadt · L1'), findsOneWidget);

    // Zurück ins Erfassungsfenster
    await tippe(find.byType(BackButton));
    expect(find.text('Satz speichern'), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 60)));
}
