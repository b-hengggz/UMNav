// Buses tab: search, then one card per route that already says where it
// goes, how often it runs, its hours and whether it runs right now. Tap a
// card for the full stop list in the route's colour.

import 'package:material_ui/material_ui.dart';

import '../../data/routes.dart';
import '../../data/stop_labels.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets.dart';

String busLabel(BusRoute r) {
  final name = r.name.replaceAll(RegExp(r'\s*\([^)]*\)'), '');
  final m = RegExp(r'^Route\s+(.+)$').firstMatch(name);
  return m != null ? 'Bus ${m.group(1)}' : name;
}

/// "Clockwise loop · 8 stops".
String routeBlurb(BusRoute r) {
  final kind = RegExp(r'\(([^)]*)\)').firstMatch(r.name)?.group(1);
  final n = r.loop && r.stops.length > 1 && r.stops.first == r.stops.last
      ? r.stops.length - 1
      : r.stops.length;
  final shape = r.loop ? 'loop' : 'route';
  final lead = kind == null
      ? '${shape[0].toUpperCase()}${shape.substring(1)}'
      : '$kind $shape';
  return '$lead · $n stops';
}

/// "7:30" → "7:30 AM".
String _hhmm12(String hhmm) {
  final p = hhmm.split(':');
  final t = DateTime(2000, 1, 1, int.parse(p[0]), int.parse(p[1]));
  return clockOf(t).replaceFirst(':00', ''); // "10 PM", "7:30 AM"
}

enum RouteStatus { running, lunchBreak, notToday, ended }

/// Whether [r] runs at [when], from the timetable rules in lib/data
/// (UM shuttles: weekdays, paused 12:30–14:30; feeders: daily).
RouteStatus routeStatus(BusRoute r, DateTime when) {
  int mins(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  final shuttle = shuttleRoutes.any((s) => s.id == r.id);
  if (shuttle && !UmRules.shuttleDays.contains(when.weekday)) {
    return RouteStatus.notToday;
  }
  final now = when.hour * 60 + when.minute;
  if (now < mins(r.firstBus) || now > mins(r.lastBus)) {
    return RouteStatus.ended;
  }
  if (shuttle &&
      now >= mins(UmRules.breakStart) &&
      now < mins(UmRules.breakEnd)) {
    return RouteStatus.lunchBreak;
  }
  return RouteStatus.running;
}

class RoutesScreen extends StatefulWidget {
  final AppState state;
  const RoutesScreen({super.key, required this.state});

  @override
  State<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends State<RoutesScreen> {
  String _query = '';
  String? _openId; // accordion: one card open at a time

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  bool _matches(BusRoute r, String q) {
    if (q.isEmpty) return true;
    final hay = '${r.id} ${r.name} ${busLabel(r)} '
            '${r.stops.map(stopLabel).join(' ')} '
            // T815 serves KK13 from the UIA stops beside it.
            '${nearbyStops.entries.where((e) => e.value.any(r.stops.contains)).map((e) => stopLabel(e.key)).join(' ')}'
        .toLowerCase();
    return hay.contains(q);
  }

  Widget _card(BusRoute r, DateTime when) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: RouteCard(
          route: r,
          status: routeStatus(r, when),
          open: _openId == r.id,
          onTap: () => setState(() => _openId = _openId == r.id ? null : r.id),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final when = widget.state.when;
        final q = _query.trim().toLowerCase();
        final shuttles = shuttleRoutes.where((r) => _matches(r, q)).toList();
        final feeders = feederRoutes.where((r) => _matches(r, q)).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSizes.gap, AppSizes.gap, AppSizes.gap, 32),
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 6, bottom: 14),
              child: Text('Buses',
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy)),
            ),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Search a bus or stop',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  prefixIcon: Icon(Icons.search, color: AppColors.textDim),
                ),
              ),
            ),
            if (shuttles.isNotEmpty) ...[
              SectionHead(
                  title: 'UM shuttles · '
                      '${_weekdays[when.weekday - 1]} ${clockOf(when)}'),
              for (final r in shuttles) _card(r, when),
            ],
            if (feeders.isNotEmpty) ...[
              const SectionHead(title: 'RapidKL feeders'),
              for (final r in feeders) _card(r, when),
            ],
            if (shuttles.isEmpty && feeders.isEmpty)
              const Padding(
                padding: EdgeInsets.all(AppSizes.gap),
                child: Text(
                  'No buses match that search.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textDim, fontSize: 13.5),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Pressable route card (web: .route-card--pressable). The whole card is the
/// button: tap to expand the schedule pill and the stop timeline.
class RouteCard extends StatelessWidget {
  final BusRoute route;
  final RouteStatus status;
  final bool open;
  final VoidCallback onTap;
  const RouteCard({
    super.key,
    required this.route,
    required this.status,
    required this.open,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final r = route;
    final color = hexColor(r.color);
    final feeder = feederRoutes.any((f) => f.id == r.id);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: cardDecoration().copyWith(
        boxShadow: open
            ? const [
                BoxShadow(
                  color: Color(0x1F12315C),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ]
            : cardShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSizes.radius),
          splashColor: AppColors.accentLight,
          onTap: onTap,
          child: Semantics(
            button: true,
            expanded: open,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.gap),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        constraints: const BoxConstraints(minWidth: 46),
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(r.id,
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: inkOn(color))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    feeder ? r.name : busLabel(r),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                ),
                                _StatusPill(status: status),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${routeBlurb(r)}\n'
                              'Every ${r.headwayMin} min · '
                              '${_hhmm12(r.firstBus)}–${_hhmm12(r.lastBus)}'
                              '${feeder ? ' · daily' : ' · Mon–Fri'}',
                              style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: AppColors.textDim),
                            ),
                          ],
                        ),
                      ),
                      AnimatedRotation(
                        turns: open ? 0.5 : 0,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        child: const Icon(
                          Icons.expand_more_rounded,
                          size: 24,
                          color: AppColors.textDim,
                        ),
                      ),
                    ],
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    alignment: Alignment.topCenter,
                    child: open
                        ? _RouteDetails(route: r, color: color)
                        : const SizedBox(width: double.infinity),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Expanded body: schedule pill, vertical stop timeline in the route's
/// colour (terminal stops ringed), and a loop / one-way note.
class _RouteDetails extends StatelessWidget {
  final BusRoute route;
  final Color color;
  const _RouteDetails({required this.route, required this.color});

  @override
  Widget build(BuildContext context) {
    final seq = route.stops;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 6),
        for (var i = 0; i < seq.length; i++)
          _StopLineItem(
            stopId: seq[i],
            color: color,
            first: i == 0,
            last: i == seq.length - 1,
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(Icons.directions_bus_rounded, size: 16, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                route.loop
                    ? 'Loop service — returns to its first stop.'
                    : 'One-way service.',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textDim,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One row of the stop timeline (web: .route-stopline__item): grey
/// connector line, coloured dot, stop name with the KK full name in brackets.
class _StopLineItem extends StatelessWidget {
  final String stopId;
  final Color color;
  final bool first;
  final bool last;
  const _StopLineItem({
    required this.stopId,
    required this.color,
    required this.first,
    required this.last,
  });

  @override
  Widget build(BuildContext context) {
    final terminal = first || last;
    final full = kkNames[stopId];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Connector: starts at the first dot, ends at the last.
                Column(
                  children: [
                    Expanded(
                      child: Container(
                        width: 2,
                        color: first ? null : AppColors.border,
                      ),
                    ),
                    Expanded(
                      child: Container(
                        width: 2,
                        color: last ? null : AppColors.border,
                      ),
                    ),
                  ],
                ),
                Container(
                  width: terminal ? 13 : 10,
                  height: terminal ? 13 : 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: terminal
                        ? [BoxShadow(color: color, spreadRadius: 1.5)]
                        : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Text.rich(
                TextSpan(
                  text: stopName(stopId),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                  children: [
                    if (full != null)
                      TextSpan(
                        text: '  ($full)',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textDim,
                        ),
                      ),
                    if (first) const TextSpan(text: '  ·  start'),
                    if (last) const TextSpan(text: '  ·  end'),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final RouteStatus status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final (text, bg, fg) = switch (status) {
      RouteStatus.running => ('Running', AppColors.okBg, AppColors.okText),
      RouteStatus.lunchBreak => ('Lunch break', AppColors.warnBg, AppColors.warnText),
      RouteStatus.notToday => ('Not today', AppColors.muted, AppColors.textDim),
      RouteStatus.ended => ('Not running', AppColors.muted, AppColors.textDim),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}
