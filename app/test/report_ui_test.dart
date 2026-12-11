// [Änderung M3] WP3.5/3.6 Session-Report in der App (Text und Grafik): nach „Session beenden“ und
// aus der Session-Ansicht; Handy-Simulation, hell und dunkel.

import 'dart:math' as math;

import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainingsapp/data/db/datenbank.dart';
import 'package:trainingsapp/data/db/report_logik.dart';
import 'package:trainingsapp/data/db/session_logik.dart';
import 'package:trainingsapp/main.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:trainingsapp/ui/session_report.dart';

double kontrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  late Datenbank db;

  // Datenbank ausserhalb der simulierten Test-Zeit anlegen und befüllen:
  // alte Session 10.11., laufende Session 13.11. (heute).
  setUp(() async {
    db = Datenbank(DatabaseConnection(NativeDatabase.memory(),
        closeStreamsSynchronously: true));
    final nord = await db.legeStandortAn('Nordstadt');
    Future<int> geraet(String k, String f, Einheit e) => db.into(db.geraete).insert(
        GeraeteCompanion.insert(standortId: nord, kuerzel: k, funktion: Value(f), einheit: e));
    final a1 = await geraet('A1', 'Leg Press', Einheit.kg);
    final a3 = await geraet('A3', 'Leg Extension', Einheit.kg);
    final x1 = await geraet('X1', 'Rudern', Einheit.lbs);
    Future<void> satz(int s, int g, int nr, int wdh, double wert, Einheit e) =>
        db.into(db.saetze).insert(SaetzeCompanion.insert(
            sessionId: s,
            geraetId: g,
            satzNr: nr,
            wiederholungen: wdh,
            eingabewert: wert,
            eingabeeinheit: e,
            gewichtKg: inKg(wert, e)));
    final alt = await db.into(db.sessions).insert(
        SessionsCompanion.insert(datum: '2026-11-10', standortId: nord));
    await satz(alt, a1, 1, 10, 50, Einheit.kg);
    await satz(alt, a3, 1, 10, 40, Einheit.kg);
    await satz(alt, a3, 2, 10, 40, Einheit.kg);
    await satz(alt, x1, 1, 10, 70, Einheit.lbs);
    final heute = await db.starteSession(
        standortId: nord, heute: '2026-11-13', jetzt: DateTime(2026, 11, 13, 18));
    await satz(heute, a1, 1, 10, 55, Einheit.kg);
    await satz(heute, a3, 1, 10, 40, Einheit.kg);
  });
  tearDown(() => db.close());

  for (final helligkeit in Brightness.values) {
    final modus = helligkeit == Brightness.dark ? 'dunkel' : 'hell';
    testWidgets('Report nach „Session beenden“ und aus der Session-Ansicht ($modus)',
        (tester) async {
      // Handy wie beim Nutzer: 360 × 780, Android-Tasten unten, Schrift 130 %
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(bottom: 144);
      tester.view.viewPadding = const FakeViewPadding(bottom: 144);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      tester.platformDispatcher.platformBrightnessTestValue = helligkeit;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      Future<void> warte() async {
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      Future<void> tippe(Finder f) async {
        await tester.ensureVisible(f);
        await tester.tap(f);
        await warte();
      }

      void ueberAndroidTasten(String knopf) {
        final k = find
            .ancestor(of: find.text(knopf), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton))
            .first;
        expect(tester.getRect(k).bottom, lessThanOrEqualTo(780 - 48),
            reason: '„$knopf“ darf nicht unter den Android-Tasten liegen');
      }

      void farbeLesbar(String text) {
        final farbe = tester.widget<Text>(find.text(text)).style!.color!;
        final hintergrund = Theme.of(tester.element(find.text(text))).colorScheme.surface;
        expect(kontrast(farbe, hintergrund), greaterThanOrEqualTo(3),
            reason: '„$text“ im Modus $modus');
      }

      await tester.pumpWidget(TrainingsApp(db: db, jetzt: () => DateTime(2026, 11, 13, 19)));
      await warte();
      expect(find.text('Nordstadt · 13.11.2026'), findsOneWidget);

      // Beenden → Report
      await tippe(find.text('Session beenden'));
      expect(find.text('13.11.2026 · Nordstadt'), findsOneWidget);
      expect(find.text('3 Tage seit der letzten Session (10.11.2026, Nordstadt)'), findsOneWidget);

      // [Änderung M3] WP3.6 Grafik (oben): Balkenfarbe = Einstufung, Varianten A und B
      BarChartData grafik() => tester.widget<BarChart>(find.byType(BarChart)).data;
      final f = Theme.of(tester.element(find.byType(BarChart))).colorScheme;
      void farbenWieText() {
        expect(grafik().barGroups.length, 2, reason: 'A1 und A3; X1 fehlt heute');
        expect(grafik().barGroups[0].barRods.last.color, einstufungFarbe(Einstufung.fortschritt, f));
        expect(grafik().barGroups[1].barRods.last.color, einstufungFarbe(Einstufung.rueckgang, f));
      }

      // [Änderung 0.3.2] Beschriftung nicht überdeckt und nicht abgeschnitten
      // (Rückmeldung 11.12.: Achsenzahlen unten verdeckt, letzte Zahl rechts
      // abgeschnitten).
      void beschriftungFrei() {
        Rect rechteck(Finder f) => tester.getRect(f);
        Finder imDiagramm(Finder f) => find.descendant(of: find.byType(BarChart), matching: f);
        final geraetOben = rechteck(imDiagramm(find.text('A1'))).top;
        final texte = imDiagramm(find.byType(Text)).evaluate().toList();
        expect(texte.length, greaterThan(4));
        for (final e in texte) {
          final t = (e.widget as Text).data!;
          final r = tester.getRect(find.byWidget(e.widget));
          expect(r.left, greaterThanOrEqualTo(16 - 0.5), reason: '„$t“ links abgeschnitten');
          expect(r.right, lessThanOrEqualTo(360 - 16 + 0.5), reason: '„$t“ rechts abgeschnitten');
          if (t != 'A1' && t != 'A3') {
            expect(r.bottom, lessThanOrEqualTo(geraetOben), reason: 'Achsenzahl „$t“ von den Balken überdeckt');
          }
        }
      }

      beschriftungFrei();
      farbenWieText();
      expect(grafik().barGroups[0].barRods.map((s) => s.toY), [50, 55]);
      expect(grafik().barGroups[0].barRods.first.color, Colors.transparent, reason: 'letztes Mal = Umriss');
      await tippe(find.text('B'));
      farbenWieText();
      beschriftungFrei();
      expect(grafik().barGroups[0].barRods.single.toY, closeTo(10, 0.01), reason: '+10 %');
      expect(grafik().barGroups[1].barRods.single.toY, -1.5, reason: 'gleiches Gewicht, Rückgang');
      await tippe(find.text('A'));
      expect(grafik().barGroups[0].barRods.length, 2);

      // Text unter der Grafik (Liste wird nach unten gescrollt)
      Future<void> sichtbar(String t) async {
        await tester.scrollUntilVisible(find.text(t), 100, scrollable: find.byType(Scrollable).last);
        expect(find.text(t), findsOneWidget);
      }

      await sichtbar('Fortschritt (1)');
      farbeLesbar('Fortschritt (1)');
      await sichtbar('A1 Leg Press');
      await sichtbar('heute 10 × 55 kg');
      await sichtbar('letztes Mal 10 × 50 kg');
      await sichtbar('Höchstwert');
      await sichtbar('Rückgang (1)');
      farbeLesbar('Rückgang (1)');
      await sichtbar('Volumen −50 % · 1 statt 2 Sätze');
      await sichtbar('Nicht gemacht');
      await sichtbar('X1 Rudern');
      ueberAndroidTasten('Wieder aufnehmen');
      ueberAndroidTasten('Fertig');

      // Wieder aufnehmen → laufende Session; nochmals beenden → „Fertig“
      await tippe(find.text('Wieder aufnehmen'));
      expect(find.text('Nordstadt · 13.11.2026'), findsOneWidget);
      await tippe(find.text('Session beenden'));
      expect(find.text('13.11.2026 · Nordstadt'), findsOneWidget);
      await tippe(find.text('Fertig'));
      expect(find.text('Session starten'), findsOneWidget);

      // Aus der Session-Ansicht: Report ohne „Fertig“/„Wieder aufnehmen“
      await tippe(find.text('10.11.2026'));
      await tippe(find.byTooltip('Report'));
      expect(find.text('10.11.2026 · Nordstadt'), findsOneWidget);
      expect(find.text('Erste Session.'), findsOneWidget);
      expect(find.text('Neu (erstes Mal an diesem Gerät) (3)'), findsOneWidget);
      farbeLesbar('Neu (erstes Mal an diesem Gerät) (3)');
      expect(find.text('Fertig'), findsNothing);
      expect(find.text('Wieder aufnehmen'), findsNothing);
      await tippe(find.byType(BackButton));
      expect(find.text('10.11.2026 · Nordstadt'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await warte();
    }, timeout: const Timeout(Duration(seconds: 60)));
  }

  test('Einstufungsfarben: Kontrast ≥ 3 : 1 in hell und dunkel', () {
    for (final t in [ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true), gymiDunkel()]) {
      for (final e in Einstufung.values) {
        expect(kontrast(einstufungFarbe(e, t.colorScheme), t.colorScheme.surface),
            greaterThanOrEqualTo(3), reason: '$e ${t.brightness}');
      }
    }
  });
}
