// [Änderung M3] WP3.4 Session-Report (F9): Regeln, ohne Oberfläche.
//
// Entscheide Fragenrunde 1 (05.12.2026, docs/M3.md):
// - Vergleich pro Gerät (bei links/rechts pro Seite) mit der letzten früheren
//   Session, in der das Gerät benutzt wurde (wie „Letztes Mal hier“).
// - Vergleichsgrösse ist der Top-Satz: höchstes effektives kg (assistiert =
//   Körpergewicht − Eingabe), bei Gleichstand mehr Wdh.
//   Fortschritt = mehr kg, oder gleiche kg mit mehr Wdh; Rückgang umgekehrt.
//   [Änderung M3] Unterschiede unter 2 % gelten als gleiches Gewicht.
//   Gleicher Top-Satz → Volumen (Σ kg × Wdh) mit ±5 % Spielraum.
// - Auffällig: andere Einheit als letztes Mal (kg/lbs-Verwechslung?) oder
//   Top-Gewicht ±15 % oder mehr.
// - Nicht gemacht: Geräte der letzten Session hier, die heute fehlen;
//   dazu Geräte, die am Standort seit mehr als 4 Wochen nicht gemacht wurden.
// Der Report wird jedes Mal aus den gespeicherten Sätzen berechnet – kein
// neues Feld, keine Datenbank-Umstellung. Reine Dart-Datei (kein Flutter).

import 'package:drift/drift.dart';

import 'datenbank.dart';
import 'satz_logik.dart' show vergleicheKuerzel;
import 'session_logik.dart' show ausZeitText, dauerDerAbschnitte;

/// Spielraum für „stabil“ beim Volumen (in Prozent).
const stabilVolumenProzent = 5.0;

/// Ab dieser Änderung des Top-Gewichts (in Prozent) gilt ein Gerät als auffällig.
const auffaelligTopKgProzent = 15.0;

/// Ab so vielen Tagen seit dem letzten Mal nennt der Report die Pause.
const pauseHinweisTage = 14;

/// Ab so vielen Tagen gilt ein Gerät als „länger nicht gemacht“.
const laengerNichtGemachtTage = 28;

/// Kleinere Unterschiede gelten innerhalb einer Session als gleiches Gewicht.
const _kgToleranz = 0.05;

/// [Änderung M3] 05.12.2026 (Nutzerentscheid nach der PC-Probe): Ein
/// Unterschied von weniger als 2 % zum letzten Mal gilt nicht als Unterschied
/// (z. B. 80 lbs = 36,3 kg gegenüber 36 kg).
const gleichesGewichtProzent = 2.0;

/// 1 = [neu] mindestens 2 % schwerer als [alt], −1 = mindestens 2 % leichter,
/// 0 = gleich.
int vergleicheGewicht(double neu, double alt) {
  final basis = alt.abs() < _kgToleranz ? _kgToleranz : alt.abs();
  final p = (neu - alt) / basis * 100;
  if (p >= gleichesGewichtProzent) return 1;
  if (p <= -gleichesGewichtProzent) return -1;
  return 0;
}

enum Einstufung { fortschritt, stabil, rueckgang, neu }

/// Tage zwischen zwei Kalenderdaten `JJJJ-MM-TT`.
int tageZwischen(String von, String bis) =>
    DateTime.parse(bis).difference(DateTime.parse(von)).inDays;

/// Top-Satz: höchstes effektives kg, bei Gleichstand mehr Wdh; bei völligem
/// Gleichstand der erste.
Satz topSatz(List<Satz> saetze) {
  var top = saetze.first;
  for (final s in saetze.skip(1)) {
    final d = s.gewichtKg - top.gewichtKg;
    if (d > _kgToleranz || (d.abs() <= _kgToleranz && s.wiederholungen > top.wiederholungen)) {
      top = s;
    }
  }
  return top;
}

/// Volumen = Σ effektives kg × Wdh.
double volumen(List<Satz> saetze) =>
    saetze.fold(0.0, (v, s) => v + s.gewichtKg * s.wiederholungen);

/// Veränderung in Prozent; null, wenn der alte Wert 0 ist.
double? prozent(double alt, double neu) => alt == 0 ? null : (neu - alt) / alt * 100;

/// Einstufung gemäss den Regeln oben; [letztes] leer = neu.
Einstufung stufeEin(List<Satz> heute, List<Satz> letztes) {
  if (letztes.isEmpty) return Einstufung.neu;
  final h = topSatz(heute), l = topSatz(letztes);
  final d = vergleicheGewicht(h.gewichtKg, l.gewichtKg);
  if (d > 0) return Einstufung.fortschritt;
  if (d < 0) return Einstufung.rueckgang;
  if (h.wiederholungen > l.wiederholungen) return Einstufung.fortschritt;
  if (h.wiederholungen < l.wiederholungen) return Einstufung.rueckgang;
  final p = prozent(volumen(letztes), volumen(heute)) ?? 0;
  if (p >= stabilVolumenProzent) return Einstufung.fortschritt;
  if (p <= -stabilVolumenProzent) return Einstufung.rueckgang;
  return Einstufung.stabil;
}

/// Vergleich eines Geräts (bei links/rechts: einer Seite) mit dem letzten Mal.
class GeraetVergleich {
  final Geraet geraet;
  final Seite? seite;
  final List<Satz> heute;

  /// Sätze vom letzten Mal (gleiche Seite); leer = heute zum ersten Mal.
  final List<Satz> letztes;
  final TrainingsSession? letzteSession;

  /// Tage seit dem letzten Mal an diesem Gerät (null = neu).
  final int? tageSeitLetztemMal;
  final Einstufung einstufung;

  /// Höchstes Top-Gewicht aller bisherigen Sessions an diesem Gerät übertroffen.
  final bool neuerHoechstwert;

  /// Hinweise, z. B. mögliche kg/lbs-Verwechslung.
  final List<String> auffaelligkeiten;

  const GeraetVergleich({
    required this.geraet,
    required this.seite,
    required this.heute,
    required this.letztes,
    required this.letzteSession,
    required this.tageSeitLetztemMal,
    required this.einstufung,
    required this.neuerHoechstwert,
    required this.auffaelligkeiten,
  });

  Satz get topHeute => topSatz(heute);
  Satz? get topLetztes => letztes.isEmpty ? null : topSatz(letztes);
  double get volumenHeute => volumen(heute);
  double? get volumenLetztes => letztes.isEmpty ? null : volumen(letztes);
  double? get volumenProzent =>
      letztes.isEmpty ? null : prozent(volumen(letztes), volumen(heute));
  double? get topKgProzent =>
      letztes.isEmpty ? null : prozent(topLetztes!.gewichtKg, topHeute.gewichtKg);
}

/// Gerät, das heute nicht gemacht wurde, mit dem letzten Mal.
class NichtGemacht {
  final Geraet geraet;
  final String letztesDatum;
  final int tage;
  const NichtGemacht({required this.geraet, required this.letztesDatum, required this.tage});
}

class SessionReport {
  final TrainingsSession session;
  final Standort standort;

  /// Letzte frühere Session mit Sätzen (irgendwo) und ihr Standort.
  final TrainingsSession? letzteSession;
  final Standort? letzteSessionStandort;

  /// Letzte frühere Session mit Sätzen an diesem Standort.
  final TrainingsSession? letzteSessionHier;

  /// Pro Gerät und Seite, in der Reihenfolge der ersten Nutzung heute.
  final List<GeraetVergleich> vergleiche;

  /// Geräte der letzten Session hier, die heute fehlen.
  final List<NichtGemacht> nichtGemacht;

  /// Weitere Geräte am Standort, seit mehr als 4 Wochen nicht gemacht.
  final List<NichtGemacht> laengerNichtGemacht;

  /// [Änderung M3] WP3.7 Zeiten dieser Session (null = ohne Zeitangaben,
  /// z. B. importiert) und der letzten früheren Session mit Zeiten.
  final SessionZeiten? zeiten;
  final SessionZeiten? zeitenVorher;
  final TrainingsSession? zeitenVorherSession;

  const SessionReport({
    required this.session,
    required this.standort,
    required this.letzteSession,
    required this.letzteSessionStandort,
    required this.letzteSessionHier,
    required this.vergleiche,
    required this.nichtGemacht,
    required this.laengerNichtGemacht,
    this.zeiten,
    this.zeitenVorher,
    this.zeitenVorherSession,
  });

  int? get tageSeitLetzterSession =>
      letzteSession == null ? null : tageZwischen(letzteSession!.datum, session.datum);
  int? get tageSeitLetzterSessionHier =>
      letzteSessionHier == null ? null : tageZwischen(letzteSessionHier!.datum, session.datum);

  List<GeraetVergleich> mit(Einstufung e) =>
      vergleiche.where((v) => v.einstufung == e).toList();
  List<GeraetVergleich> get auffaellig =>
      vergleiche.where((v) => v.auffaelligkeiten.isNotEmpty).toList();
}

/// true, wenn [a] vor [b] liegt (Datum, bei gleichem Datum die id).
bool _frueher(TrainingsSession a, TrainingsSession b) {
  final c = a.datum.compareTo(b.datum);
  return c < 0 || (c == 0 && a.id < b.id);
}

String _schluessel(int geraetId, Seite? seite) => '$geraetId/${seite?.name ?? ''}';

extension ReportLogik on Datenbank {
  /// Report der Session [sessionId] (auch für alte und laufende Sessions).
  Future<SessionReport> sessionReport(int sessionId) async {
    final session =
        await (select(sessions)..where((s) => s.id.equals(sessionId))).getSingle();
    final standorteNachId = {for (final s in await select(standorte).get()) s.id: s};
    final standort = standorteNachId[session.standortId]!;

    // Frühere Sessions mit Sätzen, neueste zuerst.
    final mitSaetzen = (await (selectOnly(saetze, distinct: true)
              ..addColumns([saetze.sessionId]))
            .map((r) => r.read(saetze.sessionId)!)
            .get())
        .toSet();
    final frueher = (await select(sessions).get())
        .where((s) => mitSaetzen.contains(s.id) && _frueher(s, session))
        .toList()
      ..sort((a, b) => _frueher(a, b) ? 1 : -1);
    final letzteSession = frueher.firstOrNull;
    final letzteSessionHier =
        frueher.where((s) => s.standortId == session.standortId).firstOrNull;
    final sessionNachId = {for (final s in frueher) s.id: s, session.id: session};

    // Alle Sätze an den Geräten dieses Standorts (heute und früher).
    final geraeteHier = await (select(geraete)
          ..where((g) => g.standortId.equals(session.standortId)))
        .get();
    final geraetNachId = {for (final g in geraeteHier) g.id: g};
    final alleSaetze = await (select(saetze)
          ..where((x) => x.geraetId.isIn(geraetNachId.keys))
          ..orderBy([(x) => OrderingTerm.asc(x.id)]))
        .get();

    // Heute: in der Reihenfolge der ersten Nutzung, pro Gerät und Seite.
    final heute = <String, List<Satz>>{};
    // Früher: Schlüssel → Session-id → Sätze.
    final vorher = <String, Map<int, List<Satz>>>{};
    for (final x in alleSaetze) {
      final k = _schluessel(x.geraetId, x.seite);
      if (x.sessionId == session.id) {
        (heute[k] ??= []).add(x);
      } else if (sessionNachId.containsKey(x.sessionId)) {
        ((vorher[k] ??= {})[x.sessionId] ??= []).add(x);
      }
    }

    final vergleiche = <GeraetVergleich>[];
    for (final MapEntry(key: k, value: saetzeHeute) in heute.entries) {
      final erster = saetzeHeute.first;
      final geraet = geraetNachId[erster.geraetId]!;
      final frueherHier = (vorher[k] ?? {}).entries.toList()
        ..sort((a, b) => _frueher(sessionNachId[a.key]!, sessionNachId[b.key]!) ? 1 : -1);
      final letzteS = frueherHier.isEmpty ? null : sessionNachId[frueherHier.first.key];
      final letztes = frueherHier.isEmpty ? <Satz>[] : frueherHier.first.value;
      final einstufung = stufeEin(saetzeHeute, letztes);
      final topH = topSatz(saetzeHeute);

      final bisherMax = frueherHier
          .expand((e) => e.value)
          .fold<double?>(null, (m, s) => m == null || s.gewichtKg > m ? s.gewichtKg : m);
      final neuerHoechstwert =
          bisherMax != null && vergleicheGewicht(topH.gewichtKg, bisherMax) > 0;

      final hinweise = <String>[];
      if (letztes.isNotEmpty) {
        final eHeute = saetzeHeute.map((s) => s.eingabeeinheit).toSet();
        final eLetztes = letztes.map((s) => s.eingabeeinheit).toSet();
        if (!_gleicheMenge(eHeute, eLetztes)) {
          hinweise.add('Einheit heute ${_einheiten(eHeute)}, letztes Mal '
              '${_einheiten(eLetztes)} – Verwechslung?');
        }
        final p = prozent(topSatz(letztes).gewichtKg, topH.gewichtKg);
        if (p != null && p.abs() >= auffaelligTopKgProzent) {
          hinweise.add('Top-Gewicht ${p > 0 ? '+' : '−'}${p.abs().round()} % '
              'gegenüber dem letzten Mal');
        }
      }

      vergleiche.add(GeraetVergleich(
        geraet: geraet,
        seite: erster.seite,
        heute: saetzeHeute,
        letztes: letztes,
        letzteSession: letzteS,
        tageSeitLetztemMal: letzteS == null ? null : tageZwischen(letzteS.datum, session.datum),
        einstufung: einstufung,
        neuerHoechstwert: neuerHoechstwert,
        auffaelligkeiten: hinweise,
      ));
    }

    // Nicht gemacht: Geräte der letzten Session hier, die heute fehlen.
    final heuteGeraete = heute.values.map((l) => l.first.geraetId).toSet();
    final nichtGemacht = <NichtGemacht>[];
    final schonGenannt = <int>{...heuteGeraete};
    if (letzteSessionHier != null) {
      for (final x in alleSaetze.where((x) => x.sessionId == letzteSessionHier.id)) {
        if (schonGenannt.add(x.geraetId)) {
          nichtGemacht.add(NichtGemacht(
            geraet: geraetNachId[x.geraetId]!,
            letztesDatum: letzteSessionHier.datum,
            tage: tageZwischen(letzteSessionHier.datum, session.datum),
          ));
        }
      }
    }

    // Länger nicht gemacht: übrige Geräte mit einem letzten Mal vor > 4 Wochen.
    final letztesDatum = <int, String>{};
    for (final x in alleSaetze) {
      final s = sessionNachId[x.sessionId];
      if (s == null || s.id == session.id) continue;
      final d = letztesDatum[x.geraetId];
      if (d == null || s.datum.compareTo(d) > 0) letztesDatum[x.geraetId] = s.datum;
    }
    final laenger = <NichtGemacht>[
      for (final MapEntry(key: id, value: d) in letztesDatum.entries)
        if (!schonGenannt.contains(id) && tageZwischen(d, session.datum) > laengerNichtGemachtTage)
          NichtGemacht(geraet: geraetNachId[id]!, letztesDatum: d, tage: tageZwischen(d, session.datum)),
    ]..sort((a, b) => a.tage != b.tage
        ? a.tage.compareTo(b.tage)
        : vergleicheKuerzel(a.geraet.kuerzel, b.geraet.kuerzel));

    // [Änderung M3] WP3.7 Zeiten: diese Session und die letzte frühere
    // Session mit Zeitangaben (egal an welchem Standort).
    Future<SessionZeiten?> zeitenVon(int id) async => sessionZeiten(
          await (select(saetze)
                ..where((x) => x.sessionId.equals(id))
                ..orderBy([(x) => OrderingTerm.asc(x.id)]))
              .get(),
          await (select(sessionAbschnitte)
                ..where((a) => a.sessionId.equals(id))
                ..orderBy([(a) => OrderingTerm.asc(a.nr)]))
              .get(),
        );
    final zeiten = await zeitenVon(session.id);
    final mitZeiten = (await (selectOnly(sessionAbschnitte, distinct: true)
              ..addColumns([sessionAbschnitte.sessionId]))
            .map((r) => r.read(sessionAbschnitte.sessionId)!)
            .get())
        .toSet();
    final zeitenVorherSession = frueher.where((s) => mitZeiten.contains(s.id)).firstOrNull;
    final zeitenVorher =
        zeitenVorherSession == null ? null : await zeitenVon(zeitenVorherSession.id);

    return SessionReport(
      session: session,
      standort: standort,
      letzteSession: letzteSession,
      letzteSessionStandort:
          letzteSession == null ? null : standorteNachId[letzteSession.standortId],
      letzteSessionHier: letzteSessionHier,
      vergleiche: vergleiche,
      nichtGemacht: nichtGemacht,
      laengerNichtGemacht: laenger,
      zeiten: zeiten,
      zeitenVorher: zeitenVorher,
      zeitenVorherSession: zeitenVorherSession,
    );
  }
}

bool _gleicheMenge(Set<Einheit> a, Set<Einheit> b) => a.length == b.length && a.containsAll(b);

String _einheiten(Set<Einheit> e) =>
    (e.map((x) => x.name).toList()..sort()).join(' und ');

/// [Änderung M3] WP3.7 Zeiten einer Session aus I-31 (Zeitstempel).
class SessionZeiten {
  /// Summe der beendeten Abschnitte.
  final Duration dauer;
  final int abschnitte;

  /// Pausen zwischen zwei Sätzen im selben Abschnitt.
  final List<Duration> pausen;

  const SessionZeiten({required this.dauer, required this.abschnitte, required this.pausen});

  /// Durchschnittliche Pause; null ohne Pausen.
  Duration? get schnittPause => pausen.isEmpty
      ? null
      : Duration(seconds: (pausen.fold<int>(0, (s, p) => s + p.inSeconds) / pausen.length).round());
}

/// Zeiten aus Sätzen (in Erfassungsreihenfolge) und Abschnitten; null, wenn
/// die Session keine beendeten Abschnitte hat (alt/importiert).
/// Pause = Abstand zum vorherigen Satz im selben Abschnitt (wie die Anzeige
/// „18:42 · +2:15“). Vorschlag: Sätze mit derselben Sekunde (z. B. „wie
/// letztes Mal“) zählen nicht als Pause.
SessionZeiten? sessionZeiten(List<Satz> saetze, List<SessionAbschnitt> abschnitte) {
  final dauer = dauerDerAbschnitte(abschnitte);
  if (dauer == null) return null;
  final starts = abschnitte.map((a) => a.start).toList()..sort();
  final pausen = <Duration>[];
  String? vorher;
  for (final s in saetze) {
    final z = s.zeitpunkt;
    if (z == null) continue;
    final v = vorher;
    vorher = z;
    if (v == null) continue;
    if (starts.any((st) => st.compareTo(v) > 0 && st.compareTo(z) <= 0)) continue;
    final a = ausZeitText(v), b = ausZeitText(z);
    if (a == null || b == null || !b.isAfter(a)) continue;
    pausen.add(b.difference(a));
  }
  return SessionZeiten(dauer: dauer, abschnitte: abschnitte.length, pausen: pausen);
}
