// Results screen — ranked journey cards with total ETA, route badges,
// per-leg wait/ride times, fallback chip, and a notice banner.

import 'package:material_ui/material_ui.dart';
import '../data/stops.dart';
import '../engine/planner.dart';
import '../main.dart' show clockOf, routeBadge;
import '../state/app_state.dart';

class ResultsScreen extends StatelessWidget {
  final AppState state;
  final void Function(Journey) onSelect;
  const ResultsScreen(
      {super.key, required this.state, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: Text(
                '${stops[state.fromId]?.name ?? '?'} → ${stops[state.toId]?.name ?? '?'}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Text('at ${clockOf(state.when)}',
                style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        if (state.banner != null)
          Material(
            color: state.results.isNotEmpty &&
                    state.results.first.fallback
                ? Colors.orange.shade100
                : Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                const Icon(Icons.info_outline, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(state.banner!)),
              ]),
            ),
          ),
        Expanded(
          child: state.results.isEmpty
              ? const Center(child: Text('No route found — try another time or pair.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: state.results.length,
                  itemBuilder: (ctx, i) =>
                      _JourneyCard(journey: state.results[i], onTap: () => onSelect(state.results[i])),
                ),
        ),
      ],
    );
  }
}

class _JourneyCard extends StatelessWidget {
  final Journey journey;
  final VoidCallback onTap;
  const _JourneyCard({required this.journey, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('${journey.totalMin} min',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const Spacer(),
                  if (journey.fallback)
                    Chip(
                      label: const Text('RapidKL fallback'),
                      visualDensity: VisualDensity.compact,
                      backgroundColor: Colors.orange.shade100,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              for (final leg in journey.legs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      routeBadge(context, leg.route),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${stops[leg.boardStop]?.name ?? '?'} → ${stops[leg.alightStop]?.name ?? '?'}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text('wait ${leg.waitMin}m · ride ${leg.rideMin}m',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              if (journey.notice != null) ...[
                const SizedBox(height: 4),
                Text(journey.notice!,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(fontStyle: FontStyle.italic)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
