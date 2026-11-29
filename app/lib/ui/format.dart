/// Anzeigeformate (Schweizer Schreibweise).
library;

/// `2025-03-06` → `06.03.2025`
String formatDatum(String isoDatum) {
  final teile = isoDatum.split('-');
  if (teile.length != 3) return isoDatum;
  return '${teile[2]}.${teile[1]}.${teile[0]}';
}

/// Zahl mit höchstens [stellen] Nachkommastellen, Komma als Dezimalzeichen.
/// 90.72 → `90,72`, 35.0 → `35`
String formatZahl(double wert, {int stellen = 2}) {
  var s = wert.toStringAsFixed(stellen);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return s.replaceAll('.', ',');
}

/// Liest eine Zahl mit Komma oder Punkt (`80,5` / `80.5`); leer → null.
double? leseZahl(String text) {
  final t = text.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  return double.tryParse(t);
}

/// [Änderung M2] I-31: `2026-11-30 18:42:05` → `18:42`
String formatUhrzeit(String zeitpunkt) =>
    zeitpunkt.length >= 16 ? zeitpunkt.substring(11, 16) : zeitpunkt;

/// Dauer einer Session: `45 min`, `1 h 12 min`.
String formatDauer(Duration d) {
  final min = d.inMinutes;
  if (min < 60) return '$min min';
  final m = min % 60;
  return '${min ~/ 60} h${m == 0 ? '' : ' $m min'}';
}

/// Pause seit dem vorherigen Satz: `+2:15`, `+1:02:05`.
String formatPause(Duration d) {
  final s = d.inSeconds.abs();
  String zwei(int n) => n.toString().padLeft(2, '0');
  return s >= 3600
      ? '+${s ~/ 3600}:${zwei((s % 3600) ~/ 60)}:${zwei(s % 60)}'
      : '+${s ~/ 60}:${zwei(s % 60)}';
}
