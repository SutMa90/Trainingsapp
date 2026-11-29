// [Änderung M2] I-31: Uhrzeit und Pause pro Satz für die Anzeige
// („18:42 · +2:15“). Pause = Abstand zum vorherigen Satz der Session im
// selben Abschnitt; nach einer Wiederaufnahme beginnt die Zählung neu.

import '../data/db/datenbank.dart';
import '../data/db/session_logik.dart' show ausZeitText;
import 'format.dart';

/// Satz-id → Anzeige. [saetze] in Erfassungsreihenfolge. Sätze ohne
/// Zeitpunkt (alt/importiert) fehlen.
Map<int, String> zeitAnzeige(List<Satz> saetze, List<SessionAbschnitt> abschnitte) {
  final starts = abschnitte.map((a) => a.start).toList()..sort();
  final ergebnis = <int, String>{};
  Satz? vorher;
  for (final s in saetze) {
    final z = s.zeitpunkt;
    if (z == null) continue;
    var text = formatUhrzeit(z);
    final v = vorher?.zeitpunkt;
    final neuerAbschnitt =
        v != null && starts.any((st) => st.compareTo(v) > 0 && st.compareTo(z) <= 0);
    if (v != null && !neuerAbschnitt) {
      final a = ausZeitText(v), b = ausZeitText(z);
      if (a != null && b != null && !b.isBefore(a)) {
        text += ' · ${formatPause(b.difference(a))}';
      }
    }
    ergebnis[s.id] = text;
    vorher = s;
  }
  return ergebnis;
}
