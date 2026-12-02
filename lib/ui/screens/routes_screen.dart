// Page 4 — Bus routes (web: #page-routes): search box, "Available services"
// with a LIVE DATA tag, and one pressable card per route (accordion) that
// expands into a schedule pill and a stop timeline in the route's colour.

import 'package:material_ui/material_ui.dart';

import '../../data/routes.dart';
import '../../data/stop_labels.dart';
import '../theme.dart';
import '../widgets.dart';

String busLabel(BusRoute r) {
  final name = r.name.replaceAll(RegExp(r'\s*\([^)]*\)'), '');
  final m = RegExp(r'^Route\s+(.+)$').firstMatch(name);
  return m != null ? 'Bus ${m.group(1)}' : name;
}

class RoutesScreen extends StatefulWidget {
  const RoutesScreen({super.key});

  @override
  State<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends State<RoutesScreen> {
  String _query = '';
  String? _openId; // accordion: one card open at a time

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final all = [...shuttleRoutes, ...feederRoutes];
    final matches = all.where((r) {
      if (q.isEmpty) return true;
      final hay =
          '${r.id} ${r.name} ${busLabel(r)} '
                  '${r.stops.map(stopLabel).join(' ')}'
              .toLowerCase();
      return hay.contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.gap,
        AppSizes.gap,
        AppSizes.gap,
        96,
      ),
      children: [
        const PageHeading(
          title: 'Bus routes',
          subtitle: 'Know your bus before you go.',
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
        const SectionHead(title: 'Available services', tag: 'LIVE DATA'),
        for (final r in matches)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: RouteCard(
              route: r,
              open: _openId == r.id,
              onTap: () =>
                  setState(() => _openId = _openId == r.id ? null : r.id),
            ),
          ),
        if (matches.isEmpty)
          const Padding(
            padding: EdgeInsets.all(AppSizes.gap),
            child: Text(
              'No routes match that search.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textDim, fontSize: 12.5),
            ),
          ),
      ],
    );
  }
}

/// Pressable route card (web: .route-card--pressable). The whole card is the
/// button: tap to expand the schedule pill and the stop timeline.
class RouteCard extends StatelessWidget {
  final BusRoute route;
  final bool open;
  final VoidCallback onTap;
  const RouteCard({
    super.key,
    required this.route,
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
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: color, width: 2),
                        ),
                        child: Icon(
                          Icons.directions_bus_outlined,
                          size: 20,
                          color: color,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              busLabel(r),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                            // Feeders get a RapidKL tag so the two service
                            // families read apart.
                            if (feeder) ...[
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.accentLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'RapidKL · daily',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      AnimatedRotation(
                        turns: open ? 0.25 : 0,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        child: const Icon(
                          Icons.chevron_right_rounded,
                          size: 26,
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
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.accentLight,
            borderRadius: BorderRadius.circular(AppSizes.radiusSm),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 16,
                color: AppColors.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Every ${route.headwayMin} min · '
                  '${route.firstBus} – ${route.lastBus}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent,
                  ),
                ),
              ),
            ],
          ),
        ),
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
