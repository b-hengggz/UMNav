// About tab (was Settings; saved trips moved to the Plan home). App info,
// plus the hidden demo clock: tap the version row 5 times to show it.

import 'package:material_ui/material_ui.dart';
import '../../data/stop_labels.dart';
import '../../data/stops.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets.dart';

class SettingsScreen extends StatefulWidget {
  final AppState state;
  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _taps = 0;

  AppState get st => widget.state;

  void _versionTapped() {
    if (st.demoMode) return;
    if (++_taps >= 5) {
      _taps = 0;
      st.setDemoMode(true);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Demo clock turned on')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSizes.gap, AppSizes.gap, AppSizes.gap, 32),
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6, bottom: 14),
            child: Text('About',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy)),
          ),
          AppCard(
            child: Column(
              children: [
                const Row(children: [
                  BumLogo(size: 48),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Bum',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy)),
                        Text('The quickest way around UM, by bus or on foot.',
                            style: TextStyle(
                                fontSize: 13.5, color: AppColors.textDim)),
                      ],
                    ),
                  ),
                ]),
                const Divider(height: 24, color: AppColors.border),
                const _Row(
                    icon: Icons.directions_bus_outlined,
                    title: 'Bus times',
                    subtitle:
                        'From the UM shuttle timetable and RapidKL feeders. '
                        'Not live tracking.'),
                const _Row(
                    icon: Icons.school_outlined,
                    title: 'Made for',
                    subtitle: 'Universiti Malaya students'),
                InkWell(
                  onTap: _versionTapped,
                  child: const _Row(
                      icon: Icons.info_outline,
                      title: 'Version',
                      subtitle: '1.1.0'),
                ),
              ],
            ),
          ),
          const SectionHead(title: 'Home college'),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: DropdownButtonFormField<String?>(
              initialValue: st.homeId,
              isExpanded: true,
              decoration: const InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                prefixIcon: Icon(Icons.home_outlined, color: AppColors.accent),
              ),
              items: [
                const DropdownMenuItem<String?>(
                    value: null, child: Text('None')),
                for (final s in stops.values)
                  if (s.type == StopType.college)
                    DropdownMenuItem<String?>(
                        value: s.id,
                        child: Text(stopLabel(s.id),
                            overflow: TextOverflow.ellipsis)),
              ],
              onChanged: st.setHome,
            ),
          ),
          if (st.demoMode) ...[
            SectionHead(
              title: 'Demo clock',
              action: TextButton(
                  onPressed: () => st.setDemoMode(false),
                  child: const Text('Turn off')),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                  'Plans trips as if it were this time, to show weekday, '
                  'lunch-break and weekend service.',
                  style: TextStyle(fontSize: 13, color: AppColors.textDim)),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in demoPresets())
                  ChoiceChip(
                    label: Text(p.label),
                    selected: p.label == st.demo.label,
                    onSelected: (_) => st.setDemo(p),
                    selectedColor: AppColors.accentLight,
                    labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: p.label == st.demo.label
                            ? AppColors.accent
                            : AppColors.textDim),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _Row({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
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
                          fontSize: 13, color: AppColors.textDim)),
                ],
              ),
            ),
          ],
        ),
      );
}
