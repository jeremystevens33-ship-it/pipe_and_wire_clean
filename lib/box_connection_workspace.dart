import 'box_app_dialog.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'box_interior_models.dart';
import 'box_connection_plan.dart';
import 'box_conductor_uses.dart';
import 'circuit_phase_colors.dart';
import 'box_pipe_setup_dialog.dart';
import 'collapsible_tips_bar.dart';
import 'box_panel_name_field.dart';
import 'box_wire_order.dart';
import 'box_splice_layout.dart';
import 'box_neutral_circuit_dialog.dart';
import 'box_device.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/gestures.dart';

class BoxWorkspaceController {
  VoidCallback? finish, cancel;
  VoidCallback? reset;
  VoidCallback? fit;
  VoidCallback? clearSelection;
  Future<Uint8List?> Function()? capture;
  bool editing = false;
  final guidance = ValueNotifier<String>(
      'Set up a pipe below, or tap two matching wire ends to splice.');
}

class BoxConnectionWorkspace extends StatefulWidget {
  const BoxConnectionWorkspace(
      {super.key,
      required this.pipes,
      required this.deviceCount,
      required this.statusColor,
      required this.onPipeTap,
      this.plan,
      this.controller,
      this.onSaved,
      this.onDraftChanged,
      this.onEditingChanged,
      this.allowDevices = true,
      this.fillAvailableSpace = false});
  final bool allowDevices;
  final List<BoxInteriorPipe> pipes;
  final int deviceCount;
  final Color statusColor;
  final BoxConnectionPlan? plan;
  final BoxWorkspaceController? controller;
  final ValueChanged<BoxConnectionDraft>? onSaved;
  final VoidCallback? onDraftChanged;
  final ValueChanged<bool>? onEditingChanged;
  final ValueChanged<BoxInteriorPipe> onPipeTap;
  final bool fillAvailableSpace;
  @override
  State<BoxConnectionWorkspace> createState() => _BoxConnectionWorkspaceState();
}

class _End {
  _End(this.id, this.code, this.pipe, this.pipeIndex, this.wire, this.order);
  final String id, code;
  final BoxInteriorPipe pipe;
  final int pipeIndex;
  final int order;
  final BoxInteriorWire wire;
}

class _Port {
  _Port(this.end, this.from, this.tip);
  final _End end;
  final Offset from, tip;
}

_Port _nearestEndpoint(_Port hit, Offset localPosition, List<_Port> ports) {
  // End controls deliberately remain finger-sized. At a fitted zoom they can
  // overlap; use the actual pointer position rather than the topmost control.
  final point = hit.tip + localPosition - const Offset(40, 20);
  return ports.where((p) => p.end.wire.role != 'G').reduce((a, b) =>
      (a.tip - point).distanceSquared <= (b.tip - point).distanceSquared
          ? a
          : b);
}

List<(_Port, _Port)> _throughPairs(
    List<_Port> ports, BoxConnectionDraft draft) {
  final byId = {for (final p in ports) p.end.id: p};
  final used = <String>{};
  final pairs = <(_Port, _Port)>[];
  for (final port in ports) {
    final choice = draft.uses[port.end.id];
    final peer = byId[choice?.partnerId];
    if (choice?.use != BoxConductorUse.pullThrough ||
        peer == null ||
        used.contains(port.end.id) ||
        draft.uses[peer.end.id]?.use != BoxConductorUse.pullThrough ||
        draft.uses[peer.end.id]?.partnerId != port.end.id ||
        peer.end.wire.matchKey != port.end.wire.matchKey ||
        peer.end.pipe.id == port.end.pipe.id) {
      continue;
    }
    used.addAll([port.end.id, peer.end.id]);
    pairs.add((port, peer));
  }
  return pairs;
}

double _throughClearance(List<_Port> ports, BoxConnectionDraft draft) {
  final count = _throughPairs(ports, draft).length;
  return count == 0 ? 0 : 8 + count * 8.0;
}

Color _wireColor(_End end, BoxConnectionDraft draft) {
  if (end.wire.role == 'G') return end.wire.color;
  if (end.wire.role == 'N') {
    return draft.system == CircuitColorSystem.highVoltage
        ? const Color(0xFFBDBDBD)
        : const Color(0xFFF1F1F1);
  }
  for (final link in draft.deviceLinks) {
    if (draft.deviceKinds[link.device] == BoxDeviceKind.switchDevice &&
        link.wireId == end.id && link.switchLegColor != null) {
      return link.switchLegColor!;
    }
  }
  final manual = draft.colors[end.id];
  if (manual != null) return Color(manual);
  final circuits = (draft.circuits[end.id]?.toList() ?? [])..sort();
  return circuits.isEmpty
      ? end.wire.color
      : circuitPhaseColor(draft.system, circuits.first);
}

class _Junction {
  _Junction(this.members, this.point, this.label,
      {this.ground = false, this.through = false});
  final List<_Port> members;
  final Offset point;
  final String label;
  final bool ground;
  final bool through;
  String get id => (members.map((p) => p.end.id).toList()..sort()).join('|');
}

Rect _junctionHitRect(_Junction node, List<_Junction> nodes) {
  var height = 44.0;
  for (final other in nodes) {
    if (other.id == node.id || (other.point.dx - node.point.dx).abs() > 44) {
      continue;
    }
    height = math.min(height, (other.point.dy - node.point.dy).abs() - 1);
  }
  return Rect.fromCenter(
      center: node.point, width: 44, height: height.clamp(8, 44));
}

List<_Junction> _junctions(
    List<_Port> ports, BoxConnectionDraft draft, Size size) {
  final byId = {for (final port in ports) port.end.id: port};
  final groups = [
    for (final ids in draft.splices)
      ids
          .map((id) => byId[id])
          .whereType<_Port>()
          .where((p) => p.end.wire.role != 'G')
          .toList()
  ]..removeWhere((group) => group.length < 2);
  // Direct device wires terminate at their endpoint dots. Only actual
  // multi-wire splices receive a junction in the middle of the box.
  // Give each splice its own pair of vertical lanes; never share a trunk.
  final result = <_Junction>[];
  final roleCounts = <String, int>{};
  for (var i = 0; i < groups.length; i++) {
    final members = groups[i];
    final circuits = (draft.circuits[members.first.end.id]?.toList() ?? [])
      ..sort();
    final role = members.first.end.wire.role;
    final number = roleCounts.update(role, (n) => n + 1, ifAbsent: () => 1);
    final label = circuits.isEmpty ? '$role$number' : circuits.join('/');
    final preferredY =
        members.fold<double>(0, (sum, p) => sum + p.tip.dy) / members.length;
    result.add(_Junction(members, Offset(size.width / 2, preferredY), label));
  }
  // Creation order is not layout order: a circuit assigned last can still sit
  // beside its top-row endpoints. Keep fallback H/N labels with their groups.
  result.sort((a, b) {
    final y = a.point.dy.compareTo(b.point.dy);
    return y != 0 ? y : a.id.compareTo(b.id);
  });
  final positions =
      arrangeBoxSplices(result.map((n) => n.point.dy).toList(), size.height);
  for (var i = 0; i < result.length; i++) {
    final n = result[i];
    result[i] = _Junction(n.members, Offset(n.point.dx, positions[i]), n.label);
  }
  final grounds = ports.where((p) => p.end.wire.role == 'G').toList();
  if (grounds.isNotEmpty) {
    result.add(_Junction(grounds, Offset(size.width - 48, size.height - 38),
        draft.groundBar ? 'GB' : 'G',
        ground: true));
  }
  return result;
}

class _BoxConnectionWorkspaceState extends State<BoxConnectionWorkspace> {
  final _fallback = BoxConnectionPlan();
  final _printBoundary = GlobalKey();
  final _zoom = TransformationController();
  final _selected = <String>{};
  final _undo = <BoxConnectionDraft>[];
  final _redo = <BoxConnectionDraft>[];
  late BoxConnectionDraft _draft;
  BoxConnectionDraft? _selectionBase;
  Map<String, int>? _editingOrder;
  bool _editing = false, _fitted = false;
  bool _byColor = true;
  String? _focusedSplice;
  _Junction? _reviewedSplice;
  _GridPainter? _hitDrawing;
  String _guide =
      'Set up a pipe below, or tap two matching wire ends to splice.';
  String get _message => _guide;
  set _message(String value) {
    _guide = value;
    widget.controller?.guidance.value = value;
  }

  String? _pipeId;
  int _step = 0;
  bool _through = false;
  int _page = 0;
  int _devicePage = 0;
  bool get _devicesEnabled => widget.allowDevices && widget.deviceCount > 0;
  List<double>? _restoreZoom;
  Size _viewport = Size.zero;
  double _sceneHeight = 360;
  double _gestureScale = 1;
  double _gestureAnchorY = 0;
  BoxConnectionPlan get _plan => widget.plan ?? _fallback;
  List<_End> get _ends {
    final result = <_End>[];
    for (var p = 0; p < widget.pipes.length; p++) {
      final pipe = widget.pipes[p];
      final counts = <String, int>{};
      for (var w = 0; w < pipe.wires.length; w++) {
        final wire = pipe.wires[w];
        final number =
            counts.update(wire.role, (n) => n + 1, ifAbsent: () => 1);
        result.add(_End(wire.id.isEmpty ? '${pipe.id}:$w' : wire.id,
            'P${p + 1}-${wire.role}$number', pipe, p, wire, w));
      }
    }
    return result;
  }

  BoxConnectionDraft _read() {
    final ids = _ends.map((end) => end.id).toSet();
    return BoxConnectionDraft(
        uses: {
          for (final end in _ends)
            end.id: BoxConductorChoice(end.wire.use, end.wire.partnerId)
        },
        circuits: {
          for (final entry in _plan.circuits.entries)
            if (ids.contains(entry.key)) entry.key: Set.of(entry.value)
        },
        splices: [for (final group in _plan.splices) group.intersection(ids)]
          ..removeWhere((group) => group.length < 2),
        system: _plan.system,
        colors: {
          for (final e in _plan.colors.entries)
            if (ids.contains(e.key)) e.key: e.value
        },
        panels: {
          for (final e in _plan.panels.entries)
            if (ids.contains(e.key)) e.key: e.value
        },
        groundBar: _plan.groundBar,
        showDevices: _plan.showDevices,
        deviceKinds: Map.of(_plan.deviceKinds),
        deviceLinks: List.of(_plan.deviceLinks));
  }

  @override
  void initState() {
    super.initState();
    _draft = _read();
    if (_plan.workingDraft != null) {
      _draft = _plan.workingDraft!.copy();
      _editing = true;
    }
    _pipeId = _plan.selectedPipe;
    if (!widget.pipes.any((p) => p.id == _pipeId)) _pipeId = null;
    _step = _plan.workflowStep;
    _page = _plan.workflowPage;
    _byColor = _plan.byColor;
    _guide = _plan.hint ?? _guide;
    _restoreZoom = _plan.zoom;
    _selected.addAll(
        _plan.selectedEnds.intersection(_ends.map((e) => e.id).toSet()));
    _undo.addAll(_plan.undo.map((d) => d.copy()));
    _redo.addAll(_plan.redo.map((d) => d.copy()));
    _syncInventory();
    _attachController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller?.guidance.value = _message;
    });
  }

  void _attachController() {
    widget.controller?.clearSelection = () {
      setState(() {
        _discardSelectionPreview();
        _selected.clear();
      });
      _rememberDraft();
    };
    widget.controller?.finish = _finish;
    widget.controller?.cancel = _cancel;
    widget.controller?.reset = _resetSketch;
    widget.controller?.fit = () => setState(() {
          _restoreZoom = null;
          _fitted = false;
        });
    widget.controller?.editing = _editing;
    widget.controller?.capture = () async {
      final boundary = _printBoundary.currentContext?.findRenderObject();
      if (boundary is! RenderRepaintBoundary || boundary.debugNeedsPaint) {
        return null;
      }
      final image = await boundary.toImage(pixelRatio: 2);
      try {
        return (await image.toByteData(format: ui.ImageByteFormat.png))
            ?.buffer
            .asUint8List();
      } finally {
        image.dispose();
      }
    };
  }

  @override
  void didUpdateWidget(covariant BoxConnectionWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    _attachController();
    if (!_editing) _draft = _read();
    if (_editing) {
      // Wire-details saves can change conductor use while this workspace is
      // retained behind the Details tab. Refresh those authoritative changes.
      final oldWires = {
        for (final pipe in oldWidget.pipes)
          for (final wire in pipe.wires) wire.id: wire
      };
      final changed = {
        for (final end in _ends)
          if (oldWires[end.id] != null &&
              (oldWires[end.id]!.use != end.wire.use ||
                  oldWires[end.id]!.partnerId != end.wire.partnerId))
            end.id: BoxConductorChoice(end.wire.use, end.wire.partnerId)
      };
      if (changed.isNotEmpty) {
        for (final draft in [_draft, if (_selectionBase != null) _selectionBase!]) {
          draft.disconnect(changed.keys.toSet(), detachDevices: false);
          draft.uses.addAll(changed);
        }
        _plan.workingDraft = (_selectionBase ?? _draft).copy();
      }
    }
    _syncInventory();
  }

  void _syncInventory() {
    final live = _ends.map((e) => e.id).toSet();
    if (_reviewedSplice?.members.any((p) => !live.contains(p.end.id)) == true) {
      _reviewedSplice = null;
      _focusedSplice = null;
    }
    final removed = _draft.uses.keys.where((id) => !live.contains(id)).toSet();
    _draft.disconnect(removed);
    _draft.uses.removeWhere((id, _) => !live.contains(id));
    _selected.removeWhere((id) => !live.contains(id));
    for (final end in _ends) {
      _draft.uses.putIfAbsent(
          end.id, () => BoxConductorChoice(end.wire.use, end.wire.partnerId));
    }
    _pruneDevices();
    if (_pipeId != null && !widget.pipes.any((p) => p.id == _pipeId)) {
      _pipeId = null;
      _page = 0;
      _step = 2;
    }
  }

  @override
  void dispose() {
    _plan.workingDraft = _editing ? (_selectionBase ?? _draft).copy() : null;
    _plan.selectedPipe = _pipeId;
    _plan.workflowStep = _step;
    _plan.workflowPage = _page;
    _plan.byColor = _byColor;
    _plan.hint = _message;
    _plan.zoom = _zoom.value.storage.toList();
    _plan.selectedEnds = _selectionBase == null ? Set.of(_selected) : {};
    _plan.undo = _undo.map((d) => d.copy()).toList();
    _plan.redo = _redo.map((d) => d.copy()).toList();
    widget.controller?.finish = null;
    widget.controller?.cancel = null;
    widget.controller?.reset = null;
    widget.controller?.fit = null;
    widget.controller?.clearSelection = null;
    widget.controller?.capture = null;
    _zoom.dispose();
    super.dispose();
  }

  void _holdWireOrder() {
    final visible = _hitDrawing?.ports;
    _editingOrder ??= visible == null
        ? null
        : {for (var i = 0; i < visible.length; i++) visible[i].end.id: i};
  }

  void _begin() {
    _holdWireOrder();
    setState(() {
      _selectionBase = null;
      _draft = _read();
      _editing = true;
      _selected.clear();
      _message =
          'Choose colors or circuits, then tap the pipe you want to set up.';
    });
    widget.controller?.editing = true;
    widget.onEditingChanged?.call(true);
  }

  void _finish() {
    if (!_editing) return;
    _discardSelectionPreview();
    _editingOrder = null;
    _plan.system = _draft.system;
    _plan.circuits = {
      for (final entry in _draft.circuits.entries)
        entry.key: Set.of(entry.value)
    };
    _plan.splices = [for (final group in _draft.splices) Set.of(group)];
    _plan.colors = Map.of(_draft.colors);
    _plan.panels = Map.of(_draft.panels);
    _plan.groundBar = _draft.groundBar;
    _plan.showDevices = _draft.showDevices;
    _plan.deviceKinds = Map.of(_draft.deviceKinds);
    _plan.deviceLinks = List.of(_draft.deviceLinks);
    _plan.workingDraft = null;
    widget.onSaved?.call(_draft.copy());
    setState(() {
      _editing = false;
      _selected.clear();
      _focusedSplice = null;
      _restoreZoom = null;
      _fitted = false;
      _message =
          'Saved and arranged. Tap a wire to connect, or Back for pipe setup.';
      _through = false;
    });
    widget.controller?.editing = false;
    widget.onEditingChanged?.call(false);
  }

  void _cancel() {
    setState(() {
      _editingOrder = null;
      _selectionBase = null;
      _draft = _read();
      _undo.clear();
      _redo.clear();
      _editing = false;
      _selected.clear();
      _message = 'Changes cancelled. Choose a pipe to start again.';
      _through = false;
      _step = 2;
      _page = 0;
    });
    _plan.workingDraft = null;
    _rememberDraft();
    widget.controller?.editing = false;
    widget.onEditingChanged?.call(false);
  }

  void _change(VoidCallback action, String message,
      {bool connectSelection = false}) {
    setState(() {
      if (!connectSelection) _discardSelectionPreview();
      _undo.add((_selectionBase ?? _draft).copy());
      _selectionBase = null;
      _redo.clear();
      action();
      _pruneDevices();
      _message = message;
      _selected.clear();
      _through = false;
    });
    _rememberDraft();
  }

  void _toggleDevices() {
    setState(() {
      _draft.showDevices = !_draft.showDevices;
      _selectionBase?.showDevices = _draft.showDevices;
      _plan.showDevices = _draft.showDevices;
      _fitted = false;
      _message = _draft.showDevices
          ? 'Device shown. Tap it to change the symbol.'
          : 'Device hidden. Show device restores it and its connections.';
    });
    _rememberDraft();
  }

  void _pruneDevices() {
    _draft.pruneDevices(
        _ends.map((e) => e.id).toSet(),
        _ends.where((e) => e.wire.role == 'G').map((e) => e.id).toSet(),
        widget.deviceCount);
    _devicePage =
        _devicePage.clamp(0, math.max(0, (widget.deviceCount - 1) ~/ 4));
  }

  Future<void> _connectDevice([Set<String>? source]) async {
    if (!_devicesEnabled) return;
    final ids = Set<String>.of(source ?? _selected);
    if (ids.isEmpty) {
      _tell('Select one wire end or tap a splice point first.');
      return;
    }
    if (!_editing) _begin();
    final ends = _ends.where((e) => ids.contains(e.id)).toList();
    final grounds = ends.isNotEmpty && ends.every((e) => e.wire.role == 'G');
    final groups = _draft.splices.where((g) => g.containsAll(ids)).toList();
    final pigtail = grounds || groups.isNotEmpty;
    if (!pigtail && ids.length != 1) {
      _tell(
          'Choose one wire end, or an existing splice, to connect to a device.');
      return;
    }
    final members = grounds
        ? _ends.where((e) => e.wire.role == 'G').map((e) => e.id).toSet()
        : groups.isNotEmpty
            ? groups.first
            : ids;
    final anchor = (members.toList()..sort()).first;
    if (!pigtail &&
        _draft.uses[anchor]?.use != BoxConductorUse.spliceOrTermination) {
      _tell(
          'Disconnect this pass-through or change its loop use before terminating it at a device.');
      return;
    }
    final choice =
        await chooseBoxDevice(context, widget.deviceCount, _draft.deviceKinds,
            allowSwitchLeg: !pigtail && ends.every((e) => e.wire.role == 'H'),
            initialSwitchLeg: _draft.deviceLinks
                .where((l) => l.wireId == anchor).firstOrNull?.switchLeg ?? 0);
    if (!mounted || choice == null) return;
    _change(() {
      _page = 1;
      _draft.showDevices = true;
      _draft.deviceKinds[choice.$1] = choice.$2;
      _draft.deviceLinks.removeWhere(
          (l) => l.wireId == anchor && (!pigtail || l.device == choice.$1));
      _draft.deviceLinks
          .add(BoxDeviceLink(choice.$1, anchor, pigtail: pigtail,
              switchLeg: choice.$3));
      _devicePage = choice.$1 ~/ 4;
    }, '${pigtail ? 'Pigtail' : 'Wire'} connected to D${choice.$1 + 1}. Done saves.',
        connectSelection: true);
  }

  Future<void> _editDevice(int index) async {
    var kind = _draft.deviceKinds[index] ?? BoxDeviceKind.light;
    final removed = <BoxDeviceLink>{};
    final links = _draft.deviceLinks.where((l) => l.device == index).toList();
    final result = await showDialog<(BoxDeviceKind, bool)>(
        context: context,
        builder: (dialog) => StatefulBuilder(
            builder: (dialog, update) => BoxAppDialog(
                  title: Text('Device ${index + 1}',
                      style: const TextStyle(color: Colors.white)),
                  scrollable: true,
                  content: SizedBox(
                      width: 320,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        DropdownButton<BoxDeviceKind>(
                            key: const ValueKey('box-device-edit-kind'),
                            isExpanded: true,
                            value: kind,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 16),
                            dropdownColor: const Color(0xFF303030),
                            items: [
                              for (final type in BoxDeviceKind.values)
                                DropdownMenuItem(
                                    value: type, child: Text(type.label))
                            ],
                            onChanged: (v) => update(() => kind = v!)),
                        if (links.where((l) => !removed.contains(l)).isEmpty)
                          const Text('No connections yet.',
                              style: TextStyle(color: Colors.white70)),
                        for (final link
                            in links.where((l) => !removed.contains(l)))
                          ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                  '${link.pigtail ? 'Inside-only pigtail · adds 0' : 'Direct pipe wire · counts once'} · ${_ends.firstWhere((e) => e.id == link.wireId).code}'
                                  '${kind == BoxDeviceKind.switchDevice && link.switchLeg > 0 ? '\n${link.switchLegLabel}' : ''}',
                                  style: const TextStyle(color: Colors.white)),
                              trailing: IconButton(
                                  tooltip: 'Disconnect from device',
                                  icon: const Icon(Icons.link_off,
                                      color: Colors.white),
                                  onPressed: () =>
                                      update(() => removed.add(link)))),
                        if (kind == BoxDeviceKind.switchDevice)
                          const Text(
                              'Switch: add the line and outgoing switch-leg wire to their actual pipes. Connect each wire end to this switch. Both pipe wires count once; an inside-only pigtail adds no conductor allowance.',
                              key: ValueKey('box-switch-wire-counting'),
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 13)),
                        const Text(
                            'The device/yoke allowance is separate and is set in Details.',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 13)),
                      ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialog),
                        child: const Text('Cancel')),
                    TextButton(
                        key: const ValueKey('box-device-edit-hide'),
                        onPressed: () => Navigator.pop(dialog, (kind, false)),
                        child: const Text('Hide device')),
                    TextButton(
                        key: const ValueKey('box-device-edit-save'),
                        onPressed: () => Navigator.pop(dialog, (kind, true)),
                        child: const Text('Apply'))
                  ],
                )));
    if (!mounted || result == null) return;
    if (!_editing) _begin();
    _change(() {
      _page = 1;
      _draft.deviceKinds[index] = result.$1;
      _draft.showDevices = result.$2;
      _draft.deviceLinks.removeWhere(removed.contains);
      _fitted = false;
    },
        result.$2
            ? 'Device updated. Done saves.'
            : 'Device hidden. Tap Show device to restore it.');
  }

  void _rememberDraft() {
    _plan.workingDraft = _editing ? (_selectionBase ?? _draft).copy() : null;
    _plan.selectedPipe = _pipeId;
    _plan.workflowStep = _step;
    _plan.workflowPage = _page;
    _plan.byColor = _byColor;
    _plan.hint = _message;
    _plan.selectedEnds = _selectionBase == null ? Set.of(_selected) : {};
    _plan.undo = List.of(_undo);
    _plan.redo = List.of(_redo);
    widget.onDraftChanged?.call();
  }

  void _tell(String message) => setState(() => _message = message);
  String _circuitKey(String id) =>
      ((_draft.circuits[id] ?? {}).toList()..sort()).join(',');

  String _groupKey(_End end) =>
      '${end.wire.role}|${_draft.panels[end.id]?.trim().toLowerCase() ?? ''}|'
      '${_circuitKey(end.id).isNotEmpty ? 'c${_circuitKey(end.id)}' : 'color${_draft.colors[end.id] ?? ''}'}';

  Future<void> _setupPipe(BoxInteriorPipe pipe) async {
    if (!_editing) _begin();
    _discardSelectionPreview();
    _selected.clear();
    setState(() {
      _pipeId = pipe.id;
      _step = 2;
      _message =
          'Set this pipe’s ${_byColor ? 'colors' : 'circuits'}, then tap Apply.';
    });
    final result = await showBoxPipeSetup(
        context,
        pipe.label,
        [
          for (final e in _ends.where((e) => e.pipe.id == pipe.id))
            (id: e.id, code: e.code, role: e.wire.role)
        ],
        _draft,
        _byColor,
        chooseMethod: false);
    if (!mounted) return;
    if (result == null) {
      _tell('Tap Set up to edit this pipe, or choose another pipe.');
      return;
    }
    _change(() {
      _draft = result.$1;
      _editingOrder = null;
      _byColor = result.$2;
      _step = 3;
      _page = 1;
    }, 'Tap a configured wire, then its matching wire in another pipe.');
  }

  void _discardSelectionPreview() {
    final base = _selectionBase;
    if (base == null) return;
    _draft.circuits = {
      for (final e in base.circuits.entries) e.key: Set.of(e.value)
    };
    _draft.colors = Map.of(base.colors);
    _draft.panels = Map.of(base.panels);
    _selectionBase = null;
  }

  bool _stageMatchingEnd(_End source, _End target) {
    if (target.wire.role == 'G') return true;
    final hasSource = _circuitKey(source.id).isNotEmpty ||
        _draft.colors.containsKey(source.id);
    final hasTarget = _circuitKey(target.id).isNotEmpty ||
        _draft.colors.containsKey(target.id);
    if (!hasSource && hasTarget) return _stageMatchingEnd(target, source);
    if (!hasSource || _groupKey(source) == _groupKey(target)) return true;
    final sourcePanel = (_draft.panels[source.id] ?? '').trim().toLowerCase();
    final targetPanel = (_draft.panels[target.id] ?? '').trim().toLowerCase();
    final samePanel = sourcePanel.isEmpty ||
        targetPanel.isEmpty ||
        sourcePanel == targetPanel;
    if (target.wire.role == 'N' && source.wire.role == 'N' && hasTarget) {
      return true;
    }
    final loose =
        _draft.uses[target.id]?.use == BoxConductorUse.spliceOrTermination &&
            !_draft.splices.any((g) => g.contains(target.id)) &&
            !_draft.deviceLinks.any((l) => l.wireId == target.id);
    if (!samePanel || (!loose && hasTarget)) {
      _message =
          'Different panel or connected circuit. Tap blank space to start another selection.';
      return false;
    }
    _selectionBase ??= _draft.copy();
    _draft.circuits[target.id] = Set.of(_draft.circuits[source.id] ?? {});
    _draft.panels[target.id] = _draft.panels[source.id] ?? '';
    if (_draft.colors.containsKey(source.id)) {
      _draft.colors[target.id] = _draft.colors[source.id]!;
    } else {
      _draft.colors.remove(target.id);
    }
    _draft.propagateMetadata({target.id});
    return true;
  }

  void _rebuildSelectionPreview() {
    final sources = <String, _End>{};
    for (final id in _selected) {
      final end = _ends.firstWhere((e) => e.id == id);
      final source = sources[end.wire.role];
      if (source == null) {
        sources[end.wire.role] = end;
      } else {
        _stageMatchingEnd(source, end);
      }
    }
  }

  void _selectEnd(_End end) {
    if (!_editing) _begin();
    _holdWireOrder();
    setState(() {
      _focusedSplice = null;
      _reviewedSplice = null;
      if (_selected.remove(end.id)) {
        _discardSelectionPreview();
        _rebuildSelectionPreview();
        _message = _selected.isEmpty
            ? 'Tap a configured wire to start a connection.'
            : 'Tap the matching wire in another pipe.';
        return;
      }
      final sources = _selected
          .map((id) => _ends.firstWhere((e) => e.id == id))
          .where((e) => e.wire.role == end.wire.role);
      if (sources.isNotEmpty && !_stageMatchingEnd(sources.first, end)) return;
      _selected.add(end.id);
      _page = 1;
      _step = _selected.length < 2 ? 4 : 5;
      _message = _selected.length < 2
          ? 'Tap the matching wire in another pipe'
          : _selectionBase != null
              ? 'Preview only. Tap Splice or Pass through to keep it; tap blank space to cancel.'
              : 'Tap ${_through ? 'Pass through' : 'Splice'} to connect these ends. Done saves your changes.';
    });
    _rememberDraft();
  }

  Future<void> _showJunction(_Junction node) async {
    setState(() {
      _discardSelectionPreview();
      _focusedSplice = node.id;
      _selected.clear();
      _message =
          'Highlighted this connection and its wire ends. Tap blank space to show all wires.';
    });
    final oldScale = _zoom.value.storage[5];
    final oldY = _zoom.value.storage[13];
    final points = [...node.members.map((p) => p.tip), node.point]
        .map((p) => Offset(p.dx, (p.dy - oldY) / oldScale))
        .toList();
    final minY = points.map((p) => p.dy).reduce(math.min);
    final maxY = points.map((p) => p.dy).reduce(math.max);
    if (!node.ground) {
      final scale = ((_viewport.height - 64) / (maxY - minY + 64))
          .clamp(.25, 2.5)
          .toDouble();
      _setVerticalView(scale, _viewport.height / 2 - (minY + maxY) / 2 * scale);
    }
    setState(() => _reviewedSplice = node);
  }

  void _reviewWire(String id, List<_Port> ports, List<_Junction> nodes) {
    final port = ports.firstWhere((p) => p.end.id == id);
    for (final node in nodes) {
      if (node.members.any((p) => p.end.id == id)) {
        _showJunction(node);
        return;
      }
    }
    final choice = _draft.uses[id];
    final peers = ports.where((p) => p.end.id == choice?.partnerId).toList();
    final through =
        choice?.use == BoxConductorUse.pullThrough && peers.isNotEmpty;
    _showJunction(_Junction([port, if (through) peers.first], port.tip,
        _circuitKey(id).isEmpty ? port.end.code : _circuitKey(id),
        through: through));
  }

  void _closeJunction() => setState(() {
        _reviewedSplice = null;
        _focusedSplice = null;
      });

  Widget _junctionDetails(_Junction node) => Container(
      key: const ValueKey('box-splice-details'),
      height: math.min(210, MediaQuery.sizeOf(context).height * .27),
      margin: const EdgeInsets.fromLTRB(4, 2, 4, 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF414548), Color(0xFF24292C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
          border: Border.all(color: Colors.white60),
          borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child: SingleChildScrollView(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
              Text(
                  node.ground
                      ? 'Grounds'
                      : '${node.through ? 'Pass-through' : node.members.first.end.wire.role == 'N' ? 'Neutral connection' : node.members.length == 1 ? 'Wire' : 'Splice'} · ${node.label}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
              Text(
                  node.through
                      ? 'One unbroken wire passes between these pipes. No splice is made here.'
                      : node.members.first.end.wire.role == 'N'
                          ? (_draft.circuits[node.members.first.end.id]
                                      ?.isNotEmpty ==
                                  true
                              ? '${(_draft.circuits[node.members.first.end.id]?.length ?? 0) > 1 ? 'Shared neutral for circuits' : 'Neutral for circuit'} ${boxCircuitList(_draft.circuits[node.members.first.end.id] ?? {})}. '
                                  'The listed pipe ends join at this connection.'
                              : 'Neutral connection. Assign circuits to identify which circuits it serves.')
                          : node.members.length == 1
                              ? (_draft.deviceLinks.any((l) =>
                                      l.wireId == node.members.first.end.id)
                                  ? 'This wire terminates at the device below.'
                                  : 'This wire has no connection assigned in this box.')
                              : 'The listed pipe ends are spliced together here.',
                  style: const TextStyle(color: Colors.white70, fontSize: 14)),
              for (final p in node.members)
                Text(
                    '${p.end.code} · ${_draft.panels[p.end.id]?.isNotEmpty == true ? 'Panel ${_draft.panels[p.end.id]} · ' : ''}'
                    '${_circuitKey(p.end.id).isEmpty ? 'No circuit assigned' : '${(_draft.circuits[p.end.id]?.length ?? 0) > 1 ? 'Circuits' : 'Circuit'} ${boxCircuitList(_draft.circuits[p.end.id] ?? {})}'}',
                    style: const TextStyle(color: Colors.white, fontSize: 16)),
              for (final link in _draft.deviceLinks.where(
                  (link) => node.members.any((p) => p.end.id == link.wireId)))
                Text(
                    '${link.pigtail ? 'Pigtail from this splice' : 'Wire from this connection'} → D${link.device + 1} · ${(_draft.deviceKinds[link.device] ?? BoxDeviceKind.light).label}',
                    style: const TextStyle(color: Colors.white, fontSize: 16)),
              if (node.members.length > 1 &&
                  _draft.deviceLinks.any((link) =>
                      link.pigtail &&
                      node.members.any((p) => p.end.id == link.wireId)))
                const Text(
                    'The pipe-to-pipe splice continues onward; the device branches from the same point.',
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
            ]))),
        Row(spacing: 4, children: [
          if (node.ground)
            Expanded(
                child: Wrap(spacing: 4, children: [
              _button('Splice', () {
                _closeJunction();
                if (!_editing) _begin();
                _change(() => _draft.groundBar = false,
                    'Ground splice · Done saves');
              }),
              _button('Ground bar', () {
                _closeJunction();
                if (!_editing) _begin();
                _change(() => _draft.groundBar = true,
                    'Ground bar shown · Done saves');
              }),
            ]))
          else
            Expanded(
                child: _button('Circuit / panel', () {
              _closeJunction();
              if (!_editing) _begin();
              setState(() {
                _page = 1;
                _selected.addAll(node.members.map((p) => p.end.id));
              });
              _assign();
            })),
          if (_devicesEnabled)
            Expanded(
                child: _button('Connect to device', () {
              _closeJunction();
              _connectDevice(node.members.map((p) => p.end.id).toSet());
            }, key: 'box-splice-connect-device')),
          Expanded(child: _button('Close', _closeJunction)),
        ]),
      ]));

  Future<void> _chooseColor() async {
    final hots = _ends
        .where((e) => _selected.contains(e.id) && e.wire.role == 'H')
        .toList();
    if (hots.isEmpty) {
      _tell('Select a hot wire to choose its color');
      return;
    }
    final color = await showDialog<int>(
        context: context,
        builder: (context) => SimpleDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                    side: const BorderSide(color: Colors.white60)),
                backgroundColor: const Color(0xFF242424),
                title: const Text('Wire color',
                    style: TextStyle(color: Colors.white)),
                children: [
                  for (final c in boxHotColors.entries.where((entry) =>
                      (_draft.system == CircuitColorSystem.lowVoltage
                              ? lowVoltagePhaseColors
                              : highVoltagePhaseColors)
                          .any((color) => color.toARGB32() == entry.key)))
                    SimpleDialogOption(
                        onPressed: () => Navigator.pop(context, c.key),
                        child: Text(c.value,
                            style: const TextStyle(color: Colors.white)))
                ]));
    if (!mounted || color == null) return;
    setState(() {
      _discardSelectionPreview();
      _undo.add(_draft.copy());
      _redo.clear();
      for (final id in _draft.connectedEnds(hots.map((e) => e.id).toSet())) {
        _draft.colors[id] = color;
        _draft.circuits.remove(id);
      }
      _message = 'Tap another hot wire to use this color';
      _pruneDevices();
    });
    _rememberDraft();
  }

  Future<void> _assign() async {
    if (_selected.isEmpty) {
      _tell('Select the wires belonging to a circuit first.');
      return;
    }
    final selectedEnds =
        _ends.where((end) => _selected.contains(end.id)).toList();
    if (selectedEnds.isNotEmpty &&
        selectedEnds.every((end) => end.wire.role == 'N')) {
      await _assignNeutral();
      return;
    }
    final currentNumbers = <int>{
      for (final id in _selected) ...?_draft.circuits[id]
    };
    var number =
        currentNumbers.isEmpty ? 1 : (currentNumbers.toList()..sort()).first;
    final shared = _ends
        .where((end) => _selected.contains(end.id))
        .every((end) => end.wire.role != 'H');
    var append = shared && currentNumbers.length > 1;
    var panel = _draft.panels[_selected.first] ?? '';
    var cancelled = false;
    final returned = await showDialog<(int, bool, String)>(
        context: context,
        builder: (context) => StatefulBuilder(
            builder: (context, update) => BoxAppDialog(
                  title: const Text('Assign circuit',
                      style: TextStyle(color: Colors.white)),
                  content: SizedBox(
                      width: 360,
                      child: ConstrainedBox(
                          constraints: BoxConstraints(
                              maxHeight:
                                  MediaQuery.sizeOf(context).height * .6),
                          child: SingleChildScrollView(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                BoxPanelNameField(
                                    initialValue: panel,
                                    onChanged: (value) => panel = value.trim()),
                                DropdownButton<int>(
                                    key: const ValueKey('box-circuit-number'),
                                    isExpanded: true,
                                    dropdownColor: const Color(0xFF303030),
                                    value: number,
                                    style: const TextStyle(color: Colors.white),
                                    menuMaxHeight: 280,
                                    items: [
                                      const DropdownMenuItem(
                                          value: 0, child: Text('Unassigned')),
                                      for (var n = 1; n <= 42; n++)
                                        DropdownMenuItem(
                                            value: n,
                                            child: Text(
                                                'Circuit $n · Phase ${String.fromCharCode(65 + circuitPhase(n))}'))
                                    ],
                                    onChanged: (value) =>
                                        update(() => number = value ?? 0)),
                                if (shared)
                                  SwitchListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: const Text(
                                          'Add to shared assignment',
                                          style:
                                              TextStyle(color: Colors.white)),
                                      activeThumbColor: Colors.white,
                                      activeTrackColor: const Color(0xFFE53935),
                                      value: append,
                                      onChanged: (value) =>
                                          update(() => append = value)),
                              ])))),
                  actions: [
                    TextButton(
                        onPressed: () {
                          cancelled = true;
                          Navigator.pop(context);
                        },
                        style:
                            TextButton.styleFrom(foregroundColor: Colors.white),
                        child: const Text('Cancel')),
                    TextButton(
                        key: const ValueKey('box-circuit-assign-save'),
                        style:
                            TextButton.styleFrom(foregroundColor: Colors.white),
                        onPressed: () =>
                            Navigator.pop(context, (number, append, panel)),
                        child: const Text('Assign'))
                  ],
                )));
    final result = returned ?? (cancelled ? null : (number, append, panel));
    if (!mounted || result == null) return;
    final selected = _draft.connectedEnds(_selected);
    _change(() {
      for (final id in selected) {
        _draft.panels[id] = result.$3;
        _draft.colors.remove(id);
        _draft.circuits[id] = result.$1 == 0
            ? {}
            : {if (result.$2) ...?_draft.circuits[id], result.$1};
      }
    },
        result.$1 == 0
            ? 'Circuit assignment cleared'
            : 'Circuit ${result.$1} assigned');
  }

  Future<void> _assignNeutral() async {
    final ids = Set<String>.of(_selected);
    final neutrals =
        _ends.where((end) => end.wire.role == 'N').map((end) => end.id).toSet();
    // These are labels on an existing connection. Include its other neutral
    // ends without disconnecting splices or changing a continuous wire's use.
    var previousSize = -1;
    while (previousSize != ids.length) {
      previousSize = ids.length;
      for (final group in _draft.splices) {
        if (group.intersection(ids).isNotEmpty) {
          ids.addAll(group.intersection(neutrals));
        }
      }
      for (final id in ids.toList()) {
        final choice = _draft.uses[id];
        if (choice?.use == BoxConductorUse.pullThrough &&
            choice?.partnerId != null &&
            neutrals.contains(choice!.partnerId) &&
            _draft.uses[choice.partnerId]?.partnerId == id) {
          ids.add(choice.partnerId!);
        }
      }
    }
    final result = await showBoxNeutralCircuits(context,
        circuits: {for (final id in ids) ...?_draft.circuits[id]},
        panel: _draft.panels[ids.first] ?? '');
    if (!mounted || result == null) return;
    _change(() {
      for (final id in ids) {
        _draft.circuits[id] = Set<int>.of(result.$1);
        _draft.panels[id] = result.$2;
        _draft.colors.remove(id);
      }
    },
        result.$1.isEmpty
            ? 'Neutral circuit assignment cleared.'
            : 'Neutral assigned to ${boxCircuitList(result.$1)}. Done saves.');
  }

  void _connect(bool through) {
    final ends = {for (final end in _ends) end.id: end};
    if (_selected.length < 2) {
      _tell('Select at least two wire ends.');
      return;
    }
    if (_selected
        .any((id) => _draft.uses[id]?.use == BoxConductorUse.longLoop)) {
      _tell('Change long-loop entries in Wire details before connecting them.');
      return;
    }
    if (_selected.map((id) => ends[id]!.wire.role).toSet().length > 1 &&
        _selected.any((id) => _circuitKey(id).isEmpty)) {
      _tell('Assign circuits first, or select just one wire role.');
      return;
    }
    final neutralsOnly = _selected.every((id) => ends[id]!.wire.role == 'N');
    final neutralMembers = _draft.connectedEnds(_selected);
    final panels = {
      for (final id in neutralMembers)
        if ((_draft.panels[id] ?? '').trim().isNotEmpty)
          _draft.panels[id]!.trim().toLowerCase()
    };
    if (neutralsOnly && panels.length > 1) {
      _tell(
          'These neutrals have different panel names. Assign the same panel before joining them.');
      return;
    }
    final groups = <String, Set<String>>{};
    for (final id in _selected) {
      final key = neutralsOnly ? 'neutral' : _groupKey(ends[id]!);
      groups.putIfAbsent(key, () => {}).add(id);
    }
    if (through && groups.values.any((ids) => ids.length != 2)) {
      _tell(
          'Pass-through needs two ends per wire, one in each pipe. Deselect the extra ends.');
      return;
    }
    if (groups.values.any((ids) => ids.length < 2)) {
      _tell(
          'The selected wires have different circuit or panel labels. Select matching ends or update their assignments.');
      return;
    }
    if (through &&
        groups.values.any((ids) =>
            ids.length != 2 ||
            ids.map((id) => ends[id]!.pipe.id).toSet().length != 2 ||
            ids.map((id) => ends[id]!.wire.matchKey).toSet().length != 1 ||
            ids.any((id) => ends[id]!.wire.role == 'G'))) {
      _tell(
          'Pull-through needs two matching hot/neutral entries in different pipes.');
      return;
    }
    final selected = Set<String>.of(_selected);
    final additions = <Set<String>>[];
    if (!through) {
      for (final ids in groups.values) {
        final merged = Set<String>.of(ids);
        for (final old in _draft.splices) {
          if (old.intersection(ids).isNotEmpty) merged.addAll(old);
        }
        final keys = merged.map((id) => _groupKey(ends[id]!)).toSet();
        if (keys.length != 1 && !neutralsOnly) {
          _tell('Disconnect conflicting splice groups first.');
          return;
        }
        additions.add(merged);
      }
    }
    _change(() {
      _draft.disconnect(
          through ? selected : {for (final group in additions) ...group},
          detachDevices: false);
      if (neutralsOnly) {
        final circuits = {
          for (final id in neutralMembers) ...?_draft.circuits[id]
        };
        final named = neutralMembers
            .where((id) => (_draft.panels[id] ?? '').trim().isNotEmpty);
        final panel = named.isEmpty ? '' : _draft.panels[named.first]!;
        for (final id in neutralMembers) {
          _draft.circuits[id] = Set.of(circuits);
          _draft.panels[id] = panel;
        }
      }
      if (through) {
        for (final ids in groups.values) {
          final pair = ids.toList();
          _draft.uses[pair[0]] =
              BoxConductorChoice(BoxConductorUse.pullThrough, pair[1]);
          _draft.uses[pair[1]] =
              BoxConductorChoice(BoxConductorUse.pullThrough, pair[0]);
        }
      } else {
        _draft.splices.addAll(additions);
        _draft.deviceLinks = [
          for (final link in _draft.deviceLinks)
            if (!link.pigtail && additions.any((g) => g.contains(link.wireId)))
              BoxDeviceLink(link.device, link.wireId, pigtail: true,
                  switchLeg: link.switchLeg)
            else
              link
        ];
      }
    },
        through
            ? 'Pass-through connected. Start another connection, or tap Done.'
            : 'Spliced. Start another connection, or tap Done.',
        connectSelection: true);
  }

  Map<String, Offset> _anchors(double width, double minBand) {
    final anchors = <String, Offset>{};
    var top = 30.0;
    for (var row = 0; row < (widget.pipes.length / 2).ceil(); row++) {
      final pair = widget.pipes.skip(row * 2).take(2).toList();
      final maxCount =
          pair.fold<int>(0, (n, pipe) => math.max(n, pipe.wires.length));
      final band = math.max(minBand, maxCount * 36.0 + 60);
      for (var side = 0; side < pair.length; side++) {
        anchors[pair[side].id] =
            Offset(side == 0 ? 0 : width - 44, top + band / 2);
      }
      top += band;
    }
    return anchors;
  }

  List<_Port> _ports(double width, double minBand) {
    final orderDraft = _selectionBase ?? _draft;
    final result = <_Port>[];
    var top = 30.0;
    for (var row = 0; row < (widget.pipes.length / 2).ceil(); row++) {
      final pipes = widget.pipes.skip(row * 2).take(2).toList();
      final maxCount =
          pipes.fold<int>(0, (n, pipe) => math.max(n, pipe.wires.length));
      final band = math.max(minBand, maxCount * 36.0 + 60);
      for (var side = 0; side < pipes.length; side++) {
        final ends =
            _ends.where((end) => end.pipe.id == pipes[side].id).toList();
        final order = orderBoxWires([
          for (final end in ends)
            BoxWireOrderEntry(
                end.id,
                end.wire.role,
                orderDraft.panels[end.id] ?? '',
                orderDraft.circuits[end.id] ?? {},
                end.order)
        ]);
        final ranks = _editingOrder ??
            {for (var i = 0; i < order.length; i++) order[i]: i};
        ends.sort((a, b) => (ranks[a.id] ?? 100000 + a.order)
            .compareTo(ranks[b.id] ?? 100000 + b.order));
        for (var w = 0; w < ends.length; w++) {
          result.add(_Port(
              ends[w],
              Offset(
                  side == 0 ? 16 : width - 16,
                  top +
                      band / 2 +
                      (w - (ends.length - 1) / 2) *
                          math.min(4.0, 26 / math.max(1, ends.length))),
              Offset(side == 0 ? 102 : width - 102,
                  top + band / 2 + (w - (ends.length - 1) / 2) * 36)));
        }
      }
      top += band;
    }
    return result;
  }

  Widget _button(String text, VoidCallback? onTap,
          {String? key}) =>
      OutlinedButton(
          key: key == null ? null : ValueKey(key),
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white38,
              backgroundColor: const Color(0xFF343638),
              side: const BorderSide(color: Colors.white54),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9)),
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis));

  void _zoomBy(double factor) {
    final old = _zoom.value.storage[5];
    final next = (old * factor).clamp(.25, 5).toDouble();
    _setVerticalView(
        next,
        _viewport.height / 2 +
            (_zoom.value.storage[13] - _viewport.height / 2) * next / old);
  }

  void _setVerticalView(double scale, double y) {
    final minY = math.min(0.0, _viewport.height - _sceneHeight * scale) - 24;
    _zoom.value = Matrix4.identity()
      ..setEntry(1, 1, scale)
      ..setEntry(1, 3, y.clamp(minY, 24.0));
  }

  // Zoom changes vertical spacing only. Everything is painted and hit-tested in
  // viewport coordinates, so labels, connectors and wire origins cannot drift.
  Widget _buildViewport() => LayoutBuilder(builder: (context, constraints) {
        final outerWidth = constraints.maxWidth;
        final viewportHeight = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : math.min(420.0, MediaQuery.sizeOf(context).height * .43);
        final width = math.max(1.0, outerWidth - 6);
        final visibleHeight = math.max(1.0, viewportHeight - 6);
        final minBand = math.max(
            130.0,
            (visibleHeight - 80) /
                math.max(1, (widget.pipes.length / 2).ceil()));
        final basePorts = _ports(width, minBand);
        final anchors = _anchors(width, minBand);
        final lastWire = basePorts.isEmpty
            ? 0.0
            : basePorts.map((p) => p.tip.dy).reduce(math.max);
        final lastEntry = anchors.isEmpty
            ? 0.0
            : anchors.values.map((p) => p.dy).reduce(math.max);
        final height = math.max(
            visibleHeight,
            math.max(math.max(lastWire, lastEntry) + 80,
                180.0 + _draft.splices.length * 48));
        final baseNodes = _junctions(basePorts, _draft, Size(width, height));
        _viewport = Size(width, visibleHeight);
        _sceneHeight = height;
        if (!_fitted) {
          final restored = _restoreZoom;
          final fit = math
              .min(
                  1.0,
                  (visibleHeight -
                          (_devicesEnabled && _draft.showDevices
                              ? 112 + _throughClearance(basePorts, _draft)
                              : 12)) /
                      height)
              .clamp(.25, 1.0)
              .toDouble();
          // Old uniform zoom snapshots are migrated to vertical spacing, ignoring X.
          final scale =
              restored != null && restored.length == 16 && restored[5].isFinite
                  ? restored[5].clamp(.25, 5.0).toDouble()
                  : fit;
          _setVerticalView(
              scale,
              restored != null && restored.length == 16 && restored[13].isFinite
                  ? restored[13]
                  : 6);
          _restoreZoom = null;
          _fitted = true;
        }
        return RepaintBoundary(
            key: _printBoundary,
            child: SizedBox(
                height: viewportHeight,
                child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: AnimatedBuilder(
                                animation: _zoom,
                                builder: (context, _) {
                                  final scale = _zoom.value.storage[5];
                                  final ty = _zoom.value.storage[13];
                                  final ports = [
                                    for (final p in basePorts)
                                      _Port(
                                          p.end,
                                          Offset(
                                              p.end.pipeIndex.isEven
                                                  ? 20
                                                  : width - 20,
                                              anchors[p.end.pipe.id]!.dy *
                                                      scale +
                                                  ty +
                                                  (p.from.dy -
                                                      anchors[p.end.pipe.id]!
                                                          .dy)),
                                          Offset(
                                              p.tip.dx, p.tip.dy * scale + ty))
                                  ];
                                  final byId = {
                                    for (final p in ports) p.end.id: p
                                  };
                                  final nodes = [
                                    for (final n in baseNodes)
                                      _Junction(
                                          [
                                            for (final p in n.members)
                                              byId[p.end.id]!
                                          ],
                                          n.ground
                                              ? Offset(width - 30,
                                                  visibleHeight - 30)
                                              : Offset(n.point.dx,
                                                  n.point.dy * scale + ty),
                                          n.label,
                                          ground: n.ground)
                                  ];
                                  return Listener(
                                      onPointerSignal: (event) {
                                        if (event is PointerScrollEvent) {
                                          GestureBinding
                                              .instance.pointerSignalResolver
                                              .register(event, (_) {
                                            _setVerticalView(
                                                _zoom.value.storage[5],
                                                _zoom.value.storage[13] -
                                                    event.scrollDelta.dy);
                                          });
                                        }
                                      },
                                      child: GestureDetector(
                                          key: const ValueKey('box-wire-zoom'),
                                          behavior: HitTestBehavior.opaque,
                                          onScaleStart: (details) {
                                            _gestureScale =
                                                _zoom.value.storage[5];
                                            _gestureAnchorY = (details
                                                        .localFocalPoint.dy -
                                                    _zoom.value.storage[13]) /
                                                _gestureScale;
                                          },
                                          onScaleUpdate: (details) {
                                            final next =
                                                (_gestureScale * details.scale)
                                                    .clamp(.25, 5.0)
                                                    .toDouble();
                                            _setVerticalView(
                                                next,
                                                details.localFocalPoint.dy -
                                                    _gestureAnchorY * next);
                                          },
                                          child: Stack(
                                              clipBehavior: Clip.hardEdge,
                                              children: [
                                                Positioned.fill(
                                                    child: GestureDetector(
                                                        behavior:
                                                            HitTestBehavior
                                                                .opaque,
                                                        onTapUp: (details) {
                                                          final id = _hitDrawing
                                                              ?.wireAt(details
                                                                  .localPosition);
                                                          if (id != null) {
                                                            _reviewWire(id,
                                                                ports, nodes);
                                                            return;
                                                          }
                                                          setState(() {
                                                            _discardSelectionPreview();
                                                            _selected.clear();
                                                            _through = false;
                                                            _focusedSplice =
                                                                null;
                                                            _reviewedSplice =
                                                                null;
                                                            _message = _page ==
                                                                    0
                                                                ? 'Set up a pipe below, or tap two matching wire ends to splice.'
                                                                : 'Tap two matching wire ends to splice, or use Back for pipe setup.';
                                                          });
                                                        },
                                                        child: CustomPaint(
                                                            key: const ValueKey(
                                                                'box-interior-drawing'),
                                                            painter: _hitDrawing = _GridPainter(
                                                                ports,
                                                                widget.pipes,
                                                                anchors,
                                                                _draft,
                                                                _selected,
                                                                widget
                                                                    .statusColor,
                                                                _devicesEnabled
                                                                    ? widget
                                                                        .deviceCount
                                                                    : 0,
                                                                _focusedSplice,
                                                                _pipeId,
                                                                nodes,
                                                                devicePage:
                                                                    _devicePage)))),
                                                for (final p in ports.where((p) => p.end.wire.role != 'G'))
                                                  Positioned(
                                                      left: p.tip.dx - 40,
                                                      top: p.tip.dy - 20,
                                                      width: 80,
                                                      height: 40,
                                                      child: Semantics(
                                                          label:
                                                              'Select ${p.end.code}: ${p.end.wire.label}',
                                                          selected: _selected
                                                              .contains(
                                                                  p.end.id),
                                                          button: true,
                                                          child: GestureDetector(
                                                              key: ValueKey(
                                                                  'box-wire-end-${p.end.id}'),
                                                              behavior:
                                                                  HitTestBehavior
                                                                      .opaque,
                                                              onTapUp: (details) =>
                                                                  _selectEnd(
                                                                      _nearestEndpoint(p, details.localPosition, ports)
                                                                          .end),
                                                              onLongPressStart:
                                                                  (details) =>
                                                                      _reviewWire(_nearestEndpoint(p, details.localPosition, ports).end.id, ports, nodes)))),
                                                for (final node in nodes)
                                                  Positioned.fromRect(
                                                      rect: _junctionHitRect(
                                                          node, nodes),
                                                      child: Semantics(
                                                          label: node.ground
                                                              ? 'Ground connection'
                                                              : 'Splice ${node.label}',
                                                          button: true,
                                                          child: GestureDetector(
                                                              key: ValueKey(
                                                                  'box-junction-${node.id}'),
                                                              behavior:
                                                                  HitTestBehavior
                                                                      .opaque,
                                                              onTap: () =>
                                                                  _showJunction(
                                                                      node)))),
                                                if (_devicesEnabled &&
                                                    _draft.showDevices)
                                                  for (final device
                                                      in boxDevicePositions(
                                                          widget.deviceCount,
                                                          Size(width,
                                                              visibleHeight),
                                                          page: _devicePage,
                                                          bottomClearance:
                                                              _throughClearance(
                                                                  ports, _draft)))
                                                    Positioned.fromRect(
                                                        rect: device.rect,
                                                        child: BoxDeviceSymbol(
                                                            key: ValueKey(
                                                                'box-device-${device.index}'),
                                                            index: device.index,
                                                            kind: _draft.deviceKinds[device.index] ??
                                                                BoxDeviceKind
                                                                    .light,
                                                            onTap: () =>
                                                                _editDevice(device.index))),
                                                for (var i = 0;
                                                    i < widget.pipes.length;
                                                    i++)
                                                  if (anchors[widget.pipes[i]
                                                                          .id]!
                                                                      .dy *
                                                                  scale +
                                                              ty >
                                                          -40 &&
                                                      anchors[widget.pipes[i]
                                                                          .id]!
                                                                      .dy *
                                                                  scale +
                                                              ty <
                                                          visibleHeight + 40)
                                                    _entry(
                                                        widget.pipes[i],
                                                        i,
                                                        anchors[widget.pipes[i]
                                                                        .id]!
                                                                    .dy *
                                                                scale +
                                                            ty),
                                                Positioned(
                                                    top: 2,
                                                    right: 2,
                                                    child: Container(
                                                        decoration: BoxDecoration(
                                                            color: const Color(
                                                                0xE62C3235),
                                                            border: Border.all(
                                                                color: Colors
                                                                    .white38),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        6)),
                                                        child: Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              IconButton(
                                                                  key: const ValueKey(
                                                                      'box-undo'),
                                                                  constraints: const BoxConstraints.tightFor(width: 32, height: 36),
                                                                  padding: EdgeInsets.zero,
                                                                  tooltip:
                                                                      'Undo',
                                                                  color: Colors
                                                                      .white,
                                                                  disabledColor:
                                                                      Colors
                                                                          .white30,
                                                                  onPressed: _undo
                                                                          .isEmpty
                                                                      ? null
                                                                      : () => _history(
                                                                          false),
                                                                  icon: const Icon(
                                                                      Icons
                                                                          .undo,
                                                                      size:
                                                                          18)),
                                                              IconButton(
                                                                  key: const ValueKey(
                                                                      'box-redo'),
                                                                  constraints: const BoxConstraints.tightFor(width: 32, height: 36),
                                                                  padding: EdgeInsets.zero,
                                                                  tooltip:
                                                                      'Redo',
                                                                  color: Colors
                                                                      .white,
                                                                  disabledColor:
                                                                      Colors
                                                                          .white30,
                                                                  onPressed: _redo
                                                                          .isEmpty
                                                                      ? null
                                                                      : () => _history(
                                                                          true),
                                                                  icon: const Icon(
                                                                      Icons
                                                                          .redo,
                                                                      size:
                                                                          18)),
                                                            ]))),
                                              ])));
                                })))));
      });
  Widget _entry(BoxInteriorPipe pipe, int index, double y) {
    const h = 44.0;
    final highlighted = _focusedSplice != null &&
        _ends.any((e) =>
            e.pipe.id == pipe.id && _focusedSplice!.split('|').contains(e.id));
    return Positioned(
        left: index.isEven ? 0 : null,
        right: index.isEven ? null : 0,
        top: y - h / 2,
        width: 44,
        height: h,
        child: GestureDetector(
            key: ValueKey('box-view-pipe-${pipe.id}'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _setupPipe(pipe),
            onVerticalDragUpdate: (details) {
              final matrix = _zoom.value;
              _setVerticalView(
                  matrix.storage[5], matrix.storage[13] + details.delta.dy);
            },
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned(
                  top: 0,
                  left: index.isEven ? 0 : null,
                  right: index.isEven ? null : 0,
                  child: Container(
                      key: ValueKey('box-entry-wall-${pipe.id}'),
                      width: 20,
                      height: h,
                      decoration: BoxDecoration(
                          color: pipe.id == _pipeId
                              ? const Color(0xFFE53935)
                              : const Color(0xFF59676D),
                          border: highlighted
                              ? Border.all(color: Colors.white, width: 2)
                              : null),
                      alignment: Alignment.center,
                      child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('P\n${index + 1}',
                                  key: ValueKey('box-entry-label-${pipe.id}'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      height: 1.1,
                                      fontWeight: FontWeight.bold)))))),
            ])));
  }

  void _method(bool color) {
    if (!_editing) _begin();
    setState(() {
      _discardSelectionPreview();
      _byColor = color;
      _step = 2;
      _selected.clear();
      _through = false;
      _message = 'Choose a pipe below, or tap one in the drawing to set it up.';
    });
  }

  Widget _moreActions({Widget? child}) => PopupMenuButton<String>(
      key: const ValueKey('box-more-actions'),
      tooltip: 'More wire options',
      icon: child == null
          ? const Icon(Icons.more_horiz, color: Colors.white)
          : null,
      color: const Color(0xFF303030),
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Colors.white54, width: 1.2)),
      onSelected: (action) {
        if (!_editing) _begin();
        switch (action) {
          case 'device':
            _connectDevice();
            break;
          case 'through':
            setState(() {
              _through = true;
              _message = 'Select matching ends, then tap Pass through.';
            });
            break;
          case 'splice':
            setState(() {
              _through = false;
              _message = 'Select matching ends, then tap Splice.';
            });
            break;
          case 'color':
            _chooseColor();
            break;
          case 'assign':
            _assign();
            break;
          case 'disconnect':
            final ids = Set<String>.of(_selected);
            _change(() => _draft.disconnect(ids),
                'Disconnected. Select another wire or tap Done.');
            break;
        }
        _rememberDraft();
      },
      itemBuilder: (_) => [
            const PopupMenuItem(
                value: 'splice',
                child: Text('Splice', style: TextStyle(color: Colors.white))),
            const PopupMenuDivider(height: 1),
            const PopupMenuItem(
                value: 'through',
                child: Text('Pass through', style: TextStyle(color: Colors.white))),
            if (_devicesEnabled) ...[
              const PopupMenuDivider(height: 1),
              PopupMenuItem(
                  value: 'device',
                  enabled: _selected.isNotEmpty,
                  child: const Text('Connect to device',
                      style: TextStyle(color: Colors.white))),
            ],
            const PopupMenuDivider(height: 1),
            PopupMenuItem(
                value: 'color',
                enabled: _selected.isNotEmpty,
                child: const Text('Wire color',
                    style: TextStyle(color: Colors.white))),
            const PopupMenuDivider(height: 1),
            PopupMenuItem(
                value: 'disconnect',
                enabled: _selected.isNotEmpty,
                child: const Text('Disconnect',
                    style: TextStyle(color: Colors.white))),
            const PopupMenuDivider(height: 1),
            PopupMenuItem(
                value: 'assign',
                enabled: _selected.isNotEmpty,
                child: const Text('Assign circuit',
                    style: TextStyle(color: Colors.white))),
          ],
      child: child);

  void _voltage() {
    if (!_editing) _begin();
    _change(() {
      _draft.system = _draft.system == CircuitColorSystem.lowVoltage
          ? CircuitColorSystem.highVoltage
          : CircuitColorSystem.lowVoltage;
      _step = 1;
    }, 'Choose By color for quick setup, or By circuit for numbered circuits.');
  }

  void _resetSketch() {
    _editingOrder = null;
    _selectionBase = null;
    _reviewedSplice = null;
    _focusedSplice = null;
    final base = _read()..disconnect(_ends.map((e) => e.id).toSet());
    _plan.clear();
    _plan.showInterior = true;
    _plan.presented = true;
    _draft = base;
    _draft.circuits.clear();
    _draft.colors.clear();
    _draft.panels.clear();
    _draft.splices.clear();
    _draft.system = CircuitColorSystem.lowVoltage;
    _draft.groundBar = false;
    _editing = true;
    _finish();
    setState(() {
      _pipeId = null;
      _step = 0;
      _page = 0;
      _byColor = true;
      _undo.clear();
      _redo.clear();
      _restoreZoom = null;
      _fitted = false;
      _message =
          'Set up a pipe below, or tap two matching wire ends to splice.';
    });
    _rememberDraft();
  }

  void _history(bool redo) {
    final source = redo ? _redo : _undo;
    if (source.isEmpty) {
      setState(() {
        _discardSelectionPreview();
        _selected.clear();
      });
      _rememberDraft();
      return;
    }
    _discardSelectionPreview();
    if (!_editing) _begin();
    setState(() {
      (redo ? _undo : _redo).add(_draft.copy());
      _draft = source.removeLast();
      _syncInventory();
      _selected.clear();
      _reviewedSplice = null;
      _focusedSplice = null;
      _through = false;
      _page = 1;
      _fitted = false;
      _message = redo ? 'Redone. Done saves.' : 'Undone. Done saves.';
    });
    _rememberDraft();
  }

  Widget _tile(String title, String value, VoidCallback? tap,
          {String? key, bool active = false}) =>
      SizedBox(
          height: 64,
          child: Material(
              color: const Color(0xFF303434),
              borderRadius: BorderRadius.circular(6),
              child: InkWell(
                  key: key == null ? null : ValueKey(key),
                  onTap: tap,
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 6),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: active
                                  ? const Color(0xFFE53935)
                                  : Colors.white54,
                              width: active ? 2 : 1)),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(title,
                                maxLines: 1,
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 11)),
                            const SizedBox(height: 4),
                            FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(value,
                                    style: TextStyle(
                                        color: tap == null && key != null
                                            ? Colors.white38
                                            : Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold))),
                          ])))));

  Widget _methodTile() => PopupMenuButton<bool>(
      key: const ValueKey('box-setup-method'),
      color: const Color(0xFF303030),
      onSelected: _method,
      itemBuilder: (_) => [
            const PopupMenuItem(
                value: true,
                child: Text('By color', style: TextStyle(color: Colors.white))),
            const PopupMenuItem(
                value: false,
                child:
                    Text('By circuit', style: TextStyle(color: Colors.white)))
          ],
      child: _tile('2 Method', _byColor ? 'By color' : 'By circuit', null,
          active: _step == 1));

  Widget _pipeTile() => PopupMenuButton<String>(
      key: const ValueKey('box-setup-pipe'),
      color: const Color(0xFF303030),
      onSelected: (id) {
        if (!_editing) _begin();
        setState(() {
          _discardSelectionPreview();
          _pipeId = id;
          _step = 3;
          _through = false;
          _selected.clear();
          _message =
              'Tap Set up to edit this pipe’s ${_byColor ? 'colors' : 'circuits'}.';
        });
      },
      itemBuilder: (_) => [
            for (var i = 0; i < widget.pipes.length; i++)
              PopupMenuItem(
                  value: widget.pipes[i].id,
                  child: Text('Pipe ${i + 1}',
                      style: const TextStyle(color: Colors.white)))
          ],
      child: _tile(
          '3 Pipe',
          _pipeId == null
              ? 'Choose'
              : 'Pipe ${widget.pipes.indexWhere((p) => p.id == _pipeId) + 1}',
          null,
          active: _step == 2));

  Widget _buildFramedViewport() => Container(
      key: const ValueKey('box-fixed-frame'),
      decoration: BoxDecoration(
          color: const Color(0xFF151719),
          borderRadius: BorderRadius.circular(10)),
      foregroundDecoration: BoxDecoration(
          border: Border.all(color: Colors.green, width: 2),
          borderRadius: BorderRadius.circular(10)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (widget.fillAvailableSpace)
          Expanded(child: _buildViewport())
        else
          _buildViewport(),
        SizedBox(
            height: 36,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(
                  key: const ValueKey('box-wire-zoom-out'),
                  tooltip: 'Zoom out',
                  padding: EdgeInsets.zero,
                  onPressed: () => _zoomBy(1 / 1.4),
                  icon:
                      const Icon(Icons.remove, color: Colors.white, size: 20)),
              IconButton(
                  key: const ValueKey('box-wire-zoom-in'),
                  tooltip: 'Zoom in',
                  padding: EdgeInsets.zero,
                  onPressed: () => _zoomBy(1.4),
                  icon: const Icon(Icons.add, color: Colors.white, size: 20)),
              TextButton(
                  onPressed: () => setState(() {
                        _restoreZoom = null;
                        _fitted = false;
                        _discardSelectionPreview();
                        _selected.clear();
                        _focusedSplice = null;
                        _reviewedSplice = null;
                        _message = 'Tap a wire or splice point to review it.';
                      }),
                  child:
                      const Text('Fit', style: TextStyle(color: Colors.white))),
              if (_devicesEnabled)
                Flexible(
                    child: TextButton(
                        key: const ValueKey('box-device-toggle'),
                        onPressed: _toggleDevices,
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                                _draft.showDevices
                                    ? 'Hide device'
                                    : 'Show device',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 13))))),
            ])),
      ]));

  @override
  Widget build(BuildContext context) => Column(children: [
        if (widget.fillAvailableSpace)
          Expanded(child: _buildFramedViewport())
        else
          _buildFramedViewport(),
        if (_reviewedSplice != null)
          _junctionDetails(_reviewedSplice!)
        else
          Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
              child: Row(spacing: 4, children: [
                if (_page == 0) ...[
                  Expanded(
                      child: _tile('1 Voltage',
                          circuitSystemLabel(_draft.system), _voltage,
                          key: 'box-circuit-system', active: _step == 0)),
                  Expanded(child: _methodTile()),
                  Expanded(child: _pipeTile()),
                  Expanded(
                      child: _tile(
                          '4 Edit pipe',
                          'Set up',
                          _pipeId == null
                              ? null
                              : () => _setupPipe(widget.pipes
                                  .firstWhere((p) => p.id == _pipeId)),
                          key: 'box-setup-open',
                          active: _step == 3)),
                ] else ...[
                  Expanded(
                      child: _tile(
                          'Connect',
                          _through ? 'Pass through' : 'Splice',
                          _selected.length < 2
                              ? null
                              : () => _connect(_through),
                          key: _through ? 'box-connect-through' : 'box-splice',
                          active: _selected.length >= 2)),
                  Expanded(
                      child: _moreActions(
                          child: _tile('Wire tools', 'Options', null))),
                  Expanded(
                      child: _tile(
                          'Pipe setup',
                          'Back',
                          () => setState(() {
                                _page = 0;
                                _discardSelectionPreview();
                                _selected.clear();
                                _through = false;
                                _message =
                                    'Choose a pipe to set up, or tap matching wire ends to splice.';
                              }),
                          key: 'box-flow-back')),
                  Expanded(
                      child: _tile('Save', 'Done', _editing ? _finish : null,
                          key: 'box-connections-done')),
                ],
              ])),
        if (widget.controller == null && _reviewedSplice == null)
          CollapsibleTipsBar(
              summary: _message,
              key: const ValueKey('box-flow-guidance'),
              text: 'Pipe setup: Voltage → Method → Pipe → Set up. '
                  'Tap a drawn wire to review its connection, or hold its wire end. Tap an end normally to select it for editing. '
                  'Quick splice: tap matching wire ends, then Splice. '
                  'Options switches to pass-through, which needs exactly two matching ends in different pipes. '
                  'For shared neutrals, tap the neutral splice, then Circuit / panel and select all its circuit numbers. '
                  'For an unspliced neutral, select its end, then Options → Assign circuit. '
                  'Small boxes with devices: select a wire → Options → Connect to device. '
                  'Tap a splice → Connect to device for a drawn pigtail. Tap a device to change its symbol or remove a link. '
                  'Options → Hide device hides symbols and their lines; Show device restores them. '
                  'Back returns to pipe setup. Done saves your connections.'),
      ]);
}

class _GridPainter extends CustomPainter {
  final _wirePaths = <String, List<Path>>{};
  String? wireAt(Offset point) {
    String? nearest;
    var distance = 14.0;
    for (final entry in _wirePaths.entries) {
      for (final path in entry.value) {
        for (final metric in path.computeMetrics()) {
          for (var d = 0.0; d <= metric.length; d += 5) {
            final position = metric.getTangentForOffset(d)?.position;
            if (position == null) continue;
            final delta = (position - point).distance;
            if (delta < distance) {
              distance = delta;
              nearest = entry.key;
            }
          }
        }
      }
    }
    return nearest;
  }

  _GridPainter(
      this.ports,
      this.pipes,
      this.anchors,
      this.draft,
      this.selected,
      this.status,
      this.devices,
      this.focused,
      this.selectedPipe,
      this.junctions,
      {this.devicePage = 0});
  final int devicePage;
  final List<_Junction> junctions;
  final List<_Port> ports;
  final List<BoxInteriorPipe> pipes;
  final Map<String, Offset> anchors;
  final BoxConnectionDraft draft;
  final Set<String> selected;
  final Color status;
  final int devices;
  final String? focused;
  final String? selectedPipe;
  Color _color(_End end) {
    final color = _wireColor(end, draft);
    if (focused == null) return color;
    return focused!.split('|').contains(end.id)
        ? Color.lerp(color, Colors.white, .3)!
        : color.withAlpha(28);
  }

  void _text(Canvas canvas, String text, Offset point,
      {Color color = Colors.white70,
      double width = 92,
      double fontSize = 10,
      bool? wireOnLeft}) {
    final painter = TextPainter(
        text: TextSpan(
            text: text,
            style: TextStyle(
                fontSize: fontSize,
                color: color,
                shadows: wireOnLeft == null
                    ? null
                    : const [Shadow(color: Colors.black, blurRadius: 4)])),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…')
      ..layout(maxWidth: width);
    if (wireOnLeft != null) {
      const gap = 10.0;
      point += Offset(wireOnLeft ? gap : -gap - painter.width,
          -painter.height - 5);
    }
    painter.paint(canvas, point);
    painter.dispose();
  }

  void _line(Canvas canvas, Path path, Color color,
      {List<String> wires = const []}) {
    for (final id in wires) {
      (_wirePaths[id] ??= []).add(path);
    }
    final active = focused != null && color.a > .8;
    if (active) {
      canvas.drawPath(
          path,
          Paint()
            ..color = Colors.white.withAlpha(235)
            ..strokeWidth = 8
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round);
    }
    if (color == Colors.black) {
      canvas.drawPath(
          path,
          Paint()
            ..color = Colors.white54
            ..strokeWidth = 5
            ..style = PaintingStyle.stroke);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = active ? 4 : 2.5
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round);
  }

  @override
  void paint(Canvas canvas, Size size) {
    _wirePaths.clear();
    final byId = {for (final port in ports) port.end.id: port};
    if (devices > 0 && draft.showDevices) {
      final targets = {
        for (final d in boxDevicePositions(devices, size,
            page: devicePage, bottomClearance: _throughClearance(ports, draft)))
          d.index: d.rect
      };
      for (final link in draft.deviceLinks) {
        final target = targets[link.device], port = byId[link.wireId];
        if (target == null || port == null) continue;
        final sources = junctions
            .where((n) => n.members.any((p) => p.end.id == link.wireId));
        if (link.pigtail && sources.isEmpty) continue;
        final siblings =
            draft.deviceLinks.where((l) => l.device == link.device).toList();
        final neutral = port.end.wire.role == 'N';
        final sideLinks = siblings
            .where((l) => (byId[l.wireId]?.end.wire.role == 'N') == neutral)
            .toList();
        final sideIndex = sideLinks.indexOf(link);
        final from = link.pigtail && sources.isNotEmpty
            ? sources.first.point + Offset(neutral ? -17 : 17, 0)
            : port.tip;
        final perimeterLinks = draft.deviceLinks
            .where((l) => (byId[l.wireId]?.end.wire.role == 'N') == neutral)
            .toList();
        final laneIndex = perimeterLinks.indexOf(link);
        final inset = math.min(40.0 + laneIndex * 7, size.width * .22);
        final lane = neutral ? inset : size.width - inset;
        final multipleDevices = targets.length > 1;
        // Approach from above so a lead to a farther device stays visible
        // instead of running underneath the device beside it.
        final terminal = multipleDevices
            ? Offset(
                (neutral ? target.left : target.center.dx) +
                    (sideIndex + 1) * target.width / 2 / (sideLinks.length + 1),
                target.top)
            : Offset(
                neutral ? target.left : target.right,
                target.top + 12 +
                    (sideIndex + 1) * (target.height - 38) / (sideLinks.length + 1));
        final approachY = multipleDevices
            ? terminal.dy - 8 - laneIndex * 6
            : terminal.dy;
        _line(
            canvas,
            Path()
              ..moveTo(from.dx, from.dy)
              ..lineTo(lane, from.dy)
              ..lineTo(lane, approachY)
              ..lineTo(terminal.dx, approachY)
              ..lineTo(terminal.dx, terminal.dy),
            _color(port.end),
            wires: [link.wireId]);
        canvas.drawCircle(terminal, 3.5, Paint()..color = _color(port.end));
      }
    }
    final pairs = _throughPairs(ports, draft);
    for (var route = 0; route < pairs.length; route++) {
      final (port, peer) = pairs[route];
      final inset = math.min(70.0 + route * 6, size.width * .26);
      final firstLane = port.end.pipeIndex.isEven ? inset : size.width - inset;
      final lastLane = peer.end.pipeIndex.isEven ? inset : size.width - inset;
      final shelf = size.height - 28 - route * 8;
      final path = Path()
        ..moveTo(port.tip.dx, port.tip.dy)
        ..lineTo(firstLane, port.tip.dy);
      if (port.end.pipeIndex.isEven == peer.end.pipeIndex.isEven) {
        path.lineTo(lastLane, peer.tip.dy);
      } else {
        path
          ..lineTo(firstLane, shelf)
          ..lineTo(lastLane, shelf)
          ..lineTo(lastLane, peer.tip.dy);
      }
      path.lineTo(peer.tip.dx, peer.tip.dy);
      _line(canvas, path, _color(port.end), wires: [port.end.id, peer.end.id]);
      _text(
          canvas,
          'T${route + 1}',
          Offset(
              firstLane + 3,
              port.end.pipeIndex.isEven == peer.end.pipeIndex.isEven
                  ? (port.tip.dy + peer.tip.dy) / 2 - 13
                  : shelf - 14));
    }
    final nodes = junctions;
    final spliceNodes = nodes.where((n) => !n.ground).toList();
    for (final node in nodes) {
      final i = spliceNodes.indexOf(node);
      for (final port in node.members) {
        final left = port.end.pipeIndex.isEven;
        final side = node.members
            .where((p) => p.end.pipeIndex.isEven == left)
            .toList()
          ..sort((a, b) => a.tip.dy.compareTo(b.tip.dy));
        final slot = side.indexOf(port);
        final entryY = node.point.dy +
            (side.length <= 1 ? 0 : -8 + slot * 16 / (side.length - 1));
        final laneOffset =
            (port.tip.dy < node.point.dy ? side.length - 1 - slot : slot) * 7.0;
        final lane = node.ground
            ? (left ? 26.0 : size.width - 26)
            : (left
                ? size.width * .31 +
                    i * size.width * .15 / math.max(1, spliceNodes.length) +
                    laneOffset
                : size.width * .69 -
                    i * size.width * .15 / math.max(1, spliceNodes.length) -
                    laneOffset);
        _line(
            canvas,
            Path()
              ..moveTo(
                  node.ground ? port.from.dx : port.tip.dx,
                  node.ground
                      ? port.from.dy.clamp(0, size.height)
                      : port.tip.dy)
              ..lineTo(
                  lane,
                  node.ground
                      ? port.from.dy.clamp(0, size.height)
                      : port.tip.dy)
              ..lineTo(lane, node.ground ? size.height - 14 : entryY)
              ..lineTo(
                  node.ground
                      ? node.point.dx
                      : node.point.dx + (left ? -12 : 12),
                  node.ground ? size.height - 14 : entryY)
              ..lineTo(node.point.dx, node.point.dy),
            _color(port.end),
            wires: [port.end.id]);
      }
      final dim = focused != null && focused != node.id;
      final rect = Rect.fromCenter(center: node.point, width: 34, height: 30);
      if (focused == node.id) {
        canvas.drawRRect(
            RRect.fromRectAndRadius(rect.inflate(4), const Radius.circular(19)),
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
      }
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              rect, Radius.circular(node.ground && draft.groundBar ? 3 : 15)),
          Paint()
            ..color = (node.ground
                    ? Colors.green
                    : focused == node.id
                        ? Colors.amberAccent
                        : Colors.orange)
                .withAlpha(dim ? 45 : 255));
      final text = TextPainter(
          text: TextSpan(
              text: node.label,
              style: TextStyle(
                  color: Colors.black.withAlpha(dim ? 45 : 255),
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
          textDirection: TextDirection.ltr)
        ..layout();
      final textScale = math.min(1.0, 28 / math.max(1, text.width));
      canvas.save();
      canvas.translate(node.point.dx, node.point.dy);
      canvas.scale(textScale);
      text.paint(canvas, -Offset(text.width / 2, text.height / 2));
      canvas.restore();
    }
    for (final port in ports) {
      if (port.end.wire.role == 'G') continue;
      _line(
          canvas,
          Path()
            ..moveTo(port.from.dx, port.from.dy)
            ..lineTo(port.tip.dx, port.tip.dy),
          _color(port.end),
          wires: [port.end.id]);
      canvas.drawCircle(
          port.tip,
          focused?.split('|').contains(port.end.id) == true
              ? 8
              : selected.contains(port.end.id)
                  ? 7
                  : 4,
          Paint()
            ..color = focused?.split('|').contains(port.end.id) == true
                ? Colors.white
                : selected.contains(port.end.id)
                    ? Colors.amber
                    : const Color(0xFFCCAA7F)
                        .withAlpha(focused == null ? 255 : 45));
      if (focused?.split('|').contains(port.end.id) == true) {
        canvas.drawCircle(
            port.tip, 4, Paint()..color = _wireColor(port.end, draft));
      }
      final circuits = (draft.circuits[port.end.id]?.toList() ?? [])..sort();
      final label =
          '${port.end.code}${circuits.isEmpty ? "" : " · C${circuits.join('/')}"}';
      _text(canvas, label, port.tip,
          wireOnLeft: port.end.pipeIndex.isEven,
          width: (size.width / 2 - port.tip.dx).abs().clamp(10, 102).toDouble() -
              10,
          color: focused == null
              ? Colors.white70
              : focused!.split('|').contains(port.end.id)
                  ? Colors.white
                  : Colors.white24,
          fontSize:
              focused?.split('|').contains(port.end.id) == true ? 11 : 10);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) => true;
}
