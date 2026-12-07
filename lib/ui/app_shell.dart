// Signed-in app frame (web: #app): brand header, the three swipeable
// tabs, bottom navigation. The demo time selector lives inline on the
// Plan screen (no more floating pill).

import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import 'screens/plan_screen.dart';
import 'screens/routes_screen.dart';
import 'screens/settings_screen.dart';
import 'landmark_backdrop.dart';
import 'theme.dart';
import 'widgets.dart';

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

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goTab(int i) {
    setState(() => _tab = i);
    _pageController.animateToPage(i,
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _Header(),
        Expanded(
          // Faint DTC photo behind all three tabs.
          child: LandmarkBackdrop(
          // Instagram-style horizontal swipe between the three tabs. The
          // gesture is damped via onPageWillChange below so a short stray
          // drag does not flip pages.
          child: PageView(
            controller: _pageController,
            physics: const _DampedPageScrollPhysics(),
            onPageChanged: (i) => setState(() => _tab = i),
            children: [
              PlanScreen(state: st),
              const RoutesScreen(),
              SettingsScreen(
                state: st,
                onOpenTrip: (p) => _goTab(0),
              ),
            ],
          ),
          ),
        ),
        _BottomNav(index: _tab, onTap: _goTab),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Container(
        // UM navy brand bar with a thin gold rule underneath.
        decoration: const BoxDecoration(
          color: AppColors.navy,
          border: Border(
              bottom: BorderSide(color: AppColors.accent2, width: 3)),
        ),
        padding: EdgeInsets.fromLTRB(AppSizes.gap,
            MediaQuery.paddingOf(context).top + 14, AppSizes.gap, 14),
        child: Row(
          children: [
            const BumLogo(size: 38),
            const SizedBox(width: 8),
            const Text('Bum',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: Colors.white)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.accent2,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text('UM students',
                  style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
}

class _BottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _BottomNav({required this.index, required this.onTap});

  static const _items = [
    (Icons.home_outlined, 'Plan trip'),
    (Icons.directions_bus_outlined, 'Bus routes'),
    (Icons.settings_outlined, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        padding: EdgeInsets.fromLTRB(
            6, 8, 6, 8 + MediaQuery.paddingOf(context).bottom),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: _NavButton(
                  icon: _items[i].$1,
                  label: _items[i].$2,
                  selected: i == index,
                  onTap: () => onTap(i),
                ),
              ),
          ],
        ),
      );
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _NavButton(
      {required this.icon,
      required this.label,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.accent : AppColors.accentLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon,
                      size: 18,
                      color: selected ? Colors.white : AppColors.accent),
                ),
                const SizedBox(height: 3),
                Text(label,
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? AppColors.navy : AppColors.textDim)),
              ],
            ),
          ),
        ),
      );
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
