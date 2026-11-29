// [Änderung M2] I-30: Gerätekacheln in der gewohnten Reihenfolge.

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainingsapp/data/db/datenbank.dart';
import 'package:trainingsapp/data/db/geraete_logik.dart';
import 'package:trainingsapp/data/db/reihenfolge_logik.dart';
import 'package:trainingsapp/data/db/satz_logik.dart';
import 'package:trainingsapp/data/db/session_logik.dart';
import 'package:trainingsapp/main.dart';

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  group('Berechnung', () {
    test('Position der ersten Nutzung, normiert; unbenutzt = hinten', () {
      final w = reihenfolgeWerte([
        [3, 1, 2], // neueste Session
      ], [1, 2, 3, 4]);
      expect(w[3], 0);
      expect(w[1], closeTo(1 / 3, 1e-9));
      expect(w[2], closeTo(2 / 3, 1e-9));
      expect(w[4], 1);
    });

    test('Neuere Sessions zählen mehr (0,8 pro Session älter)', () {
      // neueste: 2 vor 1; ältere zweimal: 1 vor 2
      final w = reihenfolgeWerte([
        [2, 1],
        [1, 2],
        [1, 2],
      ], [1, 2]);
      // 1: (0,5·1 + 0·0,8 + 0·0,64) / 2,44 ≈ 0,205; 2: (0 + 0,5·0,8 + 0,5·0,64) / 2,44 ≈ 0,295
      expect(w[1]!, lessThan(w[2]!));
      final nurNeueste = reihenfolgeWerte([
        [2, 1],
        [1, 2],
      ], [1, 2], faktor: 0.1);
      expect(nurNeueste[2]!, lessThan(nurNeueste[1]!));
    });

    test('Ohne Sessions: alle gleich (bisherige Reihenfolge bleibt)', () {
      expect(reihenfolgeWerte([], [1, 2]), {1: 1.0, 2: 1.0});
    });
  });

  late Datenbank db;
  late int nord, sued, a2, b4, c1, d1, s1;

  setUpAll(() async {
    db = Datenbank(DatabaseConnection(NativeDatabase.memory(),
        closeStreamsSynchronously: true));
    nord = await db.legeStandortAn('Nordstadt');
    sued = await db.legeStandortAn('Südstadt');
    a2 = await db.legeGeraetAn(nord, const GeraetDaten(kuerzel: 'A2', funktion: 'Leg Press'));
    b4 = await db.legeGeraetAn(nord, const GeraetDaten(kuerzel: 'B4', funktion: 'Row'));
    c1 = await db.legeGeraetAn(nord, const GeraetDaten(kuerzel: 'C1', funktion: 'Abdominal'));
    d1 = await db.legeGeraetAn(nord, const GeraetDaten(kuerzel: 'D1', funktion: 'Chest'));
    s1 = await db.legeGeraetAn(sued, const GeraetDaten(kuerzel: 'S1'));
    Future<void> session(int ort, String datum, List<int> folge) async {
      final id = await db.starteSession(standortId: ort, heute: datum);
      for (final g in folge) {
        await db.speichereSatz(
            sessionId: id, geraetId: g, wiederholungen: 10, eingabewert: 20, einheit: Einheit.kg);
      }
      await db.beendeSession(id);
    }

    // Gewohnheit in Nordstadt: C1, B4, D1, A2 (A2 nur einmal ganz am Schluss)
    await session(nord, '2026-11-01', [c1, b4, c1, d1]);
    await session(nord, '2026-11-08', [c1, b4, d1, a2]);
    await session(sued, '2026-11-10', [s1]);
  });
  tearDownAll(() => db.close());

  test('Aus der Datenbank: nur dieser Standort, ohne die laufende Session', () async {
    final w = await db.gewohnteReihenfolge(nord);
    final sortiert = [a2, b4, c1, d1]..sort((x, y) => w[x]!.compareTo(w[y]!));
    expect(sortiert, [c1, b4, d1, a2]);
    expect(w.containsKey(s1), isFalse);
  });

  testWidgets('Kacheln in gewohnter Reihenfolge, während der Session fest',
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

    List<String> reihenfolge() {
      final k = ['A2', 'B4', 'C1', 'D1']
          .map((t) => (t, tester.getTopLeft(find.text(t))))
          .toList()
        ..sort((a, b) {
          final y = a.$2.dy.compareTo(b.$2.dy);
          return y != 0 ? y : a.$2.dx.compareTo(b.$2.dx);
        });
      return k.map((e) => e.$1).toList();
    }

    await tester.runAsync(() => db.starteSession(standortId: nord, heute: '2026-11-15'));
    await tester.pumpWidget(TrainingsApp(db: db, jetzt: () => DateTime(2026, 11, 15, 18)));
    await warte();
    expect(reihenfolge(), ['C1', 'B4', 'D1', 'A2']);

    // Satz an A2 (sonst hinten): Kachel wird farbig, bleibt aber an ihrem Platz
    await tester.tap(find.text('A2'));
    await warte();
    await tester.tap(find.text('Satz speichern'));
    await warte();
    expect(find.text('✓ Satz 1 gespeichert'), findsOneWidget);
    await tester.tap(find.byTooltip('Schliessen'));
    await warte();
    expect(reihenfolge(), ['C1', 'B4', 'D1', 'A2']);
  }, timeout: const Timeout(Duration(seconds: 60)));
}
