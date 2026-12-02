// Page 5 — Saved (web: #page-saved). Trips starred on a journey card;
// tapping one re-plans it on the Plan trip tab.

import 'package:material_ui/material_ui.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets.dart';

class SavedScreen extends StatelessWidget {
  final AppState state;
  final ValueChanged<TripPair> onOpen;
  const SavedScreen({super.key, required this.state, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSizes.gap, AppSizes.gap, AppSizes.gap, 96),
      children: [
        const PageHeading(
            title: 'Saved', subtitle: 'Your places, one tap away.'),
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
              onTap: () => onOpen(p),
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
      ],
    );
  }
}
