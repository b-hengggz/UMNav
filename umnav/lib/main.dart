// UMNav — Flutter port of the UM Campus Bus Route Planner.
// Search → Results → Timeline flow with a demo time simulator (pitch-critical).

import 'package:material_ui/material_ui.dart';
import 'data/routes.dart';
import 'engine/planner.dart';
import 'state/app_state.dart';
import 'ui/results_screen.dart';
import 'ui/search_screen.dart';
import 'ui/timeline_screen.dart';

void main() => runApp(const UmNavApp());

class UmNavApp extends StatelessWidget {
  const UmNavApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UM Nav',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF003d7c)),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _state = AppState();
  int _screen = 0; // 0 search, 1 results, 2 timeline
  Journey? _selected;

  void _openResults() {
    setState(() {
      _state.search();
      _screen = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_screen == 2 ? 'Timeline' : 'UM Nav'),
        leading: _screen > 0
            ? BackButton(onPressed: () => setState(() => _screen = 0))
            : null,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: switch (_screen) {
          0 => SearchScreen(key: const ValueKey('search'), state: _state, onSearch: _openResults),
          1 => ResultsScreen(
              key: const ValueKey('results'),
              state: _state,
              onSelect: (j) => setState(() {
                _selected = j;
                _screen = 2;
              })),
          _ => TimelineScreen(key: const ValueKey('timeline'), journey: _selected!),
        },
      ),
    );
  }
}

// Route badge used across screens; color always from data (contract §3).
Widget routeBadge(BuildContext context, String routeId) {
  final route =
      [...shuttleRoutes, ...feederRoutes].where((r) => r.id == routeId).firstOrNull;
  final color = route == null
      ? Theme.of(context).colorScheme.primary
      : Color(int.parse(route.color.substring(1), radix: 16) | 0xFF000000);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(routeId,
        style: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
  );
}

String clockOf(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
