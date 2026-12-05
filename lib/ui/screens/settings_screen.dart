// Settings tab (replaces the standalone Saved page): saved trips plus
// the usual app settings — theme, units, about. Tapping a saved trip
// re-plans it on the Plan trip tab.

import 'package:material_ui/material_ui.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets.dart';

class SettingsScreen extends StatelessWidget {
  final AppState state;
  final ValueChanged<TripPair> onOpenTrip;
  const SettingsScreen(
      {super.key, required this.state, required this.onOpenTrip});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSizes.gap, AppSizes.gap, AppSizes.gap, 96),
      children: [
        const PageHeading(
            title: 'Settings', subtitle: 'Your trips and app preferences.'),
        _SectionLabel('Saved trips'),
        if (state.saved.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSizes.gap),
            child: Text('Nothing saved yet — plan a trip and tap ⭐ to save it.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textDim, fontSize: 12.5)),
          ),
        for (final p in state.saved)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GestureDetector(
              onTap: () {
                state.usePair(p);
                onOpenTrip(p);
              },
              child: AppCard(
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.accentLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.place_outlined,
                          size: 20, color: AppColors.accent),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(p.label,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy)),
                    ),
                    IconButton(
                      tooltip: 'Remove',
                      onPressed: () => state.toggleSaved(p),
                      icon: const Icon(Icons.close,
                          size: 18, color: AppColors.textDim),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSizes.gap),
        _SectionLabel('Appearance'),
        AppCard(
          child: Material(
            color: Colors.transparent,
            child: SwitchListTile(
              value: state.darkMode,
              onChanged: state.setDarkMode,
              title: const Text('Dark theme',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy)),
              subtitle: const Text('Easier on the eyes at night',
                  style:
                      TextStyle(fontSize: 12.5, color: AppColors.textDim)),
              secondary: Icon(
                  state.darkMode
                      ? Icons.dark_mode_outlined
                      : Icons.light_mode_outlined,
                  color: AppColors.accent),
              dense: true,
            ),
          ),
        ),
        const SizedBox(height: AppSizes.gap),
        _SectionLabel('About'),
        AppCard(
          child: Column(
            children: const [
              _SettingRow(
                  icon: Icons.info_outline,
                  title: 'Bum',
                  subtitle: 'UM campus bus route planner · v0.1'),
              _SettingRow(
                  icon: Icons.directions_bus_outlined,
                  title: 'Data',
                  subtitle: 'UM shuttle infoboard + RapidKL feeders'),
              _SettingRow(
                  icon: Icons.school_outlined,
                  title: 'For',
                  subtitle: 'Universiti Malaya students'),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: AppColors.textDim)),
      );
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _SettingRow(
      {required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy)),
                  const SizedBox(height: 1),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 12.5, color: AppColors.textDim)),
                ],
              ),
            ),
          ],
        ),
      );
}
