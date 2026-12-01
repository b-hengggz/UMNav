// Shared app state — holds the search inputs, demo clock and last results.
// UI recomputes nothing: results come straight from Planner.plan (contract §3).

import '../data/stops.dart';
import '../engine/planner.dart';

class DemoPreset {
  final String label;
  final DateTime? time; // null = use the real clock
  const DemoPreset(this.label, this.time);
}

class AppState {
  String? fromId;
  String? toId;
  DateTime? arriveBy;
  DemoPreset demo = const DemoPreset('Now', null);
  List<Journey> results = [];
  String? banner;

  DateTime get when =>
      demo.time ?? DateTime.now();

  void search() {
    if (fromId == null || toId == null) {
      results = [];
      banner = null;
      return;
    }
    results = Planner.plan(fromId!, toId!, when, arriveBy: arriveBy);
    banner = results.isNotEmpty
        ? results.first.notice
        : 'No route found between these stops for this time.';
  }

  List<Stop> get allStops => stops.values.toList();
}
