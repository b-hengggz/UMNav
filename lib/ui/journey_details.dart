// Trip details: the journey map fills the screen and the steps sit in a
// sheet you can drag up, so map and steps are one screen (no separate
// "Show on map" step).

import 'package:material_ui/material_ui.dart';

import '../data/stop_labels.dart';
import '../engine/planner.dart';
import 'journey_card.dart';
import 'journey_map.dart';
import 'theme.dart';

class JourneyDetailsPage extends StatelessWidget {
  final Journey journey;
  final String fromId;
  final String toId;
  final bool leaveBy;
  const JourneyDetailsPage({
    super.key,
    required this.journey,
    required this.fromId,
    required this.toId,
    this.leaveBy = false,
  });

  @override
  Widget build(BuildContext context) {
    final dep = journeyDeparture(journey);
    final arr = journeyArrival(journey);
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.maxWidth),
          child: LayoutBuilder(builder: (context, box) {
            return Stack(
              children: [
                // Map on the top part of the screen, above the sheet's
                // resting height.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: box.maxHeight * 0.54,
                  child: JourneyMap(journey: journey, showLegend: false),
                ),
                Positioned(
                  top: top + 10,
                  left: 12,
                  child: Material(
                    color: AppColors.card,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: IconButton(
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded,
                          color: AppColors.navy),
                    ),
                  ),
                ),
                DraggableScrollableSheet(
                  initialChildSize: 0.48,
                  minChildSize: 0.48,
                  maxChildSize: 0.92,
                  builder: (context, scroll) => Container(
                    decoration: const BoxDecoration(
                      color: AppColors.card,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(20)),
                      boxShadow: [
                        BoxShadow(
                            color: Color(0x1A12315C),
                            blurRadius: 16,
                            offset: Offset(0, -4)),
                      ],
                    ),
                    child: ListView(
                      controller: scroll,
                      padding: EdgeInsets.fromLTRB(
                          16, 8, 16, 24 + MediaQuery.paddingOf(context).bottom),
                      children: [
                        Center(
                          child: Container(
                            width: 36,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.border,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                            leaveBy && dep != null
                                ? 'Leave by ${clockOf(dep)}'
                                : '${journey.totalMin} min',
                            style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy)),
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (dep != null && arr != null)
                              '${clockOf(dep)} → ${clockOf(arr)}',
                            '${stopName(fromId)} → ${stopName(toId)}',
                          ].join(' · '),
                          style: const TextStyle(
                              fontSize: 13.5, color: AppColors.textDim),
                        ),
                        const SizedBox(height: 4),
                        Text(journeySummary(journey),
                            style: const TextStyle(
                                fontSize: 13.5, color: AppColors.textDim)),
                        const Divider(height: 24, color: AppColors.border),
                        JourneyTimeline(journey: journey, toId: toId),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
