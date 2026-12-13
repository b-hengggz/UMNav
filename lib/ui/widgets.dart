// Shared building blocks that mirror the web UI's CSS components
// (.btn, .card, .page-title, .section-head, route badges, bus logo).

import 'package:material_ui/material_ui.dart';
import '../data/routes.dart';
import 'theme.dart';

/// The Bum logo: the campus bus bursting out of a UM-blue tile
/// (assets/logo/bum_logo.png, same art as the launcher icon).
class BumLogo extends StatelessWidget {
  final double size;
  const BumLogo({super.key, this.size = 84});

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/logo/bum_logo.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        semanticLabel: 'Bum logo',
        errorBuilder: (_, _, _) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.accent,
            borderRadius: BorderRadius.circular(size * 0.29),
          ),
          child: Icon(Icons.directions_bus_outlined,
              color: Colors.white, size: size * 0.45),
        ),
      );
}

/// Full-width blue button (.btn--primary).
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const PrimaryButton({super.key, required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.accent,
            disabledBackgroundColor: AppColors.disabled,
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radius)),
            textStyle:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          child: Text(label),
        ),
      );
}

/// Text-only blue button (.btn--ghost).
class GhostButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const GhostButton({super.key, required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.accent,
            padding: const EdgeInsets.all(10),
            textStyle:
                const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          child: Text(label),
        ),
      );
}

/// White rounded card with the soft shadow (.card).
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const AppCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(AppSizes.gap)});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: cardDecoration(),
        child: child,
      );
}

/// Page title + subtitle (.page-title / .page-subtitle).
class PageHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  const PageHeading({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: AppSizes.gap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy)),
            const SizedBox(height: 2),
            Text(subtitle,
                style: const TextStyle(fontSize: 15, color: AppColors.textDim)),
          ],
        ),
      );
}

/// Section title with an optional pill tag (.section-head).
class SectionHead extends StatelessWidget {
  final String title;
  final String? tag;
  final Widget? action;
  const SectionHead({super.key, required this.title, this.tag, this.action});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDim)),
            ),
            if (tag != null) Pill(text: tag!),
            if (action != null)
              SizedBox(height: 28, child: action),
          ],
        ),
      );
}

/// Small uppercase tag on a light-blue pill (.section-tag).
class Pill extends StatelessWidget {
  final String text;
  const Pill({super.key, required this.text});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.accentLight,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
                color: AppColors.accent)),
      );
}

/// Small uppercase grey label (.field__label, .search-row__label).
class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(),
      style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.9,
          color: AppColors.textDim));
}

/// Coloured route badge (.journey-leg__badge). Colour comes from the data.
/// RapidKL feeders get a thin outline ring to stand apart. The text never
/// wraps ("T789" stays on one line) and the marker column is sized to fit.
class RouteBadge extends StatelessWidget {
  final String routeId;
  const RouteBadge(this.routeId, {super.key});

  @override
  Widget build(BuildContext context) {
    final route = findRoute(routeId);
    final color = route == null ? AppColors.accent : hexColor(route.color);
    final feeder = feederRoutes.any((r) => r.id == routeId);
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(routeId,
          maxLines: 1,
          textAlign: TextAlign.center,
          style: TextStyle(
              color: inkOn(color),
              fontWeight: FontWeight.w800,
              fontSize: 12,
              height: 1.1)),
    );
    if (!feeder) return badge;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.accent, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: badge,
    );
  }
}

BusRoute? findRoute(String id) =>
    [...shuttleRoutes, ...feederRoutes].where((r) => r.id == id).firstOrNull;

/// Amber note box: service notices ("UM shuttles do not run on weekends")
/// and long-wait warnings.
class NoticeBox extends StatelessWidget {
  final IconData icon;
  final String text;
  const NoticeBox({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.warnBg,
          borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppColors.warnText),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                      color: AppColors.warnText)),
            ),
          ],
        ),
      );
}
