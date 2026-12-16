// First-launch screen: what Bum does in three lines, an optional home
// college (it prefills "From" next time), and one "Start planning" button.
// Replaces the swipe-to-enter lock screen that showed on every launch.

import 'package:material_ui/material_ui.dart';
import '../../data/stop_labels.dart';
import '../../data/stops.dart';
import '../theme.dart';
import '../widgets.dart';

class OnboardingScreen extends StatefulWidget {
  /// Called with the picked home college's stop id, or null.
  final ValueChanged<String?> onDone;
  const OnboardingScreen({super.key, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  String? _home;

  static final _colleges = [
    for (final s in stops.values)
      if (s.type == StopType.college) s.id,
  ];

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ColoredBox(
      color: AppColors.bg,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SizedBox(
                  height: (box.maxHeight - 205 - bottom)
                      .clamp(480.0 + top, double.infinity),
                  child: _Hero(topInset: top),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 24, 20, 24 + bottom),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Where do you usually start from?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy)),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: _home,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          prefixIcon:
                              Icon(Icons.home_outlined, color: AppColors.accent),
                          hintText: 'Pick your college (optional)',
                        ),
                        items: [
                          for (final id in _colleges)
                            DropdownMenuItem(
                                value: id,
                                child: Text(stopLabel(id),
                                    overflow: TextOverflow.ellipsis)),
                        ],
                        onChanged: (v) => setState(() => _home = v),
                      ),
                      const SizedBox(height: 14),
                      PrimaryButton(
                        label: 'Start planning',
                        onPressed: () => widget.onDone(_home),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final double topInset;
  const _Hero({required this.topInset});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: AppColors.navy,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // DTC photo, shown properly here instead of faded behind tabs.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ExcludeSemantics(
                child: Opacity(
                  opacity: 0.22,
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                        Colors.white, BlendMode.srcATop),
                    child: Image.asset('assets/logo/dtc_backdrop.png',
                        fit: BoxFit.fitWidth),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(28, topInset + 24, 28, 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const BumLogo(size: 92),
                  const SizedBox(height: 14),
                  const Text('Bum',
                      style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                  const SizedBox(height: 6),
                  const Text('The quickest way around UM,\nby bus or on foot.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 17, height: 1.4, color: Color(0xE6FFFFFF))),
                  const SizedBox(height: 32),
                  for (final (icon, text) in const [
                    (Icons.near_me_outlined,
                        'See the fastest trip anywhere on campus'),
                    (Icons.schedule_rounded, 'Know when the next bus leaves'),
                    (Icons.star_outline_rounded,
                        'Save the trips you take every day'),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(children: [
                        Icon(icon, color: AppColors.accent2, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(text,
                              style: const TextStyle(
                                  fontSize: 15, color: Colors.white)),
                        ),
                      ]),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
}
