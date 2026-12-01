// Page 4 — Bus routes (web: #page-routes): search box, "Available services"
// with a LIVE DATA tag, and one card per route with an expandable stop list.

import 'package:material_ui/material_ui.dart';
import '../../data/routes.dart';
import '../../data/stops.dart';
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

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final all = [...shuttleRoutes, ...feederRoutes];
    final matches = all.where((r) {
      if (q.isEmpty) return true;
      final hay = '${r.id} ${r.name} ${busLabel(r)} '
              '${r.stops.map((id) => stops[id]?.name ?? id).join(' ')}'
          .toLowerCase();
      return hay.contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSizes.gap, AppSizes.gap, AppSizes.gap, 96),
      children: [
        const PageHeading(
            title: 'Bus routes', subtitle: 'Know your bus before you go.'),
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
            child: _RouteCard(route: r),
          ),
        if (matches.isEmpty)
          const Padding(
            padding: EdgeInsets.all(AppSizes.gap),
            child: Text('No routes match that search.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textDim, fontSize: 12.5)),
          ),
      ],
    );
  }
}

class _RouteCard extends StatefulWidget {
  final BusRoute route;
  const _RouteCard({required this.route});

  @override
  State<_RouteCard> createState() => _RouteCardState();
}

class _RouteCardState extends State<_RouteCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.route;
    final color = hexColor(r.color);
    final feeder = feederRoutes.contains(r);
    final names = r.stops.map((id) => stops[id]?.name ?? id).toList();

    return AppCard(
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
                child: Icon(Icons.directions_bus_outlined,
                    size: 20, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(busLabel(r),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy)),
                    Text(
                        feeder
                            ? 'RapidKL feeder · daily'
                            : 'UM shuttle · Mon–Fri',
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textDim)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(names.join(' → '),
              style: const TextStyle(fontSize: 13.5, color: AppColors.textDim)),
          TextButton(
            onPressed: () => setState(() => _open = !_open),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.accent,
              padding: const EdgeInsets.only(top: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle:
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
            child: Text(_open ? 'Hide stops' : 'View stops'),
          ),
          if (_open) ...[
            const SizedBox(height: 8),
            Text(
                'Every ${r.headwayMin} min · ${r.firstBus}–${r.lastBus}'
                '${r.loop ? ' · loop' : ''}',
                style:
                    const TextStyle(fontSize: 12.5, color: AppColors.textDim)),
            const SizedBox(height: 6),
            for (var i = 0; i < names.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('${i + 1}. ${names[i]}',
                    style: const TextStyle(
                        fontSize: 13.5, color: AppColors.textDim)),
              ),
          ],
        ],
      ),
    );
  }
}
