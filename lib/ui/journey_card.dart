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
    final arrival = last?.startTime.add(Duration(minutes: last.rideMin));
    final departure =
        journey.legs.isEmpty ? null : journey.legs.first.startTime;
    final transferText = transfers <= 0
        ? 'No transfers'
        : '$transfers transfer${transfers > 1 ? 's' : ''}';

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                  leaveBy
                      ? 'Latest departure'
                      : rank == 0
                          ? 'Shortest route'
                          : 'Alternative ${rank + 1}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent)),
              const Spacer(),
              Text(journey.fallback ? 'RAPIDKL FALLBACK' : 'UM SHUTTLE',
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
          for (var i = 0; i < journey.legs.length; i++)
            _LegRow(leg: journey.legs[i]),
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
  const _TimelineRow({
    required this.time,
    required this.marker,
    required this.title,
    this.detail,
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
