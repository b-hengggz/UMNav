// Timeline screen — step-by-step vertical journey with clock times.

import 'package:material_ui/material_ui.dart';
import '../data/stops.dart';
import '../engine/planner.dart';
import '../main.dart' show clockOf, routeBadge;

class TimelineScreen extends StatelessWidget {
  final Journey journey;
  const TimelineScreen({super.key, required this.journey});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(children: [
          Text('${journey.totalMin} min total',
              style: Theme.of(context).textTheme.titleLarge),
          const Spacer(),
          if (journey.fallback)
            Chip(
              label: const Text('RapidKL fallback'),
              visualDensity: VisualDensity.compact,
              backgroundColor: Colors.orange.shade100,
            ),
        ]),
        if (journey.notice != null) ...[
          const SizedBox(height: 8),
          Text(journey.notice!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontStyle: FontStyle.italic)),
        ],
        const SizedBox(height: 16),
        for (var i = 0; i < journey.legs.length; i++)
          _LegTimeline(leg: journey.legs[i], isLast: i == journey.legs.length - 1),
      ],
    );
  }
}

class _LegTimeline extends StatelessWidget {
  final Leg leg;
  final bool isLast;
  const _LegTimeline({required this.leg, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final arrive = leg.startTime.add(Duration(minutes: leg.rideMin));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 56,
              child: Text(clockOf(leg.startTime),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            routeBadge(context, leg.route),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Board at ${stops[leg.boardStop]?.name ?? '?'}${leg.waitMin > 0 ? ' (wait ${leg.waitMin} min)' : ''}',
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                width: 2,
                height: 20,
                color: Colors.grey.shade400,
              ),
              Text('Ride ${leg.rideMin} min toward ${stops[leg.alightStop]?.name ?? '?'}',
                  style: Theme.of(context).textTheme.bodySmall),
              Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                width: 2,
                height: 20,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ),
        Row(
          children: [
            SizedBox(
              width: 56,
              child: Text(clockOf(arrive),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            Icon(isLast ? Icons.flag : Icons.sync_alt, size: 18,
                color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(isLast
                  ? 'Arrive ${stops[leg.alightStop]?.name ?? '?'}'
                  : 'Alight at ${stops[leg.alightStop]?.name ?? '?'} and transfer'),
            ),
          ],
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
