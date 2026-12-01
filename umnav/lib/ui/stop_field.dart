// FROM/TO stop picker (web: .stop-picker fuzzy combobox). Shows stop names,
// stores stop IDs. Matching mirrors app.js: prefix, then substring, then
// every query word present.

import 'package:material_ui/material_ui.dart';
import '../data/stops.dart';
import 'theme.dart';

List<Stop> fuzzyStops(String query, {int limit = 8}) {
  final q = query.trim().toLowerCase();
  final all = stops.values.toList();
  if (q.isEmpty) return all.take(limit).toList();
  final scored = <(Stop, int)>[];
  for (final s in all) {
    final name = s.name.toLowerCase();
    final idx = name.indexOf(q);
    if (idx == 0) {
      scored.add((s, 0));
    } else if (idx > 0) {
      scored.add((s, 1));
    } else if (q.split(RegExp(r'\s+')).every(name.contains)) {
      scored.add((s, 2));
    }
  }
  scored.sort((a, b) => a.$2.compareTo(b.$2));
  return scored.take(limit).map((e) => e.$1).toList();
}

class StopField extends StatefulWidget {
  final String? stopId;
  final String hint;
  final ValueChanged<String?> onChanged;
  const StopField(
      {super.key,
      required this.stopId,
      required this.hint,
      required this.onChanged});

  @override
  State<StopField> createState() => _StopFieldState();
}

class _StopFieldState extends State<StopField> {
  late final TextEditingController _ctrl;
  final _focus = FocusNode();

  String _nameOf(String? id) => id == null ? '' : stops[id]?.name ?? id;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: _nameOf(widget.stopId));
  }

  @override
  void didUpdateWidget(StopField old) {
    super.didUpdateWidget(old);
    // Swap / recent / saved change the stop from outside: show the new name.
    if (old.stopId != widget.stopId &&
        _nameOf(widget.stopId) != _ctrl.text) {
      _ctrl.text = _nameOf(widget.stopId);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<Stop>(
      textEditingController: _ctrl,
      focusNode: _focus,
      displayStringForOption: (s) => s.name,
      optionsBuilder: (v) => fuzzyStops(v.text),
      onSelected: (s) => widget.onChanged(s.id),
      fieldViewBuilder: (context, ctrl, focus, onSubmit) => TextField(
        controller: ctrl,
        focusNode: focus,
        style: const TextStyle(fontSize: 15.5, color: AppColors.navy),
        decoration: InputDecoration(hintText: widget.hint),
        onChanged: (text) {
          // Typing invalidates a previous pick until a stop is chosen again.
          if (widget.stopId != null && text != _nameOf(widget.stopId)) {
            widget.onChanged(null);
          }
        },
        onSubmitted: (_) => onSubmit(),
      ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Material(
            color: AppColors.card,
            elevation: 6,
            shadowColor: const Color(0x2412315C),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              side: const BorderSide(color: AppColors.border),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240, maxWidth: 360),
              child: ListView(
                padding: const EdgeInsets.all(4),
                shrinkWrap: true,
                children: [
                  for (final s in options)
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      hoverColor: AppColors.accentLight,
                      onTap: () => onSelected(s),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        child: Text(s.name,
                            style: const TextStyle(color: AppColors.navy)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
