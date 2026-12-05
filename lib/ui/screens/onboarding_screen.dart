// Page 1 — onboarding with an iPhone-alarm-style "swipe to enter" slider.
// After the swipe completes, a brief logo splash plays, then the app opens.

import 'package:material_ui/material_ui.dart';
import '../theme.dart';
import '../widgets.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onEnter;
  const OnboardingScreen({super.key, required this.onEnter});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _splash = false;

  void _onUnlocked() {
    // hold the logo splash briefly, then hand over to the app. Driven by
    // the frame clock so widget tests can pump through it.
    setState(() => _splash = true);
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted) widget.onEnter();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: _splash ? const _Splash() : _content(),
    );
  }

  Widget _content() {
    // Fills the screen like the web's min-height:100dvh column, but scrolls
    // instead of overflowing on short screens. (No IntrinsicHeight: the
    // slider's LayoutBuilder cannot feed intrinsic dimensions.)
    return LayoutBuilder(
      key: const ValueKey('onboarding'),
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
                AppSizes.gap,
                MediaQuery.sizeOf(context).height * 0.1,
                AppSizes.gap,
                AppSizes.gap * 2),
            child: Column(
              children: [
                const BumLogo(),
                const SizedBox(height: 14),
                const Text('Bum',
                    style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy)),
                const SizedBox(height: 6),
                const Text('Find the shortest way around campus.',
                    style: TextStyle(color: AppColors.textDim, fontSize: 15)),
                const SizedBox(height: 32),
                const _Bullet(
                    Icons.timer_outlined, 'Ranked journeys with live ETAs'),
                const SizedBox(height: 12),
                const _Bullet(
                    Icons.sync_alt, 'Direct or one transfer via UM Central'),
                const SizedBox(height: 12),
                const _Bullet(
                    Icons.directions_bus_outlined, 'Weekend & break RapidKL fallback'),
                const SizedBox(height: 32),
                SwipeToEnter(onUnlocked: _onUnlocked),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// iPhone-alarm-style slider: drag the thumb right past the threshold and
/// release to unlock; release early and the thumb springs back.
class SwipeToEnter extends StatefulWidget {
  final VoidCallback onUnlocked;
  const SwipeToEnter({super.key, required this.onUnlocked});

  @override
  State<SwipeToEnter> createState() => _SwipeToEnterState();
}

class _SwipeToEnterState extends State<SwipeToEnter> {
  double _dragDx = 0;

  void _onDrag(DragUpdateDetails d, double maxDrag) {
    setState(() {
      _dragDx = (_dragDx + d.delta.dx).clamp(0.0, maxDrag);
    });
  }

  void _onRelease(double maxDrag) {
    if (_dragDx >= maxDrag * 0.85) {
      widget.onUnlocked();
    } else {
      // spring back: animate the thumb home over ~300ms
      final from = _dragDx;
      final start = DateTime.now();
      const dur = 300;
      void tick() {
        if (!mounted) return;
        final t = (DateTime.now().difference(start).inMilliseconds / dur)
            .clamp(0.0, 1.0);
        final eased = 1 - (1 - t) * (1 - t); // ease-out
        setState(() => _dragDx = from * (1 - eased));
        if (t < 1) {
          Future.delayed(const Duration(milliseconds: 16), tick);
        } else {
          setState(() => _dragDx = 0);
        }
      }

      tick();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final trackWidth = box.maxWidth;
        const thumbSize = 52.0;
        final maxDrag = trackWidth - thumbSize - 8; // 4px inset each side
        final progress = (_dragDx / maxDrag).clamp(0.0, 1.0);

        return Container(
          height: 60,
          decoration: BoxDecoration(
            color: AppColors.accentLight,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: AppColors.border),
          ),
          child: Stack(
            children: [
              if (progress > 0.02)
                Positioned(
                  left: 4,
                  top: 4,
                  bottom: 4,
                  width: _dragDx + thumbSize,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                ),
              Positioned(
                left: 4,
                top: 4,
                right: 20,
                child: Center(
                  child: AnimatedOpacity(
                    opacity: (1 - progress * 1.4).clamp(0.0, 1.0),
                    duration: const Duration(milliseconds: 120),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chevron_right,
                            size: 18, color: AppColors.textDim),
                        Text('Swipe to enter',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDim)),
                        Icon(Icons.chevron_right,
                            size: 18, color: AppColors.textDim),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 4 + _dragDx,
                top: 4,
                child: GestureDetector(
                  onHorizontalDragUpdate: (d) => _onDrag(d, maxDrag),
                  onHorizontalDragEnd: (_) => _onRelease(maxDrag),
                  child: Container(
                    width: thumbSize,
                    height: thumbSize,
                    decoration: BoxDecoration(
                      color: progress > 0
                          ? Colors.white
                          : AppColors.accent,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x3312315C),
                            blurRadius: 6,
                            offset: Offset(0, 2)),
                      ],
                    ),
                    child: Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 20,
                      color: progress > 0
                          ? AppColors.accent
                          : Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Logo splash shown for a beat after the swipe unlocks.
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('splash'),
      color: AppColors.bg,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BumLogo(size: 84),
          const SizedBox(height: 18),
          const Text('Bum',
              style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy)),
          const SizedBox(height: 8),
          const Text('Find the shortest way around campus.',
              style: TextStyle(color: AppColors.textDim, fontSize: 14)),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Bullet(this.icon, this.text);

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                  color: AppColors.accentLight, shape: BoxShape.circle),
              child: Icon(icon, size: 18, color: AppColors.accent),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Text(text,
                    style:
                        const TextStyle(fontSize: 15, color: AppColors.navy))),
          ],
        ),
      );
}
