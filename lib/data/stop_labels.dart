// Display-only stop labels (KK_NAMES from the retired web prototype).
// Dev A's stop names in stops.dart stay untouched: this only adds the
// residential colleges' full names (Kolej Kediaman) for display.

import 'places.dart';
import 'stops.dart';

const kkNames = <String, String>{
  'kk1': 'Pertama',
  'kk3': 'Tuanku Kurshiah',
  'kk4': 'Bestari',
  'kk5': 'Dayasari',
  'kk7': "Kurshiah / Bestari / Za'ba", // shared KK3/4/7 stop
  'kk8': 'Kinabalu',
  'kk9': 'Tun Syed Zahiruddin',
  'kk10': 'Kinabalu / Tun Ahmad Zaidi', // shared KK8/10 & FSKTM stop
  'kk11': 'Ungku Aziz',
  'kk12': 'Raja Dr. Nazrin Shah',
  'kk13': "Pendeta Za'aba",
};

/// Stop or place name as stored in the data, e.g. "KK1" or "Padang C".
/// Place names are condensed for cards/timelines ("KK8 Kolej Kediaman
/// Kinabalu" → "KK8 Kinabalu") so journey rows stay scannable.
String stopName(String? id) {
  if (id == null) return '—';
  final stop = stops[id];
  if (stop != null) return stop.name;
  final place = places[id];
  if (place == null) return id;
  return _condense(place.name);
}

/// "KK8 Kolej Kediaman Kinabalu" → "KK8 Kinabalu";
/// other long names keep their head and tail words.
String _condense(String name) {
  final parts = name.split(' ');
  if (parts.length <= 3) return name;
  final tail = parts.sublist(parts.length - 2).join(' ');
  return '${parts.first} $tail';
}

/// Stop name with the college's full name in brackets, e.g. "KK1 (Pertama)".
String stopLabel(String id) {
  final full = kkNames[id];
  return full == null ? stopName(id) : '${stopName(id)} ($full)';
}
