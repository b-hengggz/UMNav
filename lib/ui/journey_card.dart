// Journey card (web: .journey-card, "shape per Figma example trip"):
// kicker + service tag, FROM → TO headline, big ETA, transfer count, then a
// per-leg timeline with clock times ending in an "Arrive" row.

import 'package:material_ui/material_ui.dart';
import '../data/stop_labels.dart';
import '../engine/planner.dart';
import 'journey_details.dart';
import 'theme.dart';
import 'widgets.dart';

String _stopName(String? id) => stopName(id);

/// "Bus D" for UM shuttles, the bare number for RapidKL feeders ("T815").
String busName(String routeId) =>
    routeId.startsWith('T') ? routeId : 'Bus $routeId';

/// Time the trip ends (walks included), or null for an empty journey.
DateTime? journeyArrival(Journey j) {
  final walkTo = j.walkTo;
  final last = j.legs.isEmpty ? null : j.legs.last;
  return walkTo != null
      ? walkTo.startTime.add(Duration(minutes: walkTo.minutes))
      : last?.startTime.add(Duration(minutes: last.rideMin));
}

/// Time the trip starts.
DateTime? journeyDeparture(Journey j) =>
    j.walkFrom?.startTime ??
    (j.legs.isEmpty ? j.walkTo?.startTime : j.legs.first.startTime);

/// "No transfers · 2 min walk".
String journeySummary(Journey j) {
  final transfers = j.legs.length - 1;
  final walkMin = (j.walkFrom?.minutes ?? 0) + (j.walkTo?.minutes ?? 0);
  if (j.legs.isEmpty) return 'Walk only';
  return [
    transfers <= 0
        ? 'No transfers'
        : '$transfers transfer${transfers > 1 ? 's' : ''}',
    if (walkMin > 0) '$walkMin min walk',
  ].join(' · ');
}

/// A wait at least this long gets called out on the card.
const longWaitMin = 20;

/// Compact result card: what kind of option, how long, when you arrive,
/// the legs at a glance and when the bus leaves. Tap for steps and map.
class JourneyCard extends StatelessWidget {
  final Journey journey;
  final int rank; // 0 = shortest
  final String fromId;
  final String toId;

  /// Arrive-by result: headline the latest departure ("Leave by 8:30 AM")
  /// instead of the trip length.
  final bool leaveBy;
  const JourneyCard({
    super.key,
    required this.journey,
    required this.rank,
    required this.fromId,
    required this.toId,
    this.leaveBy = false,
  });

  @override
  Widget build(BuildContext context) {
    final j = journey;
    final arrival = journeyArrival(j);
    final departure = journeyDeparture(j);
    final first = j.legs.isEmpty ? null : j.legs.first;
    final longWait =
        j.legs.where((l) => l.waitMin >= longWaitMin && l.boardStop != null).firstOrNull;
    final tag = leaveBy
        ? 'Latest departure'
        : rank == 0
            ? 'Shortest route'
            : 'Other option';

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppSizes.radius),
      shadowColor: const Color(0x2612315C),
      elevation: 1.5,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSizes.radius),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => JourneyDetailsPage(
              journey: j, fromId: fromId, toId: toId, leaveBy: leaveBy),
        )),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(child: _Tag(text: tag, strong: rank == 0 || leaveBy)),
                  const SizedBox(width: 8),
                  const Spacer(),
                  if (arrival != null)
                    Text('Arrive ${clockOf(arrival)}',
                        style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDim)),
                ],
              ),
              const SizedBox(height: 6),
              if (leaveBy && departure != null) ...[
                Text('Leave by ${clockOf(departure)}',
                    style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy)),
                Text('${j.totalMin} min · ${journeySummary(j)}',
                    style: const TextStyle(
                        fontSize: 13.5, color: AppColors.textDim)),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text('${j.totalMin} min',
                        style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: AppColors.navy)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(journeySummary(j),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13.5, color: AppColors.textDim)),
                    ),
                  ],
                ),
              const SizedBox(height: 10),
              _LegStrip(journey: j),
              if (longWait != null) ...[
                const SizedBox(height: 12),
                NoticeBox(
                  icon: Icons.hourglass_top_rounded,
                  text: 'Next ${busName(longWait.route)} is at '
                      '${clockOf(longWait.startTime)}, a ${longWait.waitMin} '
                      'min wait.${longWait.waitMin * 2 >= j.totalMin ? ' Most of this trip is waiting.' : ''}',
                ),
              ],
              const Divider(height: 24, color: AppColors.border),
              Row(
                children: [
                  Icon(
                      first == null
                          ? Icons.directions_walk_rounded
                          : Icons.directions_bus_outlined,
                      size: 19,
                      color: AppColors.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: first == null || first.boardStop == null
                        ? Text(
                            first == null
                                ? 'Walk the whole way'
                                : '${busName(first.route)} to ${stopName(first.alightStop)}',
                            style: const TextStyle(
                                fontSize: 14, color: AppColors.navy))
                        : Text.rich(
                            TextSpan(
                              style: const TextStyle(
                                  fontSize: 14, color: AppColors.navy),
                              children: [
                                TextSpan(
                                    text: '${busName(first.route)} leaves '),
                                TextSpan(
                                    text: stopName(first.boardStop),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                const TextSpan(text: ' at '),
                                TextSpan(
                                    text: clockOf(first.startTime),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                  ),
                  if (!leaveBy && first != null && first.boardStop != null)
                    _Countdown(
                        minutes: (j.walkFrom?.minutes ?? 0) + first.waitMin),
                  const Icon(Icons.chevron_right_rounded,
                      color: AppColors.placeholder),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final bool strong;
  const _Tag({required this.text, required this.strong});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: strong ? AppColors.accentLight : AppColors.muted,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: strong ? AppColors.accent : AppColors.textDim)),
      );
}

class _Countdown extends StatelessWidget {
  final int minutes;
  const _Countdown({required this.minutes});

  @override
  Widget build(BuildContext context) {
    final soon = minutes < longWaitMin;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Text(
        minutes <= 0 ? 'now' : 'in $minutes min',
        style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: soon ? AppColors.okText : AppColors.warnText),
      ),
    );
  }
}

/// The legs at a glance: walk 2 › [D] › walk 2.
class _LegStrip extends StatelessWidget {
  final Journey journey;
  const _LegStrip({required this.journey});

  @override
  Widget build(BuildContext context) {
    final parts = <Widget>[
      if (journey.walkFrom case final w?) _walk(w.minutes),
      for (final l in journey.legs) RouteBadge(l.route),
      if (journey.walkTo case final w?) _walk(w.minutes),
    ];
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 2,
      runSpacing: 6,
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0)
            const Icon(Icons.chevron_right_rounded,
                size: 18, color: AppColors.placeholder),
          parts[i],
        ],
      ],
    );
  }

  Widget _walk(int min) => Semantics(
        label: 'walk $min minutes',
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.directions_walk_rounded,
              size: 19, color: AppColors.navy),
          Text('$min',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy)),
        ]),
      );
}

/// Every step of a journey as a timeline: walks, bus legs, then "Arrive".
class JourneyTimeline extends StatelessWidget {
  final Journey journey;
  final String toId;
  const JourneyTimeline(
      {super.key, required this.journey, required this.toId});

  @override
  Widget build(BuildContext context) {
    final arrival = journeyArrival(journey);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (journey.walkFrom != null) WalkRow(walk: journey.walkFrom!),
        for (final l in journey.legs) _LegRow(leg: l),
        if (journey.walkTo != null) WalkRow(walk: journey.walkTo!),
        _TimelineRow(
          time: arrival == null ? '' : clockOf(arrival),
          marker: const Icon(Icons.location_on_rounded,
              size: 22, color: AppColors.accent),
          title: 'Arrive ${_stopName(toId)}',
          titleColor: AppColors.accent,
          connector: false,
        ),
      ],
    );
  }
}

/// A walk in the timeline: "Walk 6 min to KK1 bus stop", with the
/// turn-by-turn steps behind a tap.
class WalkRow extends StatefulWidget {
  final Walk walk;
  const WalkRow({super.key, required this.walk});

  @override
  State<WalkRow> createState() => _WalkRowState();
}

class _WalkRowState extends State<WalkRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final w = widget.walk;
    final steps = w.steps;
    return InkWell(
      onTap: steps.length > 1 ? () => setState(() => _open = !_open) : null,
      child: _TimelineRow(
        time: clockOf(w.startTime),
        marker: const Icon(Icons.directions_walk_rounded,
            size: 22, color: AppColors.navy),
        title: 'Walk ${w.minutes} min to ${_stopName(w.toId)}',
        detail: '${w.metres} m${steps.length > 1 ? (_open ? ' · Hide directions' : ' · Directions') : ''}',
        extra: _open
            ? [
                for (final st in steps)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text('• $st',
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.navy)),
                  ),
              ]
            : const [],
        connector: true,
      ),
    );
  }
}

class _LegRow extends StatelessWidget {
  final Leg leg;
  const _LegRow({required this.leg});

  @override
  Widget build(BuildContext context) => _TimelineRow(
        time: clockOf(leg.startTime),
        marker: RouteBadge(leg.route),
        title: '${_stopName(leg.boardStop)} → ${_stopName(leg.alightStop)}',
        detail: '${leg.waitMin} min wait · ${leg.rideMin} min ride',
        connector: true,
      );
}

/// One timeline row: time | marker | text, with a grey connector line
/// running down from the marker to the next row (.journey-leg::after).
class _TimelineRow extends StatelessWidget {
  final String time;
  final Widget marker;
  final String title;
  final String? detail;
  final Color titleColor;
  final bool connector;
  final List<Widget> extra;
  const _TimelineRow({
    required this.time,
    required this.marker,
    required this.title,
    this.detail,
    this.extra = const [],
    this.titleColor = AppColors.navy,
    required this.connector,
  });

  @override
  Widget build(BuildContext context) {
    // Marker column: every marker (route badge, walk icon, flag) centers on
    // one axis; the connector line drops from that same center so badges,
    // icon and flag all align vertically. Wide enough for a one-line "T789".
    const markerColumn = 64.0;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 70,
            child: Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(time,
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy)),
            ),
          ),
          SizedBox(
            width: markerColumn,
            child: Column(
              children: [
                marker,
                if (connector)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Center(
                        child: Container(width: 2, color: AppColors.border),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 5, bottom: connector ? 12 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: titleColor)),
                  if (detail != null) ...[
                    const SizedBox(height: 2),
                    Text(detail!,
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.textDim)),
                  ],
                  ...extra,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
