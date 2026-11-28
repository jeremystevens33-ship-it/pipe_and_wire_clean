import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'panel_schedule_math.dart';
import 'panel_circuit_editor.dart';
import 'dwelling_result_cards.dart';
import 'job_board_info_bar.dart';
import 'load_code_button.dart';
import 'load_info_button.dart';
import 'panel_schedule_theme.dart';
import 'panel_schedule_refresh.dart';
import 'dwelling_connection_plan.dart';

class _PanelDrag {
  const _PanelDrag(this.id, this.offset);
  const _PanelDrag.empty(int position)
      : id = null,
        offset = position;
  final String? id;
  final int offset;
}

class PanelScheduleScreen extends StatefulWidget {
  const PanelScheduleScreen(
      {super.key,
      required this.seeds,
      required this.sourceFingerprint,
      this.serviceDemandVa,
      this.onAllocationChanged});
  final List<PanelCircuit> seeds;
  final String sourceFingerprint;
  final double? serviceDemandVa;
  final ValueChanged<PanelSchedule>? onAllocationChanged;
  @override
  State<PanelScheduleScreen> createState() => _PanelScheduleScreenState();
}

class _PanelScheduleScreenState extends State<PanelScheduleScreen> {
  static const storageKey = 'dwelling_panel_schedule_v1';
  late PanelSchedule _schedule = PanelSchedule(circuits: widget.seeds);
  late String _source = widget.sourceFingerprint;
  late double? _sourceVa = widget.serviceDemandVa;
  late List<PanelCircuit>? _sourceSeeds = widget.seeds;
  bool _loading = true, _loadError = false, _example = false;
  PanelSchedule? _beforeExample;
  String _status = '';
  _PanelDrag? _dragging;
  final _scroll = ScrollController();
  final _viewport = GlobalKey();
  Timer? _dragScroll;
  double? _dragY;
  Offset? _dragPoint;
  final _targets = <int, GlobalKey>{};
  int _revision = 0, _idCounter = 0;
  Future<void> _writes = Future.value();
  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void dispose() {
    _dragScroll?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _startDrag(_PanelDrag drag) {
    setState(() => _dragging = drag);
    _dragY = null;
    _dragPoint = null;
    _dragScroll?.cancel();
    _dragScroll = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || !_scroll.hasClients || _dragY == null) return;
      final box = _viewport.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final y = box.globalToLocal(Offset(0, _dragY!)).dy;
      final delta = y < 56
          ? -18.0
          : y > box.size.height - 56
              ? 18.0
              : 0.0;
      final next = (_scroll.offset + delta).clamp(
          _scroll.position.minScrollExtent, _scroll.position.maxScrollExtent);
      if (next != _scroll.offset) _scroll.jumpTo(next);
    });
  }

  void _endDrag() {
    _dragScroll?.cancel();
    _dragScroll = null;
    _dragY = null;
    _dragPoint = null;
    if (mounted) setState(() => _dragging = null);
  }

  Future<void> _read() async {
    var isNew = false;
    try {
      final raw = (await SharedPreferences.getInstance()).getString(storageKey);
      if (raw != null) {
        final j = jsonDecode(raw) as Map;
        if (j['version'] != 1) {
          throw const FormatException('Unsupported panel record.');
        }
        final model = PanelSchedule(spaces: j['spaces'] as int, circuits: [
          for (final c in j['circuits'] as List)
            PanelCircuit.fromJson(Map<String, dynamic>.from(c as Map))
        ]);
        final source = j['source'] as String;
        final sourceVa = (j['sourceVa'] as num?)?.toDouble();
        if (sourceVa != null && (!sourceVa.isFinite || sourceVa < 0)) {
          throw const FormatException('Invalid source demand.');
        }
        if (!mounted) return;
        _schedule = model.autoBalance();
        _source = source;
        _sourceVa = sourceVa;
        final baseline = j['sourceCircuits'] is List
            ? [
                for (final c in j['sourceCircuits'] as List)
                  PanelCircuit.fromJson(Map<String, dynamic>.from(c as Map))
              ]
            : panelSeedsFromFingerprint(source);
        if (baseline != null) {
          _schedule = refreshPanelSource(model, baseline, widget.seeds,
              legacy: j['sourceCircuits'] == null);
          _source = widget.sourceFingerprint;
          _sourceVa = widget.serviceDemandVa;
          _sourceSeeds = widget.seeds;
          isNew = true;
        } else {
          _sourceSeeds = null;
        }
        _status = 'Saved schedule reopened';
      } else {
        _schedule = _schedule.autoBalance();
        isNew = true;
      }
    } catch (_) {
      _loadError = true;
      _status =
          'Could not open saved schedule. The saved record was not changed.';
    }
    if (!mounted) return;
    setState(() => _loading = false);
    _notifyAllocation();
    if (isNew) _persist();
  }

  void _persist() {
    if (_example || _loadError) return;
    final revision = ++_revision;
    final raw = jsonEncode({
      'version': 1,
      'source': _source,
      'sourceVa': _sourceVa,
      if (_sourceSeeds != null)
        'sourceCircuits': _sourceSeeds!.map((c) => c.toJson()).toList(),
      'spaces': _schedule.spaces,
      'circuits': _schedule.circuits.map((c) => c.toJson()).toList()
    });
    setState(() => _status = 'Saving schedule…');
    _writes = _writes.then<void>((_) async {
      final saved = await (await SharedPreferences.getInstance())
          .setString(storageKey, raw);
      if (!saved) throw StateError('Save failed');
      if (mounted && !_example && revision == _revision) {
        setState(() => _status = 'Saved on this phone');
      }
    }).catchError((Object error) {
      if (mounted && !_example && revision == _revision) {
        setState(() => _status = 'Not saved • tap Save Schedule to retry');
      }
    });
  }

  void _apply(PanelSchedule next, {bool balance = true}) {
    setState(() {
      _schedule = balance ? next.autoBalance() : next;
      ++_revision;
    });
    _notifyAllocation();
    _persist();
  }

  void _notifyAllocation() {
    if (!_example && !_loadError && _source == widget.sourceFingerprint) {
      widget.onAllocationChanged?.call(_schedule);
    }
  }

  void _message(String value) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(value)));

  void _dropCircuit(_PanelDrag drag, int target) {
    // Scrolling can move a different space under a stationary finger. Resolve
    // the visible drop position again rather than using a stale hover target.
    final point = _dragPoint;
    if (point != null) {
      final viewport = _viewport.currentContext?.findRenderObject();
      if (viewport is! RenderBox ||
          !(viewport.localToGlobal(Offset.zero) & viewport.size)
              .contains(point)) {
        return;
      }
      int? hit;
      for (final entry in _targets.entries) {
        final box = entry.value.currentContext?.findRenderObject();
        if (box is RenderBox &&
            box.hasSize &&
            (box.localToGlobal(Offset.zero) & box.size).contains(point)) {
          hit = entry.key;
          break;
        }
      }
      if (hit == null) return;
      target = hit;
    }
    if (drag.id == null) {
      if (!_schedule.canMoveEmptySpace(drag.offset, target)) return;
      _apply(_schedule.moveEmptySpace(drag.offset, target), balance: false);
      _message('Empty space moved to $target. Line totals updated.');
      return;
    }
    final position = target - drag.offset;
    if (!_schedule.canMove(drag.id!, position)) return;
    final circuit = _schedule.circuits.firstWhere((c) => c.id == drag.id);
    if (circuit.slot == position) return;
    _apply(_schedule.moveCircuit(drag.id!, position), balance: false);
    _message(
        '${circuit.name} moved to $position${circuit.poles == 2 ? " / ${position + 2}" : ""}. Position kept; unlock in Edit to allow automatic balancing.');
  }

  void _autoBalance() {
    final before = _schedule.differenceAmps;
    final next = _schedule.autoBalance();
    _apply(next);
    _message(next.placedCount == 0
        ? 'Review circuit voltages first; no eligible circuits could be placed.'
        : 'Suggested balance: ${before.toStringAsFixed(2)} → ${next.differenceAmps.toStringAsFixed(2)} A difference. ${next.pendingCount} unassigned.');
  }

  Future<void> _edit(PanelCircuit? circuit, {int? position}) async {
    if (!_example &&
        circuit != null &&
        circuit.voltage == null &&
        RegExp(r'^(fixed|dryer|cooking|hvac)-\d+').hasMatch(circuit.id) &&
        _source == widget.sourceFingerprint) {
      Navigator.pop(context, circuit.id);
      return;
    }
    final previous = _schedule;
    final edited = await Navigator.push<List<PanelCircuit>>(
        context,
        MaterialPageRoute(
            builder: (_) => PanelCircuitEditor(
                existing: circuit,
                others: _schedule.circuits
                    .where((c) => c.id != circuit?.id)
                    .toList(),
                spaces: _schedule.spaces,
                newId:
                    'circuit-${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}',
                initialSlot: position)));
    if (!mounted || edited == null) return;
    final rows = <PanelCircuit>[];
    for (final c in _schedule.circuits) {
      if (c.id == circuit?.id) {
        rows.addAll(edited);
      } else {
        rows.add(c);
      }
    }
    if (circuit == null) rows.addAll(edited);
    _apply(PanelSchedule(circuits: rows, spaces: _schedule.spaces));
    if (edited.isEmpty) {
      final undoRevision = _revision;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Circuit removed'),
          action: SnackBarAction(
              label: 'UNDO',
              onPressed: () {
                if (!mounted) return;
                if (_revision == undoRevision) {
                  _apply(previous);
                } else {
                  _message(
                      'The schedule changed; this earlier undo is no longer available.');
                }
              })));
    }
  }

  void _exampleToggle() {
    ScaffoldMessenger.of(context).clearSnackBars();
    if (_example) {
      setState(() {
        _schedule = _beforeExample!;
        _beforeExample = null;
        _example = false;
      });
      _persist();
    } else {
      setState(() {
        _beforeExample = _schedule;
        _schedule =
            PanelSchedule(spaces: 12, circuits: panelPracticeCircuits());
        _example = true;
        ++_revision;
        _status = 'Example only • your saved schedule is unchanged';
      });
    }
  }

  void _rebuild() {
    ScaffoldMessenger.of(context).clearSnackBars();
    setState(() {
      _loadError = false;
      _example = false;
      _beforeExample = null;
      _schedule = PanelSchedule(circuits: widget.seeds).autoBalance();
      _source = widget.sourceFingerprint;
      _sourceVa = widget.serviceDemandVa;
      _sourceSeeds = widget.seeds;
    });
    _notifyAllocation();
    _persist();
  }

  Widget _action(String label, VoidCallback? tap) => Container(
      width: double.infinity,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: const LinearGradient(colors: [
            Color(0xFF4D4D52),
            Color(0xFF3A3A3F),
            Color(0xFF2C2C30)
          ])),
      child: OutlinedButton(
          onPressed: tap,
          style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFC0C0C0)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8))),
          child: Text(label,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))));
  String _number(double v) =>
      v.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');
  Widget _lineCard(int line) {
    final total = _schedule.lineVa(1) + _schedule.lineVa(2);
    final va = _schedule.lineVa(line);
    final watts = _schedule.knownWatts(line);
    final color = line == 1 ? const Color(0xFFE53935) : const Color(0xFFC0C0C0);
    return Column(children: [
      DwellingResultCard(
          title:
              'LINE $line${_schedule.pendingCount > 0 ? " • PARTIAL" : " TOTAL"}',
          value: '${_number(va)} VA',
          large: true,
          color: color,
          subtitle:
              '${(va / 120).toStringAsFixed(2)} A at 120 V\n${_number(watts)} W${_schedule.vaOnlyCount > 0 ? " known input only" : " input"}'),
      const SizedBox(height: 8),
      LinearProgressIndicator(
          value: total > 0 ? va / total : 0,
          minHeight: 8,
          color: color,
          backgroundColor: const Color(0xFF333333)),
    ]);
  }

  Color _pairColor(PanelCircuit circuit) {
    const colors = [
      Color(0xFF80CBC4),
      Color(0xFFFFCC80),
      Color(0xFF90CAF9),
      Color(0xFFCE93D8),
      Color(0xFFA5D6A7),
      Color(0xFFEF9A9A),
    ];
    final index = circuit.id.codeUnits
        .fold(0, (sum, unit) => (sum * 31 + unit) % colors.length);
    return colors[index];
  }

  Widget _pairBridge(int position) {
    final circuit = _schedule.at(position);
    final joined =
        circuit != null && circuit.poles == 2 && circuit.slot == position;
    return SizedBox(
        height: 8,
        child: joined
            ? Align(
                alignment: Alignment.centerLeft,
                child: Container(
                    margin: const EdgeInsets.only(left: 8),
                    width: 3,
                    color: _pairColor(circuit),
                    key: ValueKey('pair-bridge-${circuit.id}')),
              )
            : null);
  }

  bool _canDrop(_PanelDrag drag, int position) => drag.id == null
      ? _schedule.canMoveEmptySpace(drag.offset, position)
      : _schedule.canMove(drag.id!, position - drag.offset);

  Widget _slot(int position) => DragTarget<_PanelDrag>(
        key: _targets.putIfAbsent(position, GlobalKey.new),
        onWillAcceptWithDetails: (details) =>
            !_loadError && _canDrop(details.data, position),
        onAcceptWithDetails: (details) => _dropCircuit(details.data, position),
        builder: (context, candidates, rejected) {
          final circuit = _schedule.at(position);
          final available = _dragging != null &&
              !_loadError &&
              _canDrop(_dragging!, position);
          final card = _slotCard(position,
              available: available, hovering: candidates.isNotEmpty);
          if (_loadError) return card;
          final drag = circuit == null
              ? _PanelDrag.empty(position)
              : _PanelDrag(circuit.id, position - circuit.slot!);
          return LongPressDraggable<_PanelDrag>(
            data: drag,
            maxSimultaneousDrags: _dragging == null ? 1 : 0,
            onDragStarted: () => _startDrag(drag),
            onDragUpdate: (details) {
              _dragPoint = details.globalPosition;
              _dragY = details.globalPosition.dy;
            },
            onDragEnd: (details) {
              if (!details.wasAccepted && _dragPoint != null) {
                _dropCircuit(drag, position);
              }
              _endDrag();
            },
            feedback: Material(
                color: const Color(0xFF29292D),
                elevation: 8,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                    width: 180,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: circuit?.poles == 2
                                ? _pairColor(circuit!)
                                : Colors.white70,
                            width: 2)),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.open_with, color: Colors.white),
                          const SizedBox(height: 6),
                          Text(circuit?.name ?? 'Empty space',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                          Text(
                              circuit?.poles == 2
                                  ? '2-pole • both spaces move together'
                                  : circuit == null
                                      ? 'Drop to move this gap'
                                      : 'Drop anywhere; circuits make room',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                        ]))),
            child: card,
          );
        },
      );

  Widget _slotCard(int position,
      {bool available = false, bool hovering = false}) {
    final c = _schedule.at(position);
    final continuation = c != null && c.slot != position;
    final paired = c?.poles == 2;
    final accent = hovering
        ? const Color(0xFF69F0AE)
        : available
            ? const Color(0xFF81C784)
            : paired
                ? _pairColor(c!)
                : const Color(0xFF777777);
    return Opacity(
        opacity: c != null && _dragging?.id == c.id ? .35 : 1,
        child: Material(
            key: ValueKey('panel-slot-$position'),
            color: paired
                ? Color.alphaBlend(
                    accent.withValues(alpha: .07), const Color(0xFF191919))
                : const Color(0xFF191919),
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
                onTap: _loadError
                    ? null
                    : () => _edit(c, position: c == null ? position : null),
                child: Stack(fit: StackFit.passthrough, children: [
                  Container(
                      constraints: const BoxConstraints(minHeight: 100),
                      padding: EdgeInsets.fromLTRB(paired ? 20 : 8, 8, 8, 8),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: accent, width: paired ? 1.5 : 1)),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Text('$position • L${panelLine(position)}',
                                  style: const TextStyle(
                                      color: Colors.white70,
                                      fontWeight: FontWeight.bold)),
                              if (c?.locked ?? false)
                                const Padding(
                                    padding: EdgeInsets.only(left: 6),
                                    child: Icon(Icons.lock_outline, size: 15))
                            ]),
                            if (paired)
                              Padding(
                                padding:
                                    const EdgeInsets.only(top: 6, bottom: 2),
                                child: Text(
                                    '${continuation ? "LINKED" : "2-POLE"} • ${c!.slot} / ${c.slot! + 2}',
                                    style: TextStyle(
                                        color: accent,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold)),
                              ),
                            const SizedBox(height: 4),
                            Text(
                                c == null
                                    ? 'Empty space'
                                    : continuation
                                        ? '↳ ${c.name}'
                                        : c.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: c == null
                                        ? Colors.white54
                                        : Colors.white,
                                    fontWeight: FontWeight.w600)),
                            if (c != null)
                              Text(
                                  continuation
                                      ? 'Same 2-pole circuit'
                                      : '${c.breaker == null ? "Breaker not set" : "${c.breaker} A${c.breakerSuggested ? " proposed" : ""}"} • ${c.voltage} V circuit\n${_number(c.va)} VA • ${c.amps.toStringAsFixed(2)} A${c.equipmentVolts != null ? " at ${_number(c.equipmentVolts!)} V rated" : " load"}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.white70)),
                          ])),
                  if (paired)
                    Positioned(
                        left: 8,
                        width: 3,
                        top: continuation ? 0 : 10,
                        bottom: continuation ? 10 : 0,
                        child: ColoredBox(color: accent)),
                ]))));
  }

  @override
  Widget build(BuildContext context) => Theme(
      data: panelScheduleTheme(context),
      child: Scaffold(
          appBar: AppBar(
              title: const FittedBox(child: Text('PANEL SCHEDULE')),
              actions: const [LoadCodeButton(), LoadInfoButton()]),
          body: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  key: _viewport,
                  controller: _scroll,
                  padding: const EdgeInsets.all(8),
                  child: Column(children: [
                    Text(
                        _example
                            ? 'EXAMPLE • not your dwelling loads'
                            : 'DRAFT • 120/240 V single phase',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _example ? Colors.orange : Colors.white)),
                    const SizedBox(height: 12),
                    if (_example) ...[
                      const Text(
                          'Balancing demo only — five sample circuits, not a complete dwelling panel. Return to My Schedule to use your worksheet loads.',
                          textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                    ],
                    if (!_example && _schedule.circuits.any((c) => c.assumed))
                      const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text(
                              'Includes planning allowances • review circuit details',
                              style: TextStyle(color: Colors.orange))),
                    if (_loadError) ...[
                      Text(_status,
                          style: const TextStyle(color: Colors.orange)),
                      const SizedBox(height: 8),
                      _action('START NEW FROM CURRENT LOADS', _rebuild),
                      const SizedBox(height: 12)
                    ],
                    if (!_example && _source != widget.sourceFingerprint) ...[
                      const Text(
                          'OLDER SAVED PANEL • Your current worksheet has different equipment or ratings. Rebuild below to include it.',
                          style: TextStyle(color: Colors.orange)),
                      const SizedBox(height: 8),
                      _action('REBUILD FROM CURRENT LOADS', _rebuild),
                      const Text(
                          'Replaces this draft with the current worksheet load groups.'),
                      const SizedBox(height: 12)
                    ],
                    if (_example)
                      _action('RETURN TO MY SCHEDULE', _exampleToggle),
                    if (!_example)
                      ExpansionTile(
                          title: const Text('Balancing example (optional)'),
                          children: [
                            _action('TRY BALANCING EXAMPLE',
                                _loadError ? null : _exampleToggle)
                          ]),
                    const SizedBox(height: 12),
                    DwellingResultGrid(children: [_lineCard(1), _lineCard(2)]),
                    if (_schedule.pendingCount == 0)
                      DwellingResultCard(
                          title: _schedule.placedCount == 0
                              ? 'NO CIRCUITS ASSIGNED'
                              : 'LINE DIFFERENCE • CONNECTED SCENARIO',
                          value:
                              '${_schedule.differenceAmps.toStringAsFixed(2)} A',
                          subtitle:
                              '${_number(_schedule.differenceVa)} VA difference${_schedule.pendingCount > 0 ? " • assigned circuits only" : ""}'),
                    const SizedBox(height: 12),
                    if (_schedule.vaOnlyCount > 0)
                      const Text(
                          'Watts above include known inputs only; VA-only entries are not counted as watts.'),
                    const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                            'Connected branch loads are separate from the dwelling service-demand result.')),
                    Text(
                        '${_schedule.placedCount} of ${_schedule.circuits.length} circuits placed. ${_schedule.pendingCount > 0 ? "Line totals are incomplete until the remaining equipment details are entered." : "Both line totals include every circuit in this draft."}'),
                    const SizedBox(height: 8),
                    const Text(
                        'Positions balance from the entered loads. Breaker ratings are a separate protection choice. Tap a circuit to edit; lock its position to keep it there.'),
                    if (_example) _action('AUTO-BALANCE', _autoBalance),
                    const SizedBox(height: 12),
                    _action(
                        'ADD CIRCUIT', _loadError ? null : () => _edit(null)),
                    const SizedBox(height: 12),
                    InputDecorator(
                        decoration: const InputDecoration(
                            labelText: 'Full-size breaker spaces',
                            border: OutlineInputBorder()),
                        child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                                value: _schedule.spaces,
                                isExpanded: true,
                                items: [
                                  for (final n in panelSpaceOptions)
                                    DropdownMenuItem(
                                        value: n, child: Text('$n spaces'))
                                ],
                                onChanged: _loadError
                                    ? null
                                    : (n) {
                                        if (n == null) return;
                                        try {
                                          _apply(PanelSchedule(
                                              circuits: _schedule.circuits,
                                              spaces: n));
                                        } on ArgumentError {
                                          _message(
                                              'Move occupied circuits out of the removed spaces before shrinking this panel.');
                                        }
                                      }))),
                    const SizedBox(height: 12),
                    Text(
                        '${_schedule.placedCount} assigned • ${_schedule.pendingCount} unassigned • ${_schedule.missingBreakers} breaker ratings not set',
                        textAlign: TextAlign.center),
                    if (_schedule.pendingCount > 0) ...[
                      const SizedBox(height: 12),
                      DwellingResultCard(
                          title: 'UNASSIGNED LOADS',
                          value: '${_schedule.pendingCount}',
                          color: Colors.orange,
                          subtitle:
                              '${_number(_schedule.unassignedVa)} VA excluded from the line totals. Review voltage and split load groups into actual circuits.'),
                      for (final c
                          in _schedule.circuits.where((c) => c.slot == null))
                        ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(c.name),
                            subtitle: Text(
                                '${_number(c.va)} VA • ${c.voltage == null ? "Equipment voltage is missing from the appliance entry" : "${c.voltage} V • ${c.amps.toStringAsFixed(2)} A load • panel has no compatible free space"}${c.breakerSuggested ? " • ${c.breaker} A proposed" : ""}${c.assumed ? " • planning" : ""}'),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: _loadError ? null : () => _edit(c)),
                    ],
                    const SizedBox(height: 16),
                    const Text('BREAKER POSITIONS',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                            'Left / right are breaker positions, not L1 / L2. Both columns alternate L1, L2 down the rows. A 2-pole breaker spans both lines.',
                            textAlign: TextAlign.center)),
                    const SizedBox(height: 8),
                    for (var row = 0; row < _schedule.spaces ~/ 2; row++) ...[
                      IntrinsicHeight(
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                            Expanded(child: _slot(row * 2 + 1)),
                            const SizedBox(width: 12),
                            Expanded(child: _slot(row * 2 + 2)),
                          ])),
                      Row(children: [
                        Expanded(child: _pairBridge(row * 2 + 1)),
                        const SizedBox(width: 12),
                        Expanded(child: _pairBridge(row * 2 + 2)),
                      ]),
                    ],
                    ExpansionTile(
                        title: const Text('What these totals mean'),
                        tilePadding: EdgeInsets.zero,
                        children: [
                          const Text(
                              'Imported entries are planning load groups, not verified circuit assignments. Motor allowances and Other Calculated Demand are not copied as circuits; add the actual connected special-load circuits where needed.'),
                          const SizedBox(height: 8),
                          const Text(
                              'Auto-Balance suggests positions for movable 120 V circuits to reduce VA/current difference. Two-pole 240 V circuits occupy two vertical spaces on the same side and are allocated equally to both lines. Lock an existing position to keep it. Verify the actual panel bus layout.'),
                          const SizedBox(height: 8),
                          const Text(
                              'This is an all-connected-load planning scenario, including both heating and cooling if both are listed. It applies no service demand factors, motor protection rules or automatic breaker/wire sizing. Mixed-voltage 2-pole loads use an equal-allocation assumption. Shared-neutral circuits and tandems are not modeled. The line difference is not a code-calculated neutral size.'),
                          if (_sourceVa != null)
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                    'Source service worksheet demand: ${_number(_sourceVa!)} VA (separate calculation).')),
                        ]),
                    _action('SAVE SCHEDULE',
                        _example || _loadError ? null : _persist),
                    const SizedBox(height: 8),
                    Text(_status,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 12),
                  ])),
          bottomNavigationBar: ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * .24),
              child: const SingleChildScrollView(
                  child: JobBoardInfoBar(
                      text:
                          'Hold and drag a circuit onto any highlighted space, occupied or empty. Other circuits make room; 2-pole circuits stay together. Drag an empty space to move a gap, including toward the bottom. Line totals update and changes save on this phone. Tap a circuit to edit or unlock.')))));
}
