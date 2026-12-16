// Keeps the few things worth remembering between launches: first launch
// done, home college, saved and recent trips. Loaded once in main(); widget
// tests skip it and run on in-memory state.

import 'package:shared_preferences/shared_preferences.dart';

import '../data/places.dart';
import '../data/stops.dart';
import 'app_state.dart';

class PrefsStore {
  static const _kOnboarded = 'onboarded';
  static const _kHome = 'homeId';
  static const _kSaved = 'savedTrips';
  static const _kRecent = 'recentTrips';

  static bool _known(String id) =>
      stops.containsKey(id) || places.containsKey(id);

  static List<TripPair> _pairs(List<String>? raw) => [
        for (final e in raw ?? const <String>[])
          if (e.split('|') case [final f, final t] when _known(f) && _known(t))
            TripPair(f, t),
      ];

  static List<String> _raw(List<TripPair> ps) =>
      [for (final p in ps) '${p.fromId}|${p.toId}'];

  /// Restores [s] from disk, then saves it after every change.
  static Future<void> bind(AppState s) async {
    final prefs = await SharedPreferences.getInstance();
    final home = prefs.getString(_kHome);
    s
      ..signedIn = prefs.getBool(_kOnboarded) ?? false
      ..homeId = home != null && _known(home) ? home : null
      ..fromId = s.homeId;
    s.saved
      ..clear()
      ..addAll(_pairs(prefs.getStringList(_kSaved)));
    s.recent
      ..clear()
      ..addAll(_pairs(prefs.getStringList(_kRecent)));

    s.addListener(() {
      prefs.setBool(_kOnboarded, s.signedIn);
      final h = s.homeId;
      h == null ? prefs.remove(_kHome) : prefs.setString(_kHome, h);
      prefs.setStringList(_kSaved, _raw(s.saved));
      prefs.setStringList(_kRecent, _raw(s.recent));
    });
  }
}
