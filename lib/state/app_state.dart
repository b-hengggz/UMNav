// Shared app state — search inputs, demo clock, results, recents and saved
// trips. UI recomputes nothing: results come straight from Planner.planTrip
// (contract §3). Screens rebuild by listening to this notifier.

import 'package:material_ui/material_ui.dart';
import '../data/stop_labels.dart';
import '../engine/planner.dart';

class DemoPreset {
  final String label;
  final DateTime? time; // null = use the real clock
  const DemoPreset(this.label, this.time);
}

/// A FROM → TO pair, used for recent searches and saved trips.
class TripPair {
  final String fromId;
  final String toId;
  const TripPair(this.fromId, this.toId);

  String get label => '${stopName(fromId)} → ${stopName(toId)}';

  @override
  bool operator ==(Object other) =>
      other is TripPair && other.fromId == fromId && other.toId == toId;
  @override
  int get hashCode => Object.hash(fromId, toId);
}

/// Demo time simulator presets (pitch-critical), same as the web pill.
List<DemoPreset> demoPresets([DateTime? now]) {
  now ??= DateTime.now();
  DateTime next(int weekday, int hour, int minute) {
    final d = DateTime(now!.year, now.month, now.day, hour, minute);
    return d.add(Duration(days: (weekday - d.weekday + 7) % 7));
  }

  return [
    const DemoPreset('Now', null),
    DemoPreset('Tue 8:15 AM', next(DateTime.tuesday, 8, 15)),
    DemoPreset('Fri 1:00 PM', next(DateTime.friday, 13, 0)),
    DemoPreset('Sunday', next(DateTime.sunday, 13, 0)),
  ];
}

class AppState extends ChangeNotifier {
  /// First-launch screen done (the old name stays so tests keep working).
  bool signedIn = false;

  /// Hidden "Demo time" control for judges/demos (About → tap the version
  /// row 5 times). Students never see the clock presets.
  bool demoMode = false;

  /// Optional home college picked on first launch; prefills FROM.
  String? homeId;

  String? fromId;
  String? toId;
  /// Arrive-by target picked on the Plan screen; null = "Leave now".
  TimeOfDay? arriveByTime;
  DemoPreset demo = const DemoPreset('Now', null);

  /// null = no search run yet (results panel hidden).
  List<Journey>? results;
  String? banner;

  final List<TripPair> recent = [];
  final List<TripPair> saved = [];

  DateTime get when => demo.time ?? DateTime.now();
  bool get canSearch => fromId != null && toId != null;

  /// The arrive-by deadline on the demo clock's day: with the Tue 8:15 preset,
  /// 9:00 means Tuesday 9:00. On the real clock a time already past today
  /// means tomorrow.
  DateTime? get arriveBy {
    final t = arriveByTime;
    if (t == null) return null;
    final base = when;
    var d = DateTime(base.year, base.month, base.day, t.hour, t.minute);
    if (demo.time == null && d.isBefore(base)) {
      d = DateTime(base.year, base.month, base.day + 1, t.hour, t.minute);
    }
    return d;
  }

  /// Next whole hour on the demo clock (Tue 8:15 AM suggests 9:00 AM).
  TimeOfDay get defaultArriveBy =>
      TimeOfDay(hour: (when.hour + 1) % 24, minute: 0);

  /// Switch to arrive-by at [t], or back to leave now (null).
  void setArriveBy(TimeOfDay? t) {
    arriveByTime = t;
    if (results != null) search(); // keep results in step with the mode
    notifyListeners();
  }

  void signIn() {
    signedIn = true;
    notifyListeners();
  }

  /// First launch finished: remember the home college (if any) and start
  /// planning from it.
  void finishOnboarding({String? home}) {
    homeId = home;
    if (home != null && fromId == null) fromId = home;
    signIn();
  }

  void setHome(String? id) {
    homeId = id;
    notifyListeners();
  }

  void setDemoMode(bool on) {
    demoMode = on;
    if (!on && demo.time != null) {
      setDemo(const DemoPreset('Now', null));
      return;
    }
    notifyListeners();
  }

  // Changing an end drops results for the old trip: the Plan page shows
  // results only for a complete FROM/TO pair.
  // Picking the second end runs the search straight away: no "Find" button
  // to hunt for.
  void setFrom(String? id) {
    if (id != fromId) results = banner = null;
    fromId = id;
    if (results == null && canSearch) return search();
    notifyListeners();
  }

  void setTo(String? id) {
    if (id != toId) results = banner = null;
    toId = id;
    if (results == null && canSearch) return search();
    notifyListeners();
  }

  void swap() {
    final f = fromId;
    fromId = toId;
    toId = f;
    if (canSearch) return search(); // show the reversed trip
    notifyListeners();
  }

  void setDemo(DemoPreset preset) {
    demo = preset;
    if (results != null) search(); // keep results in step with the clock
    notifyListeners();
  }

  void search() {
    if (!canSearch) return;
    results = Planner.planTrip(fromId!, toId!, when, arriveBy: arriveBy);
    banner = results!.isNotEmpty ? results!.first.notice : null;
    final pair = TripPair(fromId!, toId!);
    recent
      ..remove(pair)
      ..insert(0, pair);
    if (recent.length > 5) recent.removeLast();
    notifyListeners();
  }

  void clearResults() {
    results = null;
    banner = null;
    notifyListeners();
  }

  void usePair(TripPair p) {
    fromId = p.fromId;
    toId = p.toId;
    search();
  }

  void clearRecent() {
    recent.clear();
    notifyListeners();
  }

  bool isSaved(TripPair p) => saved.contains(p);

  void toggleSaved(TripPair p) {
    if (!saved.remove(p)) saved.insert(0, p);
    notifyListeners();
  }
}
