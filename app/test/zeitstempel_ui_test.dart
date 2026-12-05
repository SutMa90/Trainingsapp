// [Änderung M2] I-31: Anzeige von Dauer, Abschnitten, Uhrzeit und Pause.

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainingsapp/data/db/datenbank.dart';
import 'package:trainingsapp/data/db/satz_logik.dart';
import 'package:trainingsapp/data/db/session_logik.dart';
import 'package:trainingsapp/main.dart';
import 'package:trainingsapp/ui/format.dart';
import 'package:trainingsapp/ui/zeit_anzeige.dart';
import 'package:trainingsapp/version.dart';

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  test('Formate', () {
    expect(formatUhrzeit('2026-11-30 18:42:05'), '18:42');
    expect(formatDauer(const Duration(minutes: 45)), '45 min');
    expect(formatDauer(const Duration(minutes: 72)), '1 h 12 min');
    expect(formatDauer(const Duration(minutes: 120)), '2 h');
    expect(formatPause(const Duration(minutes: 2, seconds: 15)), '+2:15');
    expect(formatPause(const Duration(hours: 1, minutes: 2, seconds: 5)), '+1:02:05');
  });

  late Datenbank db;
  late int nord, a2, b4;

  setUpAll(() async {
    db = Datenbank(DatabaseConnection(NativeDatabase.memory(),
        closeStreamsSynchronously: true));
    nord = await db.legeStandortAn('Nordstadt');
    a2 = await db.into(db.geraete).insert(GeraeteCompanion.insert(
        standortId: nord, kuerzel: 'A2', einheit: Einheit.kg));
    b4 = await db.into(db.geraete).insert(GeraeteCompanion.insert(
        standortId: nord, kuerzel: 'B4', einheit: Einheit.kg));
    DateTime um(int h, int m, [int s = 0]) => DateTime(2026, 11, 30, h, m, s);
    Future<void> satz(int s, int g, DateTime t) => db.speichereSatz(
        sessionId: s, geraetId: g, wiederholungen: 10, eingabewert: 50,
        einheit: Einheit.kg, jetzt: t);
    final s = await db.starteSession(standortId: nord, heute: '2026-11-30', jetzt: um(18, 0));
    await satz(s, a2, um(18, 5));
    await satz(s, a2, um(18, 7, 15));
    await db.beendeSession(s, jetzt: um(18, 40));
    await db.nimmSessionWiederAuf(s, '2026-11-30', jetzt: um(19, 0));
    await satz(s, b4, um(19, 10));
    await db.beendeSession(s, jetzt: um(19, 20));
  });
  tearDownAll(() => db.close());

  test('Uhrzeit und Pause: nach Wiederaufnahme keine Pause über die Lücke', () async {
    final saetze = await db.select(db.saetze).get();
    final abschnitte = await db.select(db.sessionAbschnitte).get();
    expect(zeitAnzeige(saetze, abschnitte).values, ['18:05', '18:07 · +2:15', '19:10']);
  });

  testWidgets('Session-Liste zeigt Dauer, Session-Ansicht Abschnitte und Zeiten',
      (tester) async {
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

    await tester.pumpWidget(
        TrainingsApp(db: db, jetzt: () => DateTime(2026, 12, 1, 9)));
    await warte();
    expect(find.textContaining('Nordstadt · $appVersion'), findsOneWidget);
    expect(find.textContaining('· 1 h'), findsOneWidget);

    await tester.tap(find.text('30.11.2026'));
    await warte();
    expect(find.textContaining('Dauer 1 h'), findsOneWidget);
    expect(find.textContaining('Abschnitt 1: 18:00–18:40'), findsOneWidget);
    expect(find.textContaining('Abschnitt 2: 19:00–19:20'), findsOneWidget);
    expect(find.text('18:07 · +2:15'), findsOneWidget);
    expect(find.text('19:10'), findsOneWidget);
  }, timeout: const Timeout(Duration(seconds: 60)));
}
