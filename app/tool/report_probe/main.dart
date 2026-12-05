// [Änderung M3] WP3.4 PC-Probe des Session-Reports.
//
// Schreibt den Report-Text aller Sessions (oder ausgewählter Daten) einer
// App-Datenbank in eine Textdatei, damit der Nutzer ihn mit den früheren
// Chat-Auswertungen vergleichen kann. Liest nur eine Kopie der Datenbank;
// die Ausgabe enthält echte Trainingsdaten und landet darum in
// Sicherungen/Probe/ (nie im Repository).
//
// Aufruf im Ordner app/:
//   dart run tool/report_probe/main.dart [--db PFAD] [--datum 2026-11-08,2026-11-11]
// Ohne --db: neueste Sicherung `Sicherungen/App-Datenbank_*.sqlite`.

import 'dart:io';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:trainingsapp/data/db/datenbank.dart';
import 'package:trainingsapp/data/db/report_logik.dart';
import 'package:trainingsapp/data/db/report_text.dart';

Future<void> main(List<String> args) async {
  String? opt(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final sicherungen = Directory(p.normalize(p.join(Directory.current.path, '..', 'Sicherungen')));
  File quelle;
  if (opt('--db') != null) {
    quelle = File(opt('--db')!);
  } else {
    final kandidaten = sicherungen
        .listSync()
        .whereType<File>()
        .where((f) => p.basename(f.path).startsWith('App-Datenbank_') && f.path.endsWith('.sqlite'))
        .toList()
      ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    if (kandidaten.isEmpty) {
      stderr.writeln('Keine Sicherung App-Datenbank_*.sqlite in ${sicherungen.path}.');
      exit(1);
    }
    quelle = kandidaten.first;
  }
  if (!quelle.existsSync()) {
    stderr.writeln('Datenbank fehlt: ${quelle.path}');
    exit(1);
  }

  // Nur mit einer Kopie arbeiten (drift stellt ältere Versionen beim Öffnen um).
  final arbeit = Directory.systemTemp.createTempSync('gymi_report');
  final kopie = quelle.copySync(p.join(arbeit.path, 'trainingsapp.sqlite'));
  final db = Datenbank(NativeDatabase(kopie));
  try {
    final daten = opt('--datum')?.split(',').map((d) => d.trim()).toSet();
    final alle = await (db.select(db.sessions)
          ..orderBy([(s) => OrderingTerm.asc(s.datum), (s) => OrderingTerm.asc(s.id)]))
        .get();
    final aus = StringBuffer()
      ..writeln('Gymi – Probe Session-Report (WP3.4)')
      ..writeln('Datenbank: ${quelle.path}')
      ..writeln('Erstellt: ${DateTime.now().toString().substring(0, 16)}')
      ..writeln('=' * 60);
    var n = 0;
    for (final s in alle) {
      if (daten != null && !daten.contains(s.datum)) continue;
      aus
        ..writeln()
        ..write(reportAlsText(await db.sessionReport(s.id)))
        ..writeln('-' * 60);
      n++;
    }
    final probe = Directory(p.join(sicherungen.path, 'Probe'))..createSync(recursive: true);
    final heute = DateTime.now().toIso8601String().substring(0, 10);
    final ziel = File(p.join(probe.path, 'Report-Probe_$heute.txt'))..writeAsStringSync(aus.toString());
    stdout.writeln('$n Reports geschrieben: ${ziel.path}');
  } finally {
    await db.close();
    try {
      arbeit.deleteSync(recursive: true);
    } catch (_) {}
  }
}
