// FROM/TO picker (web: .stop-picker fuzzy combobox). Searches bus stops and
// campus places (faculties, colleges, food, fields...), shows names, stores
// stop or place IDs. Matching: prefix, then word prefix, then substring, then
// every query word present; a place's English alias matches too.

import 'package:material_ui/material_ui.dart';
import '../data/places.dart';
import '../data/stop_labels.dart';
import '../data/stops.dart';
import 'theme.dart';

/// One row in the picker: a stop or a place.
class SearchOption {
  final String id;
  final String name;
  final String subtitle;
  final IconData icon;
  const SearchOption(this.id, this.name, this.subtitle, this.icon);
}

const _categoryIcon = <PlaceCategory, IconData>{
  PlaceCategory.faculty: Icons.school_outlined,
  PlaceCategory.college: Icons.bed_outlined,
  PlaceCategory.library: Icons.local_library_outlined,
  PlaceCategory.food: Icons.restaurant_outlined,
  PlaceCategory.transit: Icons.train_outlined,
  PlaceCategory.sport: Icons.sports_soccer_outlined,
  PlaceCategory.facility: Icons.place_outlined,
};

SearchOption optionFor(String id) {
  final s = stops[id];
  if (s != null) {
    return SearchOption(id, s.name, 'Bus stop', Icons.directions_bus_outlined);
  }
  final p = places[id]!;
  final near = '${p.walkMin} min walk from ${stopName(p.nearestStop)}';
  return SearchOption(id, p.name,
      p.alias.isEmpty ? near : '${p.alias} · $near', _categoryIcon[p.category]!);
}

int? _score(String text, String q) {
  final t = text.toLowerCase();
  final idx = t.indexOf(q);
  if (idx == 0) return 0;
  if (idx > 0 && RegExp(r'[\s(]').hasMatch(t[idx - 1])) return 1;
  if (idx > 0) return 2;
  if (q.split(RegExp(r'\s+')).every(t.contains)) return 3;
  return null;
}

/// Stops and places matching [query], best first.
List<SearchOption> fuzzySearch(String query, {int limit = 8}) {
  final q = query.trim().toLowerCase();
  final ids = [...stops.keys, ...places.keys];
  if (q.isEmpty) return stops.keys.take(limit).map(optionFor).toList();
  final scored = <(String, int, int)>[];
  for (final (i, id) in ids.indexed) {
    final p = places[id];
    final scores = [
      _score(stopName(id), q),
      if (p != null && p.alias.isNotEmpty) _score(p.alias, q),
    ].whereType<int>();
    if (scores.isNotEmpty) {
      scored.add((id, scores.reduce((a, b) => a < b ? a : b), i));
    }
  }
  // equal scores keep data order: stops ahead of places
  scored.sort((a, b) =>
      a.$2 != b.$2 ? a.$2.compareTo(b.$2) : a.$3.compareTo(b.$3));
  return scored.take(limit).map((e) => optionFor(e.$1)).toList();
}

/// Stops only (kept for callers that need a bus stop).
List<Stop> fuzzyStops(String query, {int limit = 8}) => [
      for (final o in fuzzySearch(query, limit: 1000)) ?stops[o.id],
    ].take(limit).toList();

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

  String _nameOf(String? id) => id == null ? '' : stopName(id);

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: _nameOf(widget.stopId));
  }

  @override
  void didUpdateWidget(StopField old) {
    super.didUpdateWidget(old);
    // Swap / recent / saved change the stop from outside: show the new name.
    // A stop cleared by the user's own typing keeps what they typed.
    if (old.stopId == widget.stopId) return;
    final typing =
        widget.stopId == null && _ctrl.text != _nameOf(old.stopId);
    if (!typing && _nameOf(widget.stopId) != _ctrl.text) {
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
    return RawAutocomplete<SearchOption>(
      textEditingController: _ctrl,
      focusNode: _focus,
      displayStringForOption: (s) => s.name,
      optionsBuilder: (v) => fuzzySearch(v.text),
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
              constraints: const BoxConstraints(maxHeight: 300, maxWidth: 360),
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
                        child: Row(
                          children: [
                            Icon(s.icon, size: 18, color: AppColors.accent),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s.name,
                                      style: const TextStyle(
                                          color: AppColors.navy)),
                                  Text(s.subtitle,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textDim)),
                                ],
                              ),
                            ),
                          ],
                        ),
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
