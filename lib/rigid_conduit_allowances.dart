import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const rigidCutLengthWarning =
    'Verify cut lengths before cutting and threading. Allow for locknuts or threaded hubs.';

enum RigidAllowanceEnds {
  tapeFromRight(false, 'Tape-measure end', 'Cut end'),
  stubFromLeft(true, 'Stub end', 'Leg end'),
  stubPairFromLeft(true, 'Stub 1', 'Stub 2'),
  legFromLeft(true, 'Leg end', 'Stub end'),
  stubFromRight(false, 'Stub end', 'Leg end');

  const RigidAllowanceEnds(this.startOnLeft, this.startName, this.endName);

  final bool startOnLeft;
  final String startName;
  final String endName;
}

class RigidConduitAllowances {
  const RigidConduitAllowances({this.start = 0, this.end = 0});

  final double start;
  final double end;

  bool get isAdjusted => start != 0 || end != 0;
  double adjustCut(double cut) => cut + start + end;

  bool fits(
      {required double markA,
      required double markB,
      required double cut,
      required double centerA,
      required double centerB}) {
    final adjustedCut = adjustCut(cut);
    return adjustedCut.isFinite &&
        adjustedCut > 0 &&
        [markA, markB, centerA, centerB]
            .every((mark) => mark + start >= 0 && mark + start <= adjustedCut);
  }

  static String format(double value) {
    final ticks = (value.abs() * 16).round();
    final whole = ticks ~/ 16;
    var numerator = ticks % 16;
    var denominator = 16;
    while (numerator != 0 && numerator.isEven) {
      numerator ~/= 2;
      denominator ~/= 2;
    }
    final fraction = numerator == 0 ? '' : '$numerator/$denominator';
    final unsigned = whole == 0 && fraction.isNotEmpty
        ? fraction
        : '$whole${fraction.isEmpty ? '' : ' $fraction'}';
    return '${value < 0 ? '-' : value > 0 ? '+' : ''}$unsigned';
  }

  static double? parse(String text) {
    final input = text.trim().replaceAll('″', '').replaceAll('"', '').trim();
    if (input.isEmpty) return 0;
    final match = RegExp(
            r'^([+-]?)\s*(?:(\d+(?:\.\d*)?|\.\d+)|(?:(\d+)\s+)?(\d+)\s*/\s*(\d+))$')
        .firstMatch(input);
    if (match == null) return null;
    final double value;
    if (match.group(2) != null) {
      value = double.parse(match.group(2)!);
    } else {
      final denominator = double.parse(match.group(5)!);
      if (denominator == 0) return null;
      value = double.parse(match.group(3) ?? '0') +
          double.parse(match.group(4)!) / denominator;
    }
    if (!value.isFinite) return null;
    // The Offset marks are displayed to the nearest sixteenth of an inch.
    final ticks = value * 16;
    if (!ticks.isFinite || (ticks - ticks.roundToDouble()).abs() > 1e-9)
      return null;
    return (match.group(1) == '-' ? -1 : 1) * ticks.roundToDouble() / 16;
  }
}

Future<RigidConduitAllowances?> showRigidConduitAllowances(
  BuildContext context, {
  required RigidConduitAllowances current,
  required String? pipeSize,
  required RigidAllowanceEnds ends,
  required bool Function(RigidConduitAllowances) isValid,
}) async {
  final prefs = await SharedPreferences.getInstance();
  if (!context.mounted) return null;
  // Preserve allowances saved by the original Offset screen across all bends.
  final key = 'rigid_offset_allowances_v1_${pipeSize ?? 'unspecified'}';
  return showDialog<RigidConduitAllowances>(
      context: context,
      builder: (_) => _RigidAllowanceDialog(
          current: current, ends: ends, isValid: isValid, prefs: prefs, storageKey: key));
}

class _RigidAllowanceDialog extends StatefulWidget {
  const _RigidAllowanceDialog(
      {required this.current,
      required this.ends,
      required this.isValid,
      required this.prefs,
      required this.storageKey});
  final RigidConduitAllowances current;
  final RigidAllowanceEnds ends;
  final bool Function(RigidConduitAllowances) isValid;
  final SharedPreferences prefs;
  final String storageKey;

  @override
  State<_RigidAllowanceDialog> createState() => _RigidAllowanceDialogState();
}

class _RigidAllowanceDialogState extends State<_RigidAllowanceDialog> {
  static const _defaultLimit = 1.5;
  static const _step = 1 / 16;
  late double _start = widget.current.start;
  late double _end = widget.current.end;
  late double _limit = _rangeFor(_start, _end);
  late List<String> _saved =
      widget.prefs.getStringList(widget.storageKey) ?? [];
  String? _error;
  bool _busy = false;

  // Preserve any larger allowance saved or applied in the earlier text editor.
  static double _rangeFor(double start, double end) =>
      [start.abs(), end.abs(), _defaultLimit].reduce((a, b) => a > b ? a : b);

  RigidConduitAllowances? _read() {
    final value = RigidConduitAllowances(start: _start, end: _end);
    if (value.isAdjusted && !widget.isValid(value)) {
      setState(() =>
          _error = 'These adjustments do not fit this piece. Check the bend marks and cut length.');
      return null;
    }
    return value;
  }

  void _load(String entry) {
    final parts = entry.split('|');
    if (parts.length != 2) return;
    final start = RigidConduitAllowances.parse(parts[0]);
    final end = RigidConduitAllowances.parse(parts[1]);
    if (start == null || end == null) return;
    setState(() {
      _start = start;
      _end = end;
      _limit = _rangeFor(start, end);
      _error = null;
    });
  }

  Future<void> _save() async {
    final value = _read();
    if (value == null) return;
    final entry =
        '${RigidConduitAllowances.format(value.start)}|${RigidConduitAllowances.format(value.end)}';
    if (_saved.contains(entry)) {
      setState(() => _error = null);
      return;
    }
    setState(() => _busy = true);
    try {
      final updated = [..._saved, entry];
      final ok = await widget.prefs.setStringList(widget.storageKey, updated);
      if (!mounted) return;
      setState(() {
        if (ok) _saved = updated;
        _error = ok ? null : 'Could not save allowances. Try again.';
      });
    } catch (_) {
      if (mounted)
        setState(() => _error = 'Could not save allowances. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _adjustment(
      String label, double value, ValueChanged<double> onChanged) {
    void change(double next) => setState(() {
          onChanged(next);
          _error = null;
        });
    String inches(double amount) => '${RigidConduitAllowances.format(amount)}″';
    return Column(children: [
      Row(children: [
        Expanded(
            child: Text(label,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold))),
        const SizedBox(width: 8),
        Flexible(
            child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(inches(value),
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold))))),
      ]),
      Row(children: [
        IconButton(
            tooltip: 'Decrease $label',
            onPressed: value > -_limit ? () => change(value - _step) : null,
            icon: const Icon(Icons.remove_circle_outline)),
        Expanded(
            child: Column(children: [
          Slider(
              key: ValueKey(label),
              value: value,
              min: -_limit,
              max: _limit,
              divisions: (_limit * 2 / _step).round(),
              activeColor: const Color(0xFFBDBDBD),
              inactiveColor: const Color(0xFFBDBDBD),
              thumbColor: const Color(0xFFE53935),
              label: inches(value),
              semanticFormatterCallback: inches,
              onChanged: change),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Expanded(
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(inches(-_limit)))),
                  const Text('0″'),
                  Expanded(
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(inches(_limit))))
                ],
              )),
        ])),
        IconButton(
            tooltip: 'Increase $label',
            onPressed: value < _limit ? () => change(value + _step) : null,
            icon: const Icon(Icons.add_circle_outline)),
      ]),
    ]);
  }

  Widget _endDiagram() {
    final ends = widget.ends;
    Widget endpoint(bool isStart, bool isLeft) => Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: isLeft
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.end,
            children: [
              Text(isStart ? 'START' : 'END',
                  style: TextStyle(
                      color: isStart ? const Color(0xFF81C784) : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15)),
              Text(isStart ? ends.startName : ends.endName,
                  textAlign: isLeft ? TextAlign.left : TextAlign.right,
                  style: const TextStyle(fontSize: 13)),
              const Icon(Icons.arrow_downward, size: 20),
            ],
          ),
        );
    return Column(
      key: const ValueKey('rigid-allowance-end-diagram'),
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          endpoint(ends.startOnLeft, true),
          endpoint(!ends.startOnLeft, false),
        ]),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Image.asset('assets/conduits/emt/pipe_5_ol.png',
              height: 12, width: double.infinity, fit: BoxFit.fill),
        ),
        const SizedBox(height: 4),
        const Text('START is where you pull the tape from.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 13)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
      data: ThemeData.dark().copyWith(
        colorScheme: const ColorScheme.dark(
            primary: Color(0xFFE53935),
            onPrimary: Colors.white,
            surface: Color(0xFF212121),
            onSurface: Colors.white),
        outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFC0C0C0)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)))),
        textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: Colors.white)),
      ),
      child: AlertDialog(
        backgroundColor: const Color(0xFF212121),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFC0C0C0))),
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        title: const Text('Rigid cut length adjustments'),
        content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _endDiagram(),
                    const SizedBox(height: 10),
                    const Text('Slide left to subtract or right to add.'),
                    const SizedBox(height: 12),
                    _adjustment(
                        'Start adjustment', _start, (value) => _start = value),
                    const SizedBox(height: 16),
                    _adjustment(
                        'End adjustment', _end, (value) => _end = value),
                    const SizedBox(height: 12),
                    if (_saved.isNotEmpty)
                      PopupMenuButton<String>(
                          tooltip: 'Use saved allowances',
                          onSelected: _load,
                          itemBuilder: (_) => [
                                for (final entry in _saved)
                                  PopupMenuItem(
                                      value: entry,
                                      child: Text(
                                          'Start ${entry.split('|').first}″ / End ${entry.split('|').last}″'))
                              ],
                          child: const ListTile(
                              leading: Icon(Icons.folder_open),
                              title: Text('Use saved allowances'),
                              trailing: Icon(Icons.expand_more))),
                    OutlinedButton.icon(
                        onPressed: _busy ? null : _save,
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('Save allowances for reuse')),
                    if (_error case final error?)
                      Text(error, style: const TextStyle(color: Colors.amber)),
                  ]),
            )),
        actions: [
          TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
              onPressed: _busy
                  ? null
                  : () =>
                      Navigator.pop(context, const RigidConduitAllowances()),
              child: const Text('Clear')),
          FilledButton(
              onPressed: _busy
                  ? null
                  : () {
                      final value = _read();
                      if (value != null) Navigator.pop(context, value);
                    },
              child: const Text('Apply')),
        ],
      ));
}
