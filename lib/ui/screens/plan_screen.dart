// Page 3 — Plan trip (web: #page-plan): search card with FROM/TO and swap,
// recent searches, then ranked journey cards once a search has run.

import 'package:material_ui/material_ui.dart';
import '../../state/app_state.dart';
import '../journey_card.dart';
import '../stop_field.dart';
import '../theme.dart';
import '../widgets.dart';

class PlanScreen extends StatefulWidget {
  final AppState state;
  const PlanScreen({super.key, required this.state});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  int _swapTurns = 0; // swap icon spins half a turn per tap
  bool _swapping = false; // rows are mid cross-slide

  /// Web swapStops(): both rows slide toward each other and fade out, the
  /// stops swap while hidden, then the rows slide back in.
  Future<void> _swap() async {
    if (_swapping) return;
    setState(() {
      _swapTurns++;
      _swapping = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;
    st.swap();
    setState(() => _swapping = false);
  }

  Widget _slide(Widget row, {required bool down}) => AnimatedSlide(
        offset: _swapping ? Offset(0, down ? 0.45 : -0.45) : Offset.zero,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        child: AnimatedOpacity(
          opacity: _swapping ? 0 : 1,
          duration: const Duration(milliseconds: 200),
          child: row,
        ),
      );

  AppState get st => widget.state;

  @override
  Widget build(BuildContext context) {
    final from = st.fromId, to = st.toId;
    // Results belong to a complete FROM/TO pair (AppState drops them when
    // either end changes); never read them without both ends.
    final results = from != null && to != null ? st.results : null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSizes.gap, AppSizes.gap, AppSizes.gap, 96),
      children: [
        const PageHeading(
            title: 'Your next stop?',
            subtitle: 'Find the shortest way around campus.'),
        _searchCard(),
        _demoClockRow(),
        if (results == null && st.recent.isNotEmpty) ...[
          const SectionHead(title: 'Recent'),
          for (final p in st.recent) _PairTile(pair: p, onTap: () => st.usePair(p)),
        ],
        if (results != null) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: st.clearResults,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('New search'),
              style: TextButton.styleFrom(
                  foregroundColor: AppColors.accent2Ink,
                  backgroundColor: AppColors.accent2Light,
                  padding: const EdgeInsets.symmetric(
                      vertical: 10, horizontal: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppSizes.radiusSm)),
                  textStyle: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700)),
            ),
          ),
          if (results.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('No route found between these stops.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textDim)),
            ),
          for (var i = 0; i < results.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSizes.gap),
              child: JourneyCard(
                journey: results[i],
                rank: i,
                fromId: from!,
                toId: to!,
                leaveBy: st.arriveByTime != null,
                saved: st.isSaved(TripPair(from, to)),
                onToggleSave: () => st.toggleSaved(TripPair(from, to)),
              ),
            ),
        ],
      ],
    );
  }

  Widget _searchCard() {
    return AppCard(
      child: Column(
        children: [
          _slide(
              _row('FROM', StopField(
                  stopId: st.fromId,
                  hint: 'Current location',
                  onChanged: st.setFrom)),
              down: true),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 42, top: 6, bottom: 6),
              child: AnimatedRotation(
                turns: _swapTurns / 2,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOut,
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: OutlinedButton(
                    onPressed: _swap,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      shape: const CircleBorder(),
                      side: const BorderSide(color: AppColors.border),
                      foregroundColor: AppColors.accent,
                      backgroundColor: AppColors.card,
                    ),
                    child: const Icon(Icons.swap_vert, size: 20,
                        semanticLabel: 'Swap start and destination'),
                  ),
                ),
              ),
            ),
          ),
          _slide(
              _row('TO', StopField(
                  stopId: st.toId,
                  hint: 'Where do you want to go?',
                  onChanged: st.setTo)),
              down: false),
          const SizedBox(height: AppSizes.gap),
          _timeRow(),
          const SizedBox(height: AppSizes.gap),
          PrimaryButton(
            label: 'Find shortest route',
            onPressed: st.canSearch ? st.search : null,
          ),
        ],
      ),
    );
  }

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// Demo clock (was the floating pill): judges pick a simulated time to
  /// see break/weekend fallback logic live. Inline and quiet.
  Widget _demoClockRow() {
    final presets = demoPresets();
    return Padding(
      padding: const EdgeInsets.only(top: AppSizes.gap, bottom: AppSizes.gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.schedule_outlined, size: 16, color: AppColors.textDim),
            SizedBox(width: 6),
            Text('Demo time',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDim)),
          ]),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: SizedBox(
              height: 36,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (var i = 0; i < presets.length; i++)
                    ButtonSegment(
                        value: i,
                        label: Text(presets[i].label,
                            maxLines: 1, softWrap: false)),
                ],
                selected: {
                  presets.indexWhere((p) => p.label == st.demo.label)
                },
                onSelectionChanged: (s) => st.setDemo(presets[s.first]),
                style: SegmentedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppColors.textDim,
                  selectedForegroundColor: AppColors.accent,
                  selectedBackgroundColor: AppColors.accentLight,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  textStyle: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// "Leave now / Arrive by" toggle; in arrive-by mode a time chip opens the
  /// time picker. The time lands on the demo clock's day (see AppState).
  Widget _timeRow() {
    final by = st.arriveBy;
    return Row(
      children: [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('Leave now')),
            ButtonSegment(value: true, label: Text('Arrive by')),
          ],
          selected: {by != null},
          onSelectionChanged: (s) =>
              st.setArriveBy(s.first ? st.defaultArriveBy : null),
          style: SegmentedButton.styleFrom(
            visualDensity: VisualDensity.compact,
            foregroundColor: AppColors.textDim,
            selectedForegroundColor: AppColors.accent,
            selectedBackgroundColor: AppColors.accentLight,
            side: const BorderSide(color: AppColors.border),
            textStyle:
                const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 8),
        if (by != null)
          Expanded(
            child: OutlinedButton.icon(
              key: const Key('arriveByTime'),
              onPressed: _pickTime,
              icon: const Icon(Icons.schedule, size: 18),
              label: Text('${_weekdays[by.weekday - 1]} ${clockOf(by)}',
                  overflow: TextOverflow.ellipsis),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                side: const BorderSide(color: AppColors.border),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusSm)),
                textStyle: const TextStyle(
                    fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: st.arriveByTime ?? st.defaultArriveBy,
      helpText: 'Arrive by',
    );
    // Closing the dialog hands focus back to the last stop field, which
    // would reopen its suggestion list over this row.
    FocusManager.instance.primaryFocus?.unfocus();
    if (picked != null && mounted) st.setArriveBy(picked);
  }

  Widget _row(String label, Widget field) => Row(
        children: [
          SizedBox(width: 48, child: FieldLabel(label)),
          const SizedBox(width: 8),
          Expanded(child: field),
        ],
      );
}

class _PairTile extends StatelessWidget {
  final TripPair pair;
  final VoidCallback onTap;
  const _PairTile({required this.pair, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppSizes.radiusSm),
          shadowColor: const Color(0x0F12315C),
          elevation: 1,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            splashColor: AppColors.accentLight,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Text(pair.label,
                  style: const TextStyle(fontSize: 14.5, color: AppColors.navy)),
            ),
          ),
        ),
      );
}
