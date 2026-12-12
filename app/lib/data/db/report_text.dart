// [Änderung M3] WP3.4 Session-Report als Text (Fragenrunde 1, Punkt 2).
// Wird von der PC-Probe (tool/report_probe) und von der App benutzt.
// Reine Dart-Datei (kein Flutter).

import '../../ui/format.dart';
import 'datenbank.dart';
import 'report_logik.dart';

/// Ein Satz, wie er im Report steht: `15 × 100 kg`, `15 × 70 lbs (31,8 kg)`,
/// assistiert `10 × 30 kg ass. (eff. 52 kg)`.
String reportSatz(Satz s, Geraet g) {
  final eingabe = '${s.wiederholungen} × ${formatZahl(s.eingabewert, stellen: 1)} '
      '${s.eingabeeinheit.name}';
  if (g.assistiert) return '$eingabe ass. (eff. ${formatZahl(s.gewichtKg, stellen: 1)} kg)';
  if (s.eingabeeinheit == Einheit.lbs) return '$eingabe (${formatZahl(s.gewichtKg, stellen: 1)} kg)';
  return eingabe;
}

/// Gerät mit Kürzel, Funktion und ggf. Seite: `C3 Torso Rotation L`.
String reportGeraet(Geraet g, [Seite? seite]) {
  final f = g.funktion?.trim();
  return [g.kuerzel, if (f != null && f.isNotEmpty) f, if (seite != null) seite.name].join(' ');
}

/// `+6 %`, `−3 %`, `±0 %`
String formatProzent(double p) {
  final r = p.round();
  return r == 0 ? '±0 %' : '${r > 0 ? '+' : '−'}${r.abs()} %';
}

String _tage(int t) => t == 0 ? 'am selben Tag' : t == 1 ? '1 Tag' : '$t Tage';

/// Kopfzeilen: Tage seit der letzten Session (irgendwo und hier).
List<String> reportKopf(SessionReport r) {
  final zeilen = <String>[];
  final l = r.letzteSession;
  if (l == null) {
    zeilen.add('Erste Session.');
    return zeilen;
  }
  final ortL = r.letzteSessionStandort?.name ?? '';
  final t = r.tageSeitLetzterSession!;
  zeilen.add(t == 0
      ? 'Heute schon eine Session (${formatDatum(l.datum)}, $ortL)'
      : '${_tage(t)} seit der letzten Session (${formatDatum(l.datum)}, $ortL)');
  final h = r.letzteSessionHier;
  if (h == null) {
    zeilen.add('Erste Session in ${r.standort.name}.');
  } else if (h.id != l.id) {
    zeilen.add('${_tage(r.tageSeitLetzterSessionHier!)} seit der letzten Session hier '
        '(${formatDatum(h.datum)})');
  }
  return zeilen;
}

/// `2:15 min` (Minuten:Sekunden), ab einer Stunde `1:02:05 h`.
String formatMinSek(Duration d) {
  final s = d.inSeconds;
  String zwei(int n) => n.toString().padLeft(2, '0');
  return s >= 3600
      ? '${s ~/ 3600}:${zwei((s % 3600) ~/ 60)}:${zwei(s % 60)} h'
      : '${s ~/ 60}:${zwei(s % 60)} min';
}

String _zeitenText(SessionZeiten z) => [
      formatDauer(z.dauer),
      if (z.abschnitte > 1) '${z.abschnitte} Abschnitte',
      if (z.schnittPause != null) 'Ø Pause ${formatMinSek(z.schnittPause!)}',
    ].join(' · ');

/// [Änderung M3] WP3.7 Zeilen zu Dauer und Pausen (leer ohne Zeitangaben).
List<String> reportZeiten(SessionReport r) {
  final z = r.zeiten;
  if (z == null) return const [];
  return [
    'Dauer ${_zeitenText(z)}',
    if (r.zeitenVorher != null)
      'Letztes Mal (${formatDatum(r.zeitenVorherSession!.datum)}): ${_zeitenText(r.zeitenVorher!)}',
  ];
}

/// Eine Zeile pro Gerät (und Seite) für die Gruppen Fortschritt/stabil/Rückgang/neu.
String reportZeile(GeraetVergleich v) {
  final teile = <String>['${reportGeraet(v.geraet, v.seite)}: ${reportSatz(v.topHeute, v.geraet)}'];
  if (v.topLetztes != null) {
    teile[0] += ' – letztes Mal ${reportSatz(v.topLetztes!, v.geraet)}';
    final p = v.volumenProzent;
    if (p != null) teile.add('Volumen ${formatProzent(p)}');
    if (v.heute.length != v.letztes.length) {
      teile.add('${v.heute.length} statt ${v.letztes.length} Sätze');
    }
    if (v.tageSeitLetztemMal! > pauseHinweisTage) {
      teile.add('letztes Mal vor ${v.tageSeitLetztemMal} Tagen');
    }
  } else {
    teile.add(v.heute.length == 1 ? '1 Satz' : '${v.heute.length} Sätze');
  }
  if (v.neuerHoechstwert) teile.add('neuer Höchstwert');
  return teile.join(' · ');
}

const einstufungTitel = {
  Einstufung.fortschritt: 'Fortschritt',
  Einstufung.stabil: 'Stabil',
  Einstufung.rueckgang: 'Rückgang',
  Einstufung.neu: 'Neu (erstes Mal an diesem Gerät)',
};

/// Ganzer Report als Text (z. B. für die PC-Probe).
String reportAlsText(SessionReport r) {
  final b = StringBuffer()
    ..writeln('Report ${formatDatum(r.session.datum)} · ${r.standort.name}')
    ..writeAll(reportKopf(r).map((z) => '$z\n'))
    ..writeAll(reportZeiten(r).map((z) => '$z\n'));
  for (final e in Einstufung.values) {
    final liste = r.mit(e);
    if (liste.isEmpty) continue;
    b
      ..writeln()
      ..writeln('${einstufungTitel[e]} (${liste.length})');
    for (final v in liste) {
      b.writeln('• ${reportZeile(v)}');
    }
  }
  if (r.auffaellig.isNotEmpty) {
    b
      ..writeln()
      ..writeln('Auffällig');
    for (final v in r.auffaellig) {
      for (final h in v.auffaelligkeiten) {
        b.writeln('• ${reportGeraet(v.geraet, v.seite)}: $h');
      }
    }
  }
  if (r.nichtGemacht.isNotEmpty) {
    b
      ..writeln()
      ..writeln('Nicht gemacht (waren in der letzten Session hier): '
          '${r.nichtGemacht.map((n) => reportGeraet(n.geraet)).join(', ')}');
  }
  if (r.laengerNichtGemacht.isNotEmpty) {
    b
      ..writeln()
      ..writeln('Seit mehr als 4 Wochen nicht gemacht: '
          '${r.laengerNichtGemacht.map((n) => '${reportGeraet(n.geraet)} (${n.tage} Tage)').join(', ')}');
  }
  return b.toString();
}
