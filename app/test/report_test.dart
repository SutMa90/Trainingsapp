// [Änderung M3] WP3.4 Session-Report: Regeln und Text (synthetische Daten).

import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trainingsapp/data/db/datenbank.dart';
import 'package:trainingsapp/data/db/report_logik.dart';
import 'package:trainingsapp/data/db/report_text.dart';
import 'package:trainingsapp/data/db/session_logik.dart';

/// Satz für die Testdaten: Gerät, Seite, Wdh, Eingabe, Einheit.
typedef T = (Geraet, Seite?, int, double, Einheit);

void main() {
  late Datenbank db;
  late int nord, sued;
  late Map<String, Geraet> g;
  late int s1, s2, s3, s4;

  setUpAll(() async {
    db = Datenbank(DatabaseConnection(NativeDatabase.memory(),
        closeStreamsSynchronously: true));
    nord = await db.legeStandortAn('Nordstadt');
    sued = await db.legeStandortAn('Südstadt');
    Future<Geraet> geraet(int ort, String k, String f,
        {Einheit e = Einheit.kg, bool ass = false, bool lr = false}) async {
      final id = await db.into(db.geraete).insert(GeraeteCompanion.insert(
          standortId: ort,
          kuerzel: k,
          funktion: Value(f),
          einheit: e,
          assistiert: Value(ass),
          linksRechtsGetrennt: Value(lr)));
      return (db.select(db.geraete)..where((x) => x.id.equals(id))).getSingle();
    }

    g = {
      'A1': await geraet(nord, 'A1', 'Leg Press'),
      'A2': await geraet(nord, 'A2', 'Leg Curl'),
      'A3': await geraet(nord, 'A3', 'Leg Extension'),
      'A4': await geraet(nord, 'A4', 'Abduktor'),
      'A5': await geraet(nord, 'A5', 'Adduktor'),
      'B1': await geraet(nord, 'B1', 'Chest Press', e: Einheit.lbs),
      'T1': await geraet(nord, 'T1', 'Klimmzug', ass: true),
      'C3': await geraet(nord, 'C3', 'Torso Rotation', lr: true),
      'N1': await geraet(nord, 'N1', 'Neues Gerät'),
      'W1': await geraet(nord, 'W1', 'Calf Press'),
      'X1': await geraet(nord, 'X1', 'Rudern'),
      'S1': await geraet(sued, 'S1', 'Leg Press'),
    };

    Future<int> session(int ort, String datum, List<T> saetze, {double kg = 80}) async {
      final id = await db.into(db.sessions).insert(SessionsCompanion.insert(
          datum: datum, standortId: ort, koerpergewichtKg: Value(kg)));
      final nr = <String, int>{};
      for (final (ger, seite, wdh, wert, einheit) in saetze) {
        final k = '${ger.id}/$seite';
        nr[k] = (nr[k] ?? 0) + 1;
        await db.into(db.saetze).insert(SaetzeCompanion.insert(
            sessionId: id,
            geraetId: ger.id,
            satzNr: nr[k]!,
            seite: Value(seite),
            wiederholungen: wdh,
            eingabewert: wert,
            eingabeeinheit: einheit,
            gewichtKg: gewichtKgFuerSatz(
                eingabewert: wert,
                eingabeeinheit: einheit,
                assistiert: ger.assistiert,
                koerpergewichtKg: kg)));
      }
      return id;
    }

    const kg = Einheit.kg, lbs = Einheit.lbs, l = Seite.L, r = Seite.R;
    s1 = await session(nord, '2026-10-01', [(g['W1']!, null, 10, 50, kg)]);
    s2 = await session(nord, '2026-11-01', [
      (g['A1']!, null, 10, 50, kg),
      (g['A2']!, null, 12, 60, kg),
      (g['A3']!, null, 10, 40, kg),
      (g['A3']!, null, 10, 40, kg),
      (g['A4']!, null, 10, 30, kg),
      (g['A4']!, null, 10, 30, kg),
      (g['A5']!, null, 10, 30, kg),
      (g['A5']!, null, 8, 30, kg),
      (g['B1']!, null, 15, 70, lbs),
      (g['T1']!, null, 10, 30, kg),
      (g['C3']!, l, 12, 20, kg),
      (g['C3']!, r, 12, 20, kg),
      (g['X1']!, null, 10, 10, kg),
    ]);
    s3 = await session(sued, '2026-11-20', [(g['S1']!, null, 10, 90, kg)]);
    s4 = await session(nord, '2026-11-22', [
      (g['A1']!, null, 10, 55, kg), // mehr kg
      (g['A2']!, null, 14, 60, kg), // gleiche kg, mehr Wdh
      (g['A3']!, null, 10, 40, kg), // gleicher Top-Satz, Volumen −50 %
      (g['A4']!, null, 10, 30, kg), // gleich
      (g['A4']!, null, 10, 30, kg),
      (g['A5']!, null, 10, 30, kg), // Volumen +5,6 %
      (g['A5']!, null, 9, 30, kg),
      (g['B1']!, null, 15, 32, kg), // Einheit gewechselt
      (g['T1']!, null, 10, 20, kg), // assistiert: eff. 60 statt 50 kg
      (g['C3']!, l, 12, 22, kg),
      (g['C3']!, r, 10, 20, kg),
      (g['N1']!, null, 12, 40, kg), // neu
    ]);
  });
  tearDownAll(() => db.close());

  Future<GeraetVergleich> vergleich(SessionReport r, String k, [Seite? seite]) async =>
      r.vergleiche.singleWhere((v) => v.geraet.kuerzel == k && v.seite == seite);

  group('Einstufung', () {
    test('Unterschied unter 2 % gilt als gleiches Gewicht', () {
      expect(vergleicheGewicht(51, 50), 1);
      expect(vergleicheGewicht(50.9, 50), 0);
      expect(vergleicheGewicht(49.1, 50), 0);
      expect(vergleicheGewicht(49, 50), -1);
      expect(vergleicheGewicht(36, 80 * kgProLbs), 0, reason: '36 kg gegenüber 80 lbs');
    });

    test('mehr kg, gleiche kg mit mehr Wdh → Fortschritt; neuer Höchstwert', () async {
      final r = await db.sessionReport(s4);
      final a1 = await vergleich(r, 'A1');
      expect(a1.einstufung, Einstufung.fortschritt);
      expect(a1.neuerHoechstwert, isTrue);
      expect(a1.auffaelligkeiten, isEmpty, reason: '+10 % ist nicht auffällig');
      final a2 = await vergleich(r, 'A2');
      expect(a2.einstufung, Einstufung.fortschritt);
      expect(a2.neuerHoechstwert, isFalse, reason: 'gleiches Gewicht');
    });

    test('gleicher Top-Satz: Volumen entscheidet mit ±5 %', () async {
      final r = await db.sessionReport(s4);
      final a3 = await vergleich(r, 'A3');
      expect(a3.einstufung, Einstufung.rueckgang);
      expect(a3.volumenProzent, closeTo(-50, 0.01));
      expect((await vergleich(r, 'A4')).einstufung, Einstufung.stabil);
      final a5 = await vergleich(r, 'A5');
      expect(a5.einstufung, Einstufung.fortschritt);
      expect(a5.volumenProzent, closeTo(5.56, 0.01));
    });

    test('links/rechts pro Seite', () async {
      final r = await db.sessionReport(s4);
      expect((await vergleich(r, 'C3', Seite.L)).einstufung, Einstufung.fortschritt);
      expect((await vergleich(r, 'C3', Seite.R)).einstufung, Einstufung.rueckgang);
    });

    test('assistiert: effektives Gewicht zählt; ±15 % ist auffällig', () async {
      final t1 = await vergleich(await db.sessionReport(s4), 'T1');
      expect(t1.topHeute.gewichtKg, 60);
      expect(t1.topLetztes!.gewichtKg, 50);
      expect(t1.einstufung, Einstufung.fortschritt);
      expect(t1.auffaelligkeiten, ['Top-Gewicht +20 % gegenüber dem letzten Mal']);
    });

    test('kg statt lbs wie letztes Mal → Hinweis Verwechslung', () async {
      final b1 = await vergleich(await db.sessionReport(s4), 'B1');
      expect(b1.einstufung, Einstufung.stabil, reason: '32 kg gegenüber 31,75 kg: unter 2 %');
      expect(b1.auffaelligkeiten, ['Einheit heute kg, letztes Mal lbs – Verwechslung?']);
    });

    test('neues Gerät', () async {
      final n1 = await vergleich(await db.sessionReport(s4), 'N1');
      expect(n1.einstufung, Einstufung.neu);
      expect(n1.letzteSession, isNull);
      expect(n1.tageSeitLetztemMal, isNull);
      expect(n1.neuerHoechstwert, isFalse);
    });

    test('Reihenfolge = erste Nutzung heute', () async {
      final r = await db.sessionReport(s4);
      expect(r.vergleiche.map((v) => '${v.geraet.kuerzel}${v.seite?.name ?? ''}'),
          ['A1', 'A2', 'A3', 'A4', 'A5', 'B1', 'T1', 'C3L', 'C3R', 'N1']);
    });
  });

  group('Tage und nicht gemachte Geräte', () {
    test('Tage seit der letzten Session (irgendwo und hier)', () async {
      final r = await db.sessionReport(s4);
      expect(r.letzteSession!.id, s3);
      expect(r.letzteSessionStandort!.name, 'Südstadt');
      expect(r.tageSeitLetzterSession, 2);
      expect(r.letzteSessionHier!.id, s2);
      expect(r.tageSeitLetzterSessionHier, 21);
      expect((await vergleich(r, 'A1')).tageSeitLetztemMal, 21);
    });

    test('nicht gemacht = letzte Session hier; länger = über 4 Wochen', () async {
      final r = await db.sessionReport(s4);
      expect(r.nichtGemacht.map((n) => n.geraet.kuerzel), ['X1']);
      expect(r.laengerNichtGemacht.map((n) => '${n.geraet.kuerzel} ${n.tage}'), ['W1 52']);
    });

    test('erste Session überhaupt und erste am Standort', () async {
      final r1 = await db.sessionReport(s1);
      expect(r1.letzteSession, isNull);
      expect(r1.vergleiche.single.einstufung, Einstufung.neu);
      expect(r1.nichtGemacht, isEmpty);
      final r3 = await db.sessionReport(s3);
      expect(r3.letzteSession!.id, s2);
      expect(r3.letzteSessionHier, isNull);
      expect(reportKopf(r3), [
        '19 Tage seit der letzten Session (01.11.2026, Nordstadt)',
        'Erste Session in Südstadt.',
      ]);
    });

    test('späterer Report ändert frühere Reports nicht', () async {
      final r2 = await db.sessionReport(s2);
      expect(r2.letzteSession!.id, s1);
      expect(r2.vergleiche.where((v) => v.einstufung == Einstufung.neu).length, 10,
          reason: 'am 01.11. war nur W1 schon bekannt, W1 aber nicht dabei');
      expect(r2.nichtGemacht.map((n) => n.geraet.kuerzel), ['W1']);
    });
  });

  test('Text des Reports', () async {
    final text = reportAlsText(await db.sessionReport(s4));
    expect(text, startsWith('Report 22.11.2026 · Nordstadt\n'
        '2 Tage seit der letzten Session (20.11.2026, Südstadt)\n'
        '21 Tage seit der letzten Session hier (01.11.2026)\n'));
    expect(text, contains('Fortschritt (5)\n'
        '• A1 Leg Press: 10 × 55 kg – letztes Mal 10 × 50 kg · Volumen +10 % · '
        'letztes Mal vor 21 Tagen · neuer Höchstwert\n'));
    expect(text, contains('• B1 Chest Press: 15 × 32 kg – letztes Mal 15 × 70 lbs (31,8 kg)'));
    expect(text, contains('• T1 Klimmzug: 10 × 20 kg ass. (eff. 60 kg) – letztes Mal '
        '10 × 30 kg ass. (eff. 50 kg)'));
    expect(text, contains('Stabil (2)\n• A4 Abduktor: 10 × 30 kg – letztes Mal 10 × 30 kg · Volumen ±0 %'));
    expect(text, contains('Rückgang (2)\n• A3 Leg Extension: 10 × 40 kg – letztes Mal 10 × 40 kg · '
        'Volumen −50 % · 1 statt 2 Sätze'));
    expect(text, contains('Neu (erstes Mal an diesem Gerät) (1)\n• N1 Neues Gerät: 12 × 40 kg · 1 Satz'));
    expect(text, contains('Auffällig\n• B1 Chest Press: Einheit heute kg, letztes Mal lbs – Verwechslung?\n'
        '• T1 Klimmzug: Top-Gewicht +20 % gegenüber dem letzten Mal\n'));
    expect(text, contains('Nicht gemacht (waren in der letzten Session hier): X1 Rudern'));
    expect(text, contains('Seit mehr als 4 Wochen nicht gemacht: W1 Calf Press (52 Tage)'));
  });
}
