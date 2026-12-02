// Display-only stop labels (ported from the web app's KK_NAMES in js/app.js).
// Dev A's stop names in stops.dart stay untouched: this only adds the
// residential colleges' full names (Kolej Kediaman) for display.

import 'stops.dart';

const kkNames = <String, String>{
  'kk1': 'Pertama',
  'kk3': 'Tuanku Kurshiah',
  'kk4': 'Bestari',
  'kk5': 'Dayasari',
  'kk7': "Za'Ba",
  'kk8': 'Kinabalu',
  'kk9': 'Tun Syed Zahiruddin',
  'kk10': 'Tun Ahmad Zaidi',
  'kk12': 'Raja Dr. Nazrin Shah',
  'kk13': "Pendeta Za'aba",
};

/// Stop name as stored in the data, e.g. "KK1".
String stopName(String? id) => id == null ? '—' : stops[id]?.name ?? id;

/// Stop name with the college's full name in brackets, e.g. "KK1 (Pertama)".
String stopLabel(String id) {
  final full = kkNames[id];
  return full == null ? stopName(id) : '${stopName(id)} ($full)';
}
