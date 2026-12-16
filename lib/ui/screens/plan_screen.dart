// Plan tab. Two modes on one page:
// - planning: "Where to?" search card (start dot / pin rail, swap on the
//   right), Leave now / Arrive by, then saved and recent trips;
// - results: the search folds into one trip bar and the journey cards sit
//   right under it. Picking the second end runs the search by itself.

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

  /// Results the user stepped back from to edit the search. A new search
  /// makes a new list, which shows again.
  List<Object>? _editingFrom;

  AppState get st => widget.state;

  void _swap() {
    setState(() => _swapTurns++);
    st.swap();
  }

  @override
  Widget build(BuildContext context) {
    final from = st.fromId, to = st.toId;
    // Results belong to a complete FROM/TO pair (AppState drops them when
    // either end changes); never read them without both ends.
    final results = from != null && to != null ? st.results : null;
    final showResults = results != null && !identical(results, _editingFrom);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSizes.gap, AppSizes.gap, AppSizes.gap, 32),
      children: showResults
          ? _resultsView(from!, to!, results)
          : _planningView(results),
    );
  }

  // ---------------------------------------------------------------- planning

  List<Widget> _planningView(List<Object>? results) => [
        const _TopBar(),
        const Padding(
          padding: EdgeInsets.only(top: 10, bottom: 14),
          child: Text('Where to?',
              style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy)),
        ),
        _searchCard(),
        const SizedBox(height: 12),
        _timeRow(),
        if (results != null) ...[
          // Stepped back from results without changing anything.
          const SizedBox(height: 14),
          PrimaryButton(
            label: 'Show routes',
            onPressed: () => setState(() => _editingFrom = null),
          ),
        ],
        if (st.demoMode) _DemoBadge(label: st.demo.label),
        const SectionHead(title: 'Saved'),
        if (st.saved.isEmpty)
          const _Hint(
              icon: Icons.star_outline_rounded,
              text: 'Tap the star on a trip to keep it here.')
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (final (i, p) in st.saved.indexed)
                _TripRow(
                  pair: p,
                  saved: true,
                  divider: i > 0,
                  onTap: () => st.usePair(p),
                  onRemove: () => st.toggleSaved(p),
                ),
            ]),
          ),
        if (st.recent.isNotEmpty) ...[
          SectionHead(
              title: 'Recent',
              action: TextButton(
                  onPressed: st.clearRecent, child: const Text('Clear'))),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (final (i, p) in st.recent.indexed)
                _TripRow(
                    pair: p,
                    saved: false,
                    divider: i > 0,
                    onTap: () => st.usePair(p)),
            ]),
          ),
        ],
      ];

  Widget _searchCard() {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(0, 4, 4, 4),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // start dot, dashed line, destination pin
            const SizedBox(
              width: 44,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Column(children: [
                  _StartDot(),
                  Expanded(child: _DashedLine()),
                  Icon(Icons.location_on_rounded,
                      size: 20, color: AppColors.accent),
                ]),
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  StopField(
                      bare: true,
                      stopId: st.fromId,
                      hint: 'Current location',
                      onChanged: st.setFrom),
                  const Divider(height: 1, color: AppColors.border),
                  StopField(
                      bare: true,
                      stopId: st.toId,
                      hint: 'Search a faculty, college or stop',
                      onChanged: st.setTo),
                ],
              ),
            ),
            Center(
              child: AnimatedRotation(
                turns: _swapTurns / 2,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOut,
                child: IconButton(
                  onPressed: _swap,
                  tooltip: 'Swap start and destination',
                  style: IconButton.styleFrom(
                    side: const BorderSide(color: AppColors.border),
                    foregroundColor: AppColors.accent,
                    backgroundColor: AppColors.card,
                  ),
                  icon: const Icon(Icons.swap_vert, size: 22),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// "Leave now / Arrive by" toggle; in arrive-by mode a time chip opens the
  /// time picker. The time lands on the demo clock's day (see AppState).
  Widget _timeRow() {
    final by = st.arriveBy;
    return Row(
      children: [
        _Choice(
            label: 'Leave now',
            icon: Icons.schedule_rounded,
            selected: by == null,
            onTap: () => st.setArriveBy(null)),
        const SizedBox(width: 8),
        _Choice(
            label: 'Arrive by',
            selected: by != null,
            onTap: () {
              if (by == null) st.setArriveBy(st.defaultArriveBy);
            }),
        const SizedBox(width: 8),
        if (by != null)
          Expanded(
            child: OutlinedButton.icon(
              key: const Key('arriveByTime'),
              onPressed: _pickTime,
              icon: const Icon(Icons.edit_calendar_outlined, size: 18),
              label: Text('${_weekdays[by.weekday - 1]} ${clockOf(by)}',
                  overflow: TextOverflow.ellipsis),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                side: const BorderSide(color: AppColors.border),
                minimumSize: const Size(0, 40),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700),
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

  // ----------------------------------------------------------------- results

  List<Widget> _resultsView(String from, String to, List results) {
    final pair = TripPair(from, to);
    final saved = st.isSaved(pair);
    final by = st.arriveBy;
    final when = st.when;
    final subtitle = by != null
        ? 'Arrive by ${_weekdays[by.weekday - 1]} ${clockOf(by)}'
        : 'Leave now · ${_weekdays[when.weekday - 1]} ${clockOf(when)}';
    return [
      AppCard(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Edit search',
              onPressed: () => setState(() => _editingFrom = st.results),
              icon: const Icon(Icons.arrow_back_rounded,
                  color: AppColors.navy),
            ),
            Expanded(
              child: InkWell(
                onTap: () => setState(() => _editingFrom = st.results),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pair.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy)),
                      const SizedBox(height: 2),
                      Text(subtitle,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textDim)),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: saved ? 'Remove from saved' : 'Save trip',
              onPressed: () => st.toggleSaved(pair),
              icon: Icon(
                  saved ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: saved ? AppColors.gold : AppColors.textDim),
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      _timeRow(),
      if (st.demoMode) _DemoBadge(label: st.demo.label),
      if (st.banner != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: NoticeBox(icon: Icons.info_outline_rounded, text: st.banner!),
        ),
      SectionHead(
          title: results.isEmpty
              ? 'No routes'
              : results.length == 1
                  ? '1 way to get there'
                  : '${results.length} ways to get there'),
      if (results.isEmpty)
        const _Hint(
            icon: Icons.wrong_location_outlined,
            text: 'No route found between these places at this time.'),
      for (var i = 0; i < results.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: JourneyCard(
            journey: results[i],
            rank: i,
            fromId: from,
            toId: to,
            leaveBy: by != null,
          ),
        ),
    ];
  }
}

// ------------------------------------------------------------------ pieces

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) => const Row(
        children: [
          BumLogo(size: 32),
          SizedBox(width: 8),
          Text('Bum',
              style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy)),
        ],
      );
}

class _StartDot extends StatelessWidget {
  const _StartDot();
  @override
  Widget build(BuildContext context) => Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: AppColors.card,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.accent, width: 3.5),
        ),
      );
}

class _DashedLine extends StatelessWidget {
  const _DashedLine();
  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _DashPainter(), size: Size(2, 0));
}

class _DashPainter extends CustomPainter {
  const _DashPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.disabled
      ..strokeWidth = 2;
    final x = size.width / 2;
    for (var y = 4.0; y + 3 <= size.height - 2; y += 6) {
      canvas.drawLine(Offset(x, y), Offset(x, y + 3), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}

class _Choice extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  const _Choice(
      {required this.label,
      this.icon,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? AppColors.accentLight : AppColors.card,
          shape: StadiumBorder(
              side: BorderSide(
                  color: selected ? AppColors.accentLight : AppColors.border)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[
                  Icon(icon,
                      size: 17,
                      color: selected ? AppColors.accent : AppColors.textDim),
                  const SizedBox(width: 6),
                ],
                Text(label,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color:
                            selected ? AppColors.accent : AppColors.textDim)),
              ]),
            ),
          ),
        ),
      );
}

class _TripRow extends StatelessWidget {
  final TripPair pair;
  final bool saved;
  final bool divider;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  const _TripRow(
      {required this.pair,
      required this.saved,
      required this.divider,
      required this.onTap,
      this.onRemove});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          if (divider)
            const Divider(
                height: 1, indent: 62, color: AppColors.border),
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: saved
                          ? AppColors.accent2Light
                          : AppColors.accentLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                        saved ? Icons.star_rounded : Icons.history_rounded,
                        size: 20,
                        color: saved ? AppColors.gold : AppColors.accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(pair.label,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.navy)),
                  ),
                  if (onRemove != null)
                    IconButton(
                      tooltip: 'Remove',
                      onPressed: onRemove,
                      icon: const Icon(Icons.close_rounded,
                          size: 18, color: AppColors.textDim),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Icon(Icons.chevron_right_rounded,
                          color: AppColors.placeholder),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
}

class _Hint extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Hint({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(icon, size: 18, color: AppColors.textDim),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 13.5, color: AppColors.textDim)),
          ),
        ]),
      );
}

/// Shown only in demo mode, so a demo clock is never mistaken for now.
class _DemoBadge extends StatelessWidget {
  final String label;
  const _DemoBadge({required this.label});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(children: [
          const Icon(Icons.science_outlined,
              size: 16, color: AppColors.textDim),
          const SizedBox(width: 6),
          Expanded(
            child: Text('Demo clock: $label (change it in About)',
                style: const TextStyle(
                    fontSize: 12.5, color: AppColors.textDim)),
          ),
        ]),
      );
}
