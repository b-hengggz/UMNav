// Page 1 — Get started (web: #page-onboarding).

import 'package:material_ui/material_ui.dart';
import '../theme.dart';
import '../widgets.dart';

class OnboardingScreen extends StatelessWidget {
  final VoidCallback onGetStarted;
  final VoidCallback onSignIn;
  const OnboardingScreen(
      {super.key, required this.onGetStarted, required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    // Fills the screen like the web's min-height:100dvh column, but scrolls
    // instead of overflowing on short screens.
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(child: _content(context)),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSizes.gap,
          MediaQuery.sizeOf(context).height * 0.1, AppSizes.gap, AppSizes.gap * 2),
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
          const Spacer(),
          const SizedBox(height: 32),
          const _Bullet(Icons.timer_outlined, 'Ranked journeys with live ETAs'),
          const SizedBox(height: 12),
          const _Bullet(Icons.sync_alt, 'Direct or one transfer via UM Central'),
          const SizedBox(height: 12),
          const _Bullet(
              Icons.directions_bus_outlined, 'Weekend & break RapidKL fallback'),
          const SizedBox(height: 32),
          const Spacer(),
          PrimaryButton(label: 'Get started', onPressed: onGetStarted),
          const SizedBox(height: 4),
          GhostButton(
              label: 'Already have an account? Sign in', onPressed: onSignIn),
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
