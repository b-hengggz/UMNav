// Faint photo of Dewan Tunku Canselor (DTC) used as a page backdrop.
// assets/logo/dtc_backdrop.png is B's photo, pre-tinted to UM blue with the
// sky and pavement faded out, so it only needs an opacity here. Purely
// decorative: excluded from semantics and hit-testing.

import 'package:material_ui/material_ui.dart';

class LandmarkBackdrop extends StatelessWidget {
  final Widget child;
  final double opacity;
  final double bottomInset;
  const LandmarkBackdrop(
      {super.key,
      required this.child,
      this.opacity = 0.16,
      this.bottomInset = 0});

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: bottomInset,
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: Opacity(
                  opacity: opacity,
                  child: Image.asset('assets/logo/dtc_backdrop.png',
                      fit: BoxFit.fitWidth),
                ),
              ),
            ),
          ),
          child,
        ],
      );
}
