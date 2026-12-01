// Search screen — autocomplete from/to fields, swap button, arrive-by toggle,
// and the pitch-critical demo time simulator pill row.

import 'package:material_ui/material_ui.dart';
import '../data/stops.dart';
import '../main.dart' show clockOf;
import '../state/app_state.dart';

class SearchScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onSearch;
  const SearchScreen({super.key, required this.state, required this.onSearch});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _fromCtrl = TextEditingController();
  final _toCtrl = TextEditingController();
  TimeOfDay? _arriveByTime;

  @override
  void initState() {
    super.initState();
    if (widget.state.fromId != null) {
      _fromCtrl.text = stops[widget.state.fromId]!.name;
    }
    if (widget.state.toId != null) {
      _toCtrl.text = stops[widget.state.toId]!.name;
    }
  }

  Future<String?> _pickStop(BuildContext context) async {
    return showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Choose a stop'),
        children: stops.values
            .map((s) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, s.id),
                  child: Text(s.name),
                ))
            .toList(),
      ),
    );
  }

  void _setStop({required bool isFrom}) async {
    final id = await _pickStop(context);
    if (id == null) return;
    setState(() {
      if (isFrom) {
        widget.state.fromId = id;
        _fromCtrl.text = stops[id]!.name;
      } else {
        widget.state.toId = id;
        _toCtrl.text = stops[id]!.name;
      }
    });
  }

  void _swap() {
    setState(() {
      final f = widget.state.fromId;
      widget.state.fromId = widget.state.toId;
      widget.state.toId = f;
      final t = _fromCtrl.text;
      _fromCtrl.text = _toCtrl.text;
      _toCtrl.text = t;
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _fromCtrl,
          readOnly: true,
          decoration: InputDecoration(
            labelText: 'From',
            border: const OutlineInputBorder(),
            prefixIcon: const Icon(Icons.trip_origin),
            suffixIcon: IconButton(
                icon: const Icon(Icons.arrow_drop_down),
                onPressed: () => _setStop(isFrom: true)),
          ),
          onTap: () => _setStop(isFrom: true),
        ),
        const SizedBox(height: 8),
        Center(
          child: IconButton.filledTonal(
              onPressed: _swap, icon: const Icon(Icons.swap_vert)),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _toCtrl,
          readOnly: true,
          decoration: InputDecoration(
            labelText: 'To',
            border: const OutlineInputBorder(),
            prefixIcon: const Icon(Icons.place),
            suffixIcon: IconButton(
                icon: const Icon(Icons.arrow_drop_down),
                onPressed: () => _setStop(isFrom: false)),
          ),
          onTap: () => _setStop(isFrom: false),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Arrive by a specific time'),
          value: _arriveByTime != null,
          onChanged: (on) async {
            if (!on) {
              setState(() {
                _arriveByTime = null;
                st.arriveBy = null;
              });
              return;
            }
            final t = await showTimePicker(
                context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
            if (t == null) {
              setState(() => _arriveByTime = null);
              return;
            }
            setState(() {
              _arriveByTime = t;
              final w = st.when;
              st.arriveBy = DateTime(w.year, w.month, w.day, t.hour, t.minute);
            });
          },
        ),
        if (_arriveByTime != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
                'Arrive by ${_arriveByTime!.format(context)} — latest departure will be suggested.',
                style: Theme.of(context).textTheme.bodySmall),
          ),
        FilledButton.icon(
          onPressed: st.fromId != null && st.toId != null ? widget.onSearch : null,
          icon: const Icon(Icons.search),
          label: const Text('Plan journey'),
        ),
        const Divider(height: 32),
        Text('Demo time simulator',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Text('Overrides the clock the planner uses — lets judges see live routing and fallback at any hour.',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final p in _presets())
              ChoiceChip(
                label: Text(p.label),
                selected: st.demo.label == p.label,
                onSelected: (_) => setState(() {
                  st.demo = p;
                  if (st.arriveBy != null) {
                    final w = st.when;
                    st.arriveBy = DateTime(w.year, w.month, w.day,
                        st.arriveBy!.hour, st.arriveBy!.minute);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text('Clock: ${clockOf(st.when)} · ${st.when.weekday == 6 || st.when.weekday == 7 ? 'weekend' : 'weekday'}',
            style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  List<DemoPreset> _presets() {
    final now = DateTime.now();
    // Next Tuesday, next Friday 13:00, this Sunday — deterministic demo dates.
    DateTime next(int weekday, [int hour = 8, int minute = 15]) {
      var d = DateTime(now.year, now.month, now.day, hour, minute);
      final delta = (weekday - d.weekday + 7) % 7;
      return delta == 0 ? d : d.add(Duration(days: delta));
    }

    final presets = [
      const DemoPreset('Now', null),
      DemoPreset('Tue 8:15 AM', next(2)),
      DemoPreset('Fri 1:00 PM', next(5, 13, 0)),
      DemoPreset('Sunday', next(7, 10, 0)),
    ];
    return presets;
  }
}
