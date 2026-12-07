// Page 1 — onboarding with an iPhone-alarm-style "swipe to enter" slider.
// After the swipe completes, a brief logo splash plays, then the app opens.

import 'dart:math' as math;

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
                const SizedBox(height: 20),
                // bus orbits a globe — "goes around anywhere"
                const _BusOrbit(size: 150),
                // push the slider toward the bottom (a Spacer needs bounded
                // height, which a scroll column lacks)
                SizedBox(
                    height:
                        (box.maxHeight - 460).clamp(24.0, double.infinity)),
                // slider is a touch shorter than full width
                FractionallySizedBox(
                  widthFactor: 0.8,
                  alignment: Alignment.center,
                  child: SwipeToEnter(onUnlocked: _onUnlocked),
                ),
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
/// A globe with a bus orbiting it: the bus travels a tilted circular path,
/// scaling up in front and shrinking behind so it reads as circling in 3D.
class _BusOrbit extends StatefulWidget {
  final double size;
  const _BusOrbit({required this.size});

  @override
  State<_BusOrbit> createState() => _BusOrbitState();
}

class _BusOrbitState extends State<_BusOrbit>
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 7000),
  )..repeat();

  @override
  void dispose() {
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    const tilt = -0.25; // radians, orbits on a slight diagonal
    return SizedBox(
      width: s,
      height: s,
      child: AnimatedBuilder(
        animation: _orbit,
        builder: (context, _) {
          final a = _orbit.value * 2 * math.pi;
          // orbit position (cos, sin) around the center; y scaled to ellipse
          final x = math.cos(a) * (s / 2 - 26);
          final yRaw = math.sin(a) * (s / 2 - 26) * 0.45;
          // rotate the whole orbit by the tilt
          final y = yRaw * math.cos(tilt) + x * math.sin(tilt) * 0.6;
          // in front (lower half) the bus is big; behind (upper half) small
          final inFront = math.sin(a) > 0;
          final scale = inFront ? 1.0 : 0.62;
          final bus = Transform.translate(
            offset: Offset(x, y),
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.center,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: Color(0x2912315C)
                            .withValues(alpha: inFront ? 0.35 : 0.0),
                        blurRadius: 8,
                        offset: const Offset(0, 3)),
                  ],
                ),
                child: Icon(Icons.directions_bus_filled_rounded,
                    size: 26, color: AppColors.accent),
              ),
            ),
          );
          // the bus passes BEHIND the globe: when it's on the far side its
          // midpoint overlaps the globe's horizontal center band — dim it
          // instead of re-stacking (one globe icon keeps finders simple).
          final behindGlobe = !inFront && y.abs() < s * 0.12;
          return Stack(
            alignment: Alignment.center,
            children: [
              // orbit path: a faint tilted ellipse ring
              Transform.rotate(
                angle: tilt * 0.5,
                child: Container(
                  width: s - 46,
                  height: (s - 46) * 0.45,
                  decoration: BoxDecoration(
                    border:
                        Border.all(color: AppColors.border, width: 1.5),
                    borderRadius: BorderRadius.circular((s - 46) * 0.45 / 2),
                  ),
                ),
              ),
              // globe (drawn once)
              Icon(Icons.public_rounded, size: s * 0.4, color: AppColors.accent),
              // bus: dimmed when passing behind the globe's center
              Opacity(
                opacity: behindGlobe ? 0.0 : 1.0,
                child: bus,
              ),
            ],
          );
        },
      ),
    );
  }
}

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

        // the thumb (and its bus) rise a touch while being dragged
        final lifted = progress > 0;
        final thumbTop = lifted ? -8.0 : 4.0;

        return SizedBox(
          // extra head-room above the track for the lifted bus
          height: 74,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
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
                        left: 4 + _dragDx,
                        top: 4,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: thumbSize,
                          height: thumbSize,
                          decoration: BoxDecoration(
                            color: progress > 0
                                ? Colors.white
                                : AppColors.accent,
                            borderRadius: BorderRadius.circular(26),
                            boxShadow: [
                              BoxShadow(
                                  color: const Color(0x3312315C)
                                      .withValues(alpha: lifted ? 0.5 : 0.2),
                                  blurRadius: lifted ? 10 : 6,
                                  offset: Offset(0, lifted ? 6 : 2)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // the bus rides above the thumb and follows it
              Positioned(
                left: 4 + _dragDx,
                width: thumbSize,
                top: thumbTop - 26,
                child: _RidingBus(moving: progress > 0.05),
              ),
              // drag surface: a tall invisible pad over the thumb column
              Positioned(
                left: 4 + _dragDx,
                top: thumbTop - 30,
                width: thumbSize,
                height: thumbSize + 36,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragUpdate: (d) => _onDrag(d, maxDrag),
                  onHorizontalDragEnd: (_) => _onRelease(maxDrag),
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The small bus that rides on top of the slider thumb. It gently bobs
/// while idle and bounces livelier while the thumb is moving.
class _RidingBus extends StatefulWidget {  final bool moving;
  const _RidingBus({required this.moving});

  @override
  State<_RidingBus> createState() => _RidingBusState();
}

class _RidingBusState extends State<_RidingBus>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: -1,
    upperBound: 1,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _bob,
        builder: (context, _) {
          // gentle ±2px idle bob; livelier ±4px while moving
          final amp = widget.moving ? 4.0 : 2.0;
          final dy = _bob.value * amp;
          // a hint of sideways rock, half the frequency of the bob
          final tilt = _bob.value * (widget.moving ? 0.06 : 0.02);
          return Transform.translate(
            offset: Offset(0, dy),
            child: Transform.rotate(
              angle: tilt,
              child: Icon(Icons.directions_bus_filled_rounded,
                  size: 30, color: AppColors.accent),
            ),
          );
        },
      ),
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
