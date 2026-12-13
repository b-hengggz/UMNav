// Bottom tab bar with a "liquid" hump: the white bar rises into a soft
// bulge under the selected tab and lifts its icon, which fills gold. On a
// tab change the hump stretches flat as it slides, then springs back up
// with a small wobble.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'theme.dart';

class LiquidNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  const LiquidNavItem(this.icon, this.selectedIcon, this.label);
}

class LiquidNavBar extends StatefulWidget {
  final int index;
  final List<LiquidNavItem> items;
  final ValueChanged<int> onTap;
  const LiquidNavBar(
      {super.key,
      required this.index,
      required this.items,
      required this.onTap});

  /// Height of the hump above the bar's flat top edge.
  static const humpHeight = 18.0;
  static const barHeight = 62.0;

  @override
  State<LiquidNavBar> createState() => _LiquidNavBarState();
}

class _LiquidNavBarState extends State<LiquidNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
    value: 1,
  )..addListener(() => setState(() {}));
  late int _from = widget.index;
  late int _to = widget.index;

  @override
  void didUpdateWidget(LiquidNavBar old) {
    super.didUpdateWidget(old);
    if (widget.index != _to) {
      // Start the slide from wherever the hump is now.
      _from = _to;
      _to = widget.index;
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  /// Damped spring 0 → 1 with a little overshoot.
  static double _spring(double t) =>
      1 - math.exp(-6 * t) * math.cos(9 * t);

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final t = reduceMotion ? 1.0 : _ctrl.value;
    final moving = _from == _to ? 0.0 : math.sin(math.pi * math.min(1, t * 1.4));
    final p = _from == _to ? 1.0 : _spring(math.min(1, t * 1.6));
    final pos = _from + (_to - _from) * p; // in tab units
    final selected = (math.min(1.0, t * 1.6) < 0.5) ? _from : _to;
    final bottom = MediaQuery.paddingOf(context).bottom;
    const hump = LiquidNavBar.humpHeight;

    return LayoutBuilder(builder: (context, box) {
      final n = widget.items.length;
      final slot = box.maxWidth / n;
      final cx = slot * (pos + 0.5);
      final dist = (_to - _from).abs().toDouble();
      final w = slot * 0.95 + slot * 0.55 * moving * math.min(dist, 1.4);
      final h = hump - 7 * moving;

      return SizedBox(
        height: hump + LiquidNavBar.barHeight + bottom,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _HumpPainter(cx: cx, width: w, height: h, top: hump),
              ),
            ),
            for (var i = 0; i < n; i++)
              Positioned(
                left: slot * i,
                width: slot,
                top: hump,
                height: LiquidNavBar.barHeight,
                child: _Tab(
                  item: widget.items[i],
                  selected: i == selected,
                  // How much of the hump sits under this tab (0..1).
                  lift: h *
                      math.max(0, 1 - (cx - slot * (i + 0.5)).abs() / (w / 2)),
                  onTap: () => widget.onTap(i),
                ),
              ),
          ],
        ),
      );
    });
  }
}

class _Tab extends StatelessWidget {
  final LiquidNavItem item;
  final bool selected;
  final double lift;
  final VoidCallback onTap;
  const _Tab(
      {required this.item,
      required this.selected,
      required this.lift,
      required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        label: item.label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 40,
          highlightColor: Colors.transparent,
          splashColor: AppColors.accentLight,
          child: Transform.translate(
            offset: Offset(0, -lift - 2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: selected ? 1.15 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(selected ? item.selectedIcon : item.icon,
                      size: 24,
                      color: selected ? AppColors.gold : AppColors.textDim),
                ),
                const SizedBox(height: 4),
                Text(item.label,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w500,
                        color: selected ? AppColors.navy : AppColors.textDim)),
              ],
            ),
          ),
        ),
      );
}

/// The white bar with a smooth hump centred at [cx].
class _HumpPainter extends CustomPainter {
  final double cx, width, height, top;
  _HumpPainter(
      {required this.cx,
      required this.width,
      required this.height,
      required this.top});

  @override
  void paint(Canvas canvas, Size size) {
    final l = cx - width / 2, r = cx + width / 2, peak = top - height;
    final path = Path()
      ..moveTo(0, top)
      ..lineTo(l, top)
      ..cubicTo(l + width * 0.22, top, cx - width * 0.24, peak, cx, peak)
      ..cubicTo(cx + width * 0.24, peak, r - width * 0.22, top, r, top)
      ..lineTo(size.width, top)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawShadow(path, const Color(0x5512315C), 4, false);
    canvas.drawPath(path, Paint()..color = AppColors.card);
  }

  @override
  bool shouldRepaint(_HumpPainter old) =>
      old.cx != cx || old.width != width || old.height != height;
}
