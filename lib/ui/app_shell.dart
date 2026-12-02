// Signed-in app frame (web: #app): brand header, service-notice banner,
// the three tabs, bottom navigation and the demo time-simulator pill.

import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import 'screens/plan_screen.dart';
import 'screens/routes_screen.dart';
import 'screens/saved_screen.dart';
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

  AppState get st => widget.state;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _Header(),
        if (_tab == 0 && st.banner != null) _Banner(text: st.banner!),
        Expanded(
          child: Stack(
            children: [
              IndexedStack(
                index: _tab,
                children: [
                  PlanScreen(state: st),
                  const RoutesScreen(),
                  SavedScreen(
                    state: st,
                    onOpen: (p) {
                      st.usePair(p);
                      setState(() => _tab = 0);
                    },
                  ),
                ],
              ),
              Positioned(right: 12, bottom: 12, child: _TimePill(state: st)),
            ],
          ),
        ),
        _BottomNav(index: _tab, onTap: (i) => setState(() => _tab = i)),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.card,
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
                    color: AppColors.navy)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text('UM students',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
}

/// Amber service-notice banner (web: .banner). Text comes from the engine.
class _Banner extends StatelessWidget {
  final String text;
  const _Banner({required this.text});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(AppSizes.gap, AppSizes.gap, AppSizes.gap, 0),
        decoration: BoxDecoration(
          color: AppColors.bannerBg,
          borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: AppColors.bannerEdge),
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Text(text,
                      style: const TextStyle(
                          color: AppColors.bannerText, fontSize: 14.5)),
                ),
              ),
            ],
          ),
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
    (Icons.bookmark_border, 'Saved'),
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
              _NavButton(
                icon: _items[i].$1,
                label: _items[i].$2,
                selected: i == index,
                onTap: () => onTap(i),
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

/// Demo time simulator (pitch-critical): overrides the planner's clock so
/// judges can see live routing, the lunch break and the weekend fallback.
class _TimePill extends StatelessWidget {
  final AppState state;
  const _TimePill({required this.state});

  @override
  Widget build(BuildContext context) {
    final presets = demoPresets();
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
      decoration: BoxDecoration(
        color: const Color(0xF2FFFFFF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1F12315C), blurRadius: 14, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Time',
              style: TextStyle(fontSize: 12.5, color: AppColors.textDim)),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: AppColors.accentLight,
              borderRadius: BorderRadius.circular(999),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: state.demo.label,
                isDense: true,
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                iconEnabledColor: AppColors.accent,
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accent),
                items: [
                  for (final p in presets)
                    DropdownMenuItem(value: p.label, child: Text(p.label)),
                ],
                onChanged: (label) => state
                    .setDemo(presets.firstWhere((p) => p.label == label)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
