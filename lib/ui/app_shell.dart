// App frame after the first-launch screen: the three swipeable tabs (Plan,
// Buses, About) over the liquid-hump bottom bar. No brand header bar: each
// tab carries its own title.

import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import 'liquid_nav_bar.dart';
import 'screens/plan_screen.dart';
import 'screens/routes_screen.dart';
import 'screens/settings_screen.dart';

class AppShell extends StatefulWidget {
  final AppState state;
  const AppShell({super.key, required this.state});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tab = 0;
  late final PageController _pageController =
      PageController(initialPage: _tab, keepPage: true);

  AppState get st => widget.state;

  static const _items = [
    LiquidNavItem(Icons.near_me_outlined, Icons.near_me, 'Plan'),
    LiquidNavItem(
        Icons.directions_bus_outlined, Icons.directions_bus, 'Buses'),
    LiquidNavItem(Icons.info_outline, Icons.info, 'About'),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goTab(int i) {
    setState(() => _tab = i);
    _pageController.animateToPage(i,
        duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SafeArea(
            bottom: false,
            // Instagram-style horizontal swipe between the three tabs. The
            // gesture is damped so a short stray drag does not flip pages.
            child: PageView(
              controller: _pageController,
              physics: const _DampedPageScrollPhysics(),
              onPageChanged: (i) => setState(() => _tab = i),
              children: [
                PlanScreen(state: st),
                RoutesScreen(state: st),
                SettingsScreen(state: st),
              ],
            ),
          ),
        ),
        LiquidNavBar(index: _tab, items: _items, onTap: _goTab),
      ],
    );
  }
}

/// Instagram-style swipe, damped: the drag must cover ~45% of the screen
/// width before the page flips (default is ~25%), so stray touches and
/// horizontal list scrolls don't switch tabs accidentally.
class _DampedPageScrollPhysics extends PageScrollPhysics {
  const _DampedPageScrollPhysics({super.parent});

  @override
  _DampedPageScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _DampedPageScrollPhysics(parent: buildParent(ancestor));

  @override
  double get dragStartDistanceMotionThreshold => 18.0; // px of intent

  @override
  SpringDescription get spring => SpringDescription.withDampingRatio(
        mass: 0.5,
        stiffness: 120,
        ratio: 1.1,
      );
}
