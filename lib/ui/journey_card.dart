// Journey card (web: .journey-card, "shape per Figma example trip"):
// kicker + service tag, FROM → TO headline, big ETA, transfer count, then a
// per-leg timeline with clock times ending in an "Arrive" row.

import 'package:material_ui/material_ui.dart';
import '../data/stop_labels.dart';
import '../engine/planner.dart';
import 'journey_map.dart';
import 'theme.dart';
import 'widgets.dart';

String _stopName(String? id) => stopName(id);

class JourneyCard extends StatelessWidget {
  final Journey journey;
  final int rank; // 0 = shortest
  final String fromId;
  final String toId;
  final bool saved;
  final VoidCallback onToggleSave;

  /// Arrive-by result: headline the latest departure ("Leave by 8:30 AM")
  /// instead of the trip length.
  final bool leaveBy;
  const JourneyCard({
    super.key,
    required this.journey,
    required this.rank,
    required this.fromId,
    required this.toId,
    required this.saved,
    required this.onToggleSave,
    this.leaveBy = false,
  });

  @override
  Widget build(BuildContext context) {
    final transfers = journey.legs.length - 1;
    final last = journey.legs.isEmpty ? null : journey.legs.last;
    final walkTo = journey.walkTo;
    final walkFrom = journey.walkFrom;
    final arrival = walkTo != null
        ? walkTo.startTime.add(Duration(minutes: walkTo.minutes))
        : last?.startTime.add(Duration(minutes: last.rideMin));
    final departure = walkFrom?.startTime ??
        (journey.legs.isEmpty
            ? walkTo?.startTime
            : journey.legs.first.startTime);
    final walkMin = (walkFrom?.minutes ?? 0) + (walkTo?.minutes ?? 0);
    final transferText = journey.legs.isEmpty
        ? 'Walk only'
        : [
            transfers <= 0
                ? 'No transfers'
                : '$transfers transfer${transfers > 1 ? 's' : ''}',
            if (walkMin > 0) '$walkMin min walk',
          ].join(' · ');

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  leaveBy
                      ? 'Latest departure'
                      : rank == 0
                          ? 'Shortest route'
                          : 'Alternative ${rank + 1}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent),
                  overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              const Spacer(),
              Text(
                  journey.legs.isEmpty
                      ? 'WALK'
                      : journey.fallback
                          ? 'RAPIDKL FALLBACK'
                          : 'UM SHUTTLE',
                  style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 0.6,
                      fontWeight:
                          journey.fallback ? FontWeight.w700 : FontWeight.w400,
                      color: journey.fallback
                          ? AppColors.accent
                          : AppColors.textDim)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text('${_stopName(fromId)} → ${_stopName(toId)}',
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy)),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: saved ? 'Remove from saved' : 'Save trip',
                onPressed: onToggleSave,
                icon: Icon(saved ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: saved ? const Color(0xFFE8B931) : AppColors.textDim),
              ),
            ],
          ),
          if (leaveBy && departure != null) ...[
            // "Leave by 8:30 AM" is too wide to share a line at 375px.
            Text('Leave by ${clockOf(departure)}',
                style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy)),
            Text('${journey.totalMin} min · $transferText',
                style:
                    const TextStyle(fontSize: 13.5, color: AppColors.textDim)),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('${journey.totalMin} min',
                    style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy)),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(transferText,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13.5, color: AppColors.textDim)),
                ),
              ],
            ),
          const SizedBox(height: 10),
          if (walkFrom != null) WalkRow(walk: walkFrom),
          for (var i = 0; i < journey.legs.length; i++)
            _LegRow(leg: journey.legs[i]),
          if (walkTo != null) WalkRow(walk: walkTo),
          _TimelineRow(
            time: arrival == null ? '' : clockOf(arrival),
            marker: const Icon(Icons.flag_rounded,
                size: 20, color: AppColors.accent),
            title: 'Arrive ${_stopName(toId)}',
            titleColor: AppColors.accent,
            connector: false,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => JourneyMapPage(
                    journey: journey, fromId: fromId, toId: toId),
              )),
              icon: const Icon(Icons.map_outlined, size: 18),
              label: const Text('Show on map'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.accent,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusSm)),
                textStyle:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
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
        marker: const SizedBox(
          width: 42,
          height: 26,
          child: Icon(Icons.directions_walk_rounded,
              size: 22, color: AppColors.navy),
        ),
        title: 'Walk ${w.minutes} min to ${_stopName(w.toId)}',
        detail: [
          '${w.metres} m${w.estimated ? ' (approx.)' : ''}',
          if (steps.length > 1) _open ? 'Hide directions' : 'Show directions',
        ].join(' · '),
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
        detail: 'Wait ${leg.waitMin} min · Ride ${leg.rideMin} min',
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
            width: 52,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                marker,
                if (connector)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 20, top: 4),
                      child: Container(width: 2, color: AppColors.border),
                    ),
                  ),
              ],
            ),
          ),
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
