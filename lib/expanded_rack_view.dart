import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'bending_data.dart' as bending;
import 'rack_state.dart';
import 'saved_bend_result.dart';

const _supportStepsPerInch = 4;
const _sideHandleOffset = 26.0;

enum _RackView { top, side, wall }

String _rackInches(double inches) => inches.isFinite
    ? RackState.inchFmt(
        (inches * _supportStepsPerInch).round() / _supportStepsPerInch)
    : '—';

/// A plan view of the active rack, measured in inches before viewport scaling.
class ExpandedRackView extends StatefulWidget {
  const ExpandedRackView({
    super.key,
    required this.rack,
    required this.strutLength,
    this.startInSideView = false,
  });

  final RackState rack;
  final double strutLength;
  final bool startInSideView;

  @override
  State<ExpandedRackView> createState() => _ExpandedRackViewState();
}

class _ExpandedRackViewState extends State<ExpandedRackView> {
  final _transform = _RackViewportController();
  final _sideTransform = _RackViewportController();
  final _wallTransform = TransformationController();
  final _wallViewportKey = GlobalKey();
  late var _plan = _RackPlan(widget.rack, widget.strutLength, _quarterTurns);
  int _quarterTurns = 2;
  late var _view = widget.startInSideView ? _RackView.side : _RackView.top;
  bool get _sideView => _view == _RackView.side;
  bool get _wallView => _view == _RackView.wall;
  int? _wallStage;
  bool _tightTopFit = true;
  bool _detailView = false;
  bool _showTips = true;
  Size _topViewport = Size.zero;
  late int? _selectedStage = widget.startInSideView ? _sideDefaultStage : null;
  _SidePiece? _selectedSidePiece;
  int? _selectedPipe;
  int? _selectedWallStraight;
  int? _selectedSupport;
  double? _selectedCoupling;
  _RackSupport? _draggingSupport;
  bool _placingSupport = false;
  bool _removingSupport = false;
  bool _showSupportActions = false;
  double? _previewStation;
  double _grabOffset = 0;
  VoidCallback? _undoSupportEdit;

  int? get _sideDefaultStage {
    final start = _plan.stages.indexWhere((stage) => stage.isBoxTransition);
    return start >= 0 ? start : _plan.offsets.entries
        .firstWhereOrNull((entry) => entry.value.rise != 0)?.key;
  }

  Widget _toolbarButton(String label, VoidCallback? onPressed,
      {bool active = false, String? tooltip}) {
    final button = OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(58, 44),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        backgroundColor: active ? const Color(0xFFB71C1C) : const Color(0xFF383C3E),
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white38,
        side: const BorderSide(color: Colors.white54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.bold),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }

  Widget _viewButton(String label, _RackView view) {
    final active = _view == view;
    return Semantics(
      selected: active,
      child: _toolbarButton(label, () {
        if (!active) _selectView(view);
      }, active: active),
    );
  }

  Widget _tipsButton() => OutlinedButton(
    key: const ValueKey('rack-tips-toggle'),
    onPressed: () => setState(() => _showTips = !_showTips),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(80, 30),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      foregroundColor: Colors.white,
      backgroundColor: const Color(0xFF383C3E),
      side: const BorderSide(color: Colors.white54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
    ),
    child: Text(_showTips ? 'Hide tips' : 'Show tips'),
  );

  void _selectView(_RackView view) {
    setState(() {
      if (view == _RackView.side) _selectedStage ??= _sideDefaultStage;
      if (view == _RackView.wall) {
        _wallStage = _sideView ? _plan.sideWallOutlet?.stage : _selectedStage;
        _selectedStage = null;
        _selectedPipe = null;
        _wallTransform.value = Matrix4.identity();
      }
      _selectedSupport = null;
      _selectedWallStraight = null;
      _selectedSidePiece = null;
      _selectedCoupling = null;
      _placingSupport = false;
      _removingSupport = false;
      _showSupportActions = false;
      _view = view;
    });
  }

  void _startSupportDrag(_RackDrawing drawing, Offset pointer) {
    final zoom = _transform.value.getMaxScaleOnAxis();
    final support = drawing.supportAt(pointer, 22 * _strutHandleUnit(zoom), handlesOnly: true) ??
        drawing.supportAt(pointer, 18 / zoom);
    if (support == null) return;
    _beginSupportDrag(support, drawing.stationAt(pointer, support.leg));
  }

  void _beginSupportDrag(_RackSupport support, double pointerStation) {
    setState(() {
      _selectedStage = null;
      _selectedSidePiece = null;
      _selectedCoupling = null;
      _placingSupport = false;
      _removingSupport = false;
      _showSupportActions = false;
      _selectedSupport = support.index;
      if (widget.rack.isSharedSupport(support.station)) return;
      _draggingSupport = support;
      _previewStation = support.station;
      _grabOffset = support.station - pointerStation;
    });
  }

  void _toggleSupportPlacement() {
    setState(() {
      _placingSupport = !_placingSupport;
      _removingSupport = false;
      _selectedSupport = null;
      _selectedStage = null;
      _selectedPipe = null;
      _selectedWallStraight = null;
      _selectedSidePiece = null;
      _selectedCoupling = null;
      _showSupportActions = false;
    });
  }

  Widget _strutMenu() {
    final editing = _placingSupport || _removingSupport;
    final face = Container(
      width: 100,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: editing
            ? const [Color(0xFF941717), Color(0xFFCA2323)]
            : const [Color(0xFF484B4E), Color(0xFF303536)]),
        border: Border.all(color: Colors.white54),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(editing ? 'Cancel' : 'Strut',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        if (!editing) const Icon(Icons.arrow_drop_down, color: Colors.white, size: 20),
      ]),
    );
    if (editing) {
      return InkWell(
        key: const ValueKey('rack-strut-cancel'),
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() {
          _placingSupport = false;
          _removingSupport = false;
        }),
        child: face,
      );
    }
    return InkWell(
      key: const ValueKey('rack-strut-menu'),
      borderRadius: BorderRadius.circular(8),
      onTap: () async {
        final choice = await showGeneralDialog<String>(
          context: context,
          barrierDismissible: true,
          barrierLabel: 'Strut options',
          pageBuilder: (menuContext, _, __) => SafeArea(child: RotatedBox(
            quarterTurns: 1,
            child: Center(child: Material(
              color: const Color(0xFF292D30),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: const BorderSide(color: Colors.white54)),
              child: SizedBox(width: 260, child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  for (final item in [('add', 'Add strut'), ('remove', 'Remove strut')])
                    SizedBox(width: double.infinity, child: TextButton(
                      key: ValueKey('rack-' + item.$1 + '-strut'),
                      onPressed: () => Navigator.pop(menuContext, item.$1),
                      child: Text(item.$2, style: const TextStyle(
                          color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    )),
                  TextButton(onPressed: () => Navigator.pop(menuContext),
                    child: const Text('Cancel', style: TextStyle(color: Colors.white70))),
                ]),
              )),
            )),
          )),
        );
        if (!mounted || choice == null) return;
        _toggleSupportPlacement();
        if (choice == 'remove') {
          setState(() {
            _placingSupport = false;
            _removingSupport = true;
          });
        }
      },
      child: face,
    );
  }

  void _removeSupportAt(_RackSupport? support) {
    if (support == null || widget.rack.isSharedSupport(support.station)) return;
    _undoSupportEdit = widget.rack.captureSupportUndo();
    widget.rack.removeSupport(support.index);
    _selectedSupport = null;
    _showSupportActions = false;
    _removingSupport = false;
  }

  // Placement requires the explicit Add strut action.
  void _placeSupport(_RackSupport? candidate) {
    if (candidate == null || widget.rack.isSharedSupport(candidate.station)) return;
    _undoSupportEdit = widget.rack.captureSupportUndo();
    widget.rack.addPlannedSupport(candidate.station);
    _placingSupport = false;
  }

  Widget _withStrutAction({
    required Widget viewer,
    required Size viewport,
    required TransformationController controller,
    required _RackSupport? support,
    required Offset Function(_RackSupport) center,
    required double Function(_RackSupport) halfWidth,
  }) {
    // Strut menu owns Add/Remove; floating actions obscure dimensions and handles.
    return viewer;
  }

  void _updateSupportDrag(double pointerStation) {
    final support = _draggingSupport;
    if (support == null) return;
    final positions = widget.rack.supportPositions;
    // Adjacent straight pieces can share one drag path across their coupling.
    final (start, end) = _plan.supportDragRange(support.leg, side: _sideView);
    final minimum = math.max(
      (start * _supportStepsPerInch).ceil(),
      support.index == 0
          ? 0
          : (positions[support.index - 1] * _supportStepsPerInch).floor() + 1,
    );
    final maximum = math.min(
        (end * _supportStepsPerInch).floor(),
        support.index + 1 == positions.length
            ? (_plan.length * _supportStepsPerInch).floor()
            : (positions[support.index + 1] * _supportStepsPerInch).ceil() - 1);
    if (maximum < minimum) return;
    final station = ((pointerStation + _grabOffset) * _supportStepsPerInch)
        .round();
    final next = station.clamp(minimum, maximum) / _supportStepsPerInch;
    if (widget.rack.isSharedSupport(next) || next == _previewStation) return;
    setState(() => _previewStation = next);
  }

  void _finishSupportDrag({required bool save}) {
    final support = _draggingSupport;
    if (support == null) return;
    if (save && _previewStation != support.station) {
      final undo = widget.rack.captureSupportUndo();
      if (widget.rack.moveSupport(support.index, _previewStation!)) {
        _undoSupportEdit = undo;
      }
    }
    setState(() {
      _draggingSupport = null;
      _previewStation = null;
    });
  }

  void _setRackZoom({required bool detail}) {
    setState(() {
      _detailView = detail;
      if (!detail) _tightTopFit = false;
    });
    if (!detail || _topViewport.isEmpty) {
      _transform.value = Matrix4.identity();
      return;
    }
    final fit = _RackDrawing.fitScale(_plan, _topViewport, tight: _tightTopFit);
    _transform.rackSize =
        Size(_plan.bounds.width * fit, _plan.bounds.height * fit);
    final zoom = math.max(1.35, 3.0 / fit);
    final firstLeg =
        _plan.legs.where((leg) => leg.start != leg.end).firstOrNull;
    final delta =
        firstLeg == null ? Offset.zero : firstLeg.end - firstLeg.start;
    final center = _topViewport.center(Offset.zero);
    final focalPoint = firstLeg == null
        ? center
        : center + (firstLeg.start - _plan.bounds.center) * fit;
    final target = delta == Offset.zero
        ? center
        : center - delta / delta.distance * (_topViewport.shortestSide * .18);
    final translation = target - focalPoint * zoom;
    _transform.value = Matrix4.diagonal3Values(zoom, zoom, 1)
      ..setTranslationRaw(translation.dx, translation.dy, 0);
  }

  void _showSideDetail() {
    final viewport = _sideTransform.viewport;
    if (viewport.isEmpty) return;
    const zoom = 1.65;
    final center = viewport.center(Offset.zero);
    final focalPoint = _sideTransform.toScene(center);
    final translation = center - focalPoint * zoom;
    _sideTransform.value = Matrix4.diagonal3Values(zoom, zoom, 1)
      ..setTranslationRaw(translation.dx, translation.dy, 0);
  }

  @override
  void dispose() {
    _transform.dispose();
    _sideTransform.dispose();
    _wallTransform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wallOutlets = {..._plan.wallKickOutlets, ..._plan.verticalWallOutlets};
    final wallOutlet = wallOutlets
        .firstWhereOrNull((leg) => leg.stage == (_wallView ? _wallStage : _selectedStage)) ??
        wallOutlets.lastOrNull;
    final stage = _selectedStage == null ? null : _plan.stages[_selectedStage!];
    final turn = _plan.turns[_selectedStage];
    final kick = _plan.kickDimensions[_selectedStage];
    final kickSlope = _plan.kickSlopes[_selectedStage];
    final pipe = turn != null
        ? _selectedPipe ?? turn.inside
        : kick == null ? null : _selectedPipe ?? 0;
    final offset = _plan.offsets[_selectedStage];
    final wallSummary = _selectedStage == null ? null
        : _wallView && _selectedWallStraight != null
            ? 'Stage ${_selectedStage! + 1} · Straight Pipe · '
                '${RackState.inchFmt(stage!.savedResult!.panelStraightCuts[_selectedWallStraight!])}'
            : _wallView && _selectedPipe != null
            ? _plan.wall90Readout(_selectedStage!, _selectedPipe!)
            : _sideView ? _plan.wall90Readout(_selectedStage!, 0) : null;
    final positions = widget.rack.supportPositions;
    final selected = _selectedSupport;
    final station = selected != null && selected < positions.length
        ? _previewStation ?? positions[selected] : null;
    final supports = [
      for (var i = 0; i < positions.length; i++)
        if (_plan.supportAt(i, i == selected ? station ?? positions[i] : positions[i],
                i == 0 ? 0 : positions[i - 1])
            case final support?)
          support,
    ];
    final selectedInTop = supports.firstWhereOrNull((item) => item.index == selected);
    final support = (_sideView || _wallView) && selected != null && station != null
        ? _plan.sideSupportAt(selected, station, selected == 0 ? 0 : positions[selected - 1])
            ?? (_wallView ? selectedInTop : null)
        : selectedInTop;
    return SafeArea(
      child: RotatedBox(
        quarterTurns: 1,
        child: Material(
          color: const Color(0xFF101215),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    const Flexible(
                      child: Text('Expanded Rack View',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)),
                    ),
                    Expanded(
                      flex: 4,
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (_plan.legs.isNotEmpty) ...[
                            _viewButton('Top', _RackView.top),
                            _viewButton('Side', _RackView.side),
                            if (wallOutlet != null) ...[
                                _viewButton('Wall', _RackView.wall),
                            ],
                          ],
                          _strutMenu(),
                          _toolbarButton('Undo', _undoSupportEdit == null ? null : () {
                            _undoSupportEdit!();
                            setState(() {
                              _undoSupportEdit = null;
                              _selectedSupport = null;
                            });
                          }, tooltip: 'Undo strut edit'),
                          if (_view == _RackView.top)
                            _toolbarButton('Rotate', () {
                              setState(() {
                                _quarterTurns = (_quarterTurns + 1) % 4;
                                _plan = _RackPlan(widget.rack, widget.strutLength, _quarterTurns);
                              });
                              if (_detailView) {
                                _setRackZoom(detail: true);
                              } else {
                                _transform.value = Matrix4.identity();
                              }
                            }, tooltip: 'Rotate rack view'),
                          if (_sideView)
                            _toolbarButton('Detail', _showSideDetail),
                          if (_view == _RackView.top)
                            _toolbarButton('Detail', () => _setRackZoom(detail: true),
                                active: _detailView),
                          _toolbarButton('Fit All', () {
                            if (_wallView) {
                              _wallTransform.value = Matrix4.identity();
                            } else if (_sideView) {
                              _sideTransform.value = Matrix4.identity();
                            } else {
                              _setRackZoom(detail: false);
                            }
                          }, active: !_detailView || _view != _RackView.top),
                          _toolbarButton('Close', () => Navigator.of(context).pop(),
                              tooltip: 'Close rack view'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(builder: (context, constraints) {
                  final size = constraints.biggest;
                  if (size.isEmpty) return const SizedBox.shrink();
                  if (_wallView && wallOutlet != null) {
                    final wall = _WallElevation(_plan, wallOutlet, size,
                        _wallTransform)
                      ..selectedStage = _selectedStage
                      ..selectedPipe = _selectedPipe
                      ..selectedStraight = _selectedWallStraight
                      ..selectedSupport = selected
                      ..selectedCoupling = _selectedCoupling;
                    for (var i = 0; i < positions.length; i++) {
                      final item = wall.supportAtStation(i,
                          i == selected ? station! : positions[i],
                          i == 0 ? 0 : i - 1 == selected ? station! : positions[i - 1]);
                      if (item != null) wall.supports.add(item);
                    }
                    final viewer = InteractiveViewer(
                      key: _wallViewportKey,
                      transformationController: _wallTransform,
                      panAxis: PanAxis.aligned,
                      maxScale: 16,
                      interactionEndFrictionCoefficient: 1e-12,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) => setState(() {
                          final at = details.localPosition;
                          if (_placingSupport) {
                            _placeSupport(wall.previewSupport(at, positions));
                            return;
                          }
                          if (_removingSupport) {
                            _removeSupportAt(wall.supportNear(at));
                            return;
                          }
                          _selectedSupport = wall.supportNear(at,
                              bodyTolerance: wall.hitAt(at) == null ? 7 : 2)?.index;
                          _showSupportActions = _selectedSupport != null;
                          _selectedCoupling = _selectedSupport == null
                              ? wall.couplingNear(at) : null;
                          final hit = _selectedSupport == null &&
                                  _selectedCoupling == null
                              ? wall.hitAt(at) : null;
                          _selectedStage = hit?.$1;
                          _selectedPipe = hit != null &&
                                  _plan.stages[hit.$1].type != RunSegmentType.straight
                              ? hit.$2 : null;
                          _selectedWallStraight = hit == null || hit.$2 == null
                              ? null : wall.straightAt(at, hit.$1, hit.$2!);
                        }),
                        child: CustomPaint(
                          key: const ValueKey('rack-wall-elevation'),
                          size: size,
                          painter: wall,
                        ),
                      ),
                    );
                    final controls = _withStrutAction(
                      viewer: viewer,
                      viewport: size,
                      controller: _wallTransform,
                      support: _showSupportActions
                          ? wall.supports.firstWhereOrNull((item) => item.index == selected)
                          : null,
                      center: (item) => wall.screen(item.center),
                      halfWidth: wall.supportHalfWidth,
                    );
                    Offset scenePoint(Offset global) {
                      final box = _wallViewportKey.currentContext!.findRenderObject()! as RenderBox;
                      return _wallTransform.toScene(box.globalToLocal(global));
                    }
                    return Stack(clipBehavior: Clip.hardEdge, children: [
                      Positioned.fill(child: controls),
                      for (final item in wall.supports)
                        AnimatedBuilder(
                          animation: _wallTransform,
                          builder: (context, child) {
                            final center = MatrixUtils.transformPoint(
                                _wallTransform.value, wall._supportHandle(item));
                            final zoom = _wallTransform.value.getMaxScaleOnAxis();
                            final hitSize = 40 * _strutHandleUnit(zoom) * zoom;
                            return Positioned(
                              left: center.dx - hitSize / 2,
                              top: center.dy - hitSize / 2,
                              width: hitSize,
                              height: hitSize,
                              child: child!,
                            );
                          },
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            dragStartBehavior: DragStartBehavior.down,
                            onTap: () => setState(() {
                              if (_removingSupport) {
                                _removeSupportAt(item);
                                return;
                              }
                              _selectedStage = null;
                              _selectedPipe = null;
                              _selectedCoupling = null;
                              _placingSupport = false;
                              _selectedSupport = item.index;
                              _showSupportActions = true;
                            }),
                            onPanStart: (details) => _beginSupportDrag(
                                item, wall.stationAt(scenePoint(details.globalPosition), item.leg)),
                            onPanUpdate: (details) {
                              if (_draggingSupport case final active?) {
                                _updateSupportDrag(wall.stationAt(
                                    scenePoint(details.globalPosition), active.leg));
                              }
                            },
                            onPanEnd: (_) => _finishSupportDrag(save: true),
                            onPanCancel: () => _finishSupportDrag(save: false),
                          ),
                        ),
                    ]);
                  }
                  if (_sideView) {
                    final drawing = _RackSideDrawing(
                        _plan, size, [
                          for (var i = 0; i < positions.length; i++)
                            if (_plan.sideSupportAt(i,
                                i == selected ? station! : positions[i],
                                i == 0 ? 0 : positions[i - 1])
                                case final item? when _plan.sideLegs.contains(item.leg))
                              item,
                        ], selected, _selectedStage, _sideTransform,
                        selectedPiece: _selectedSidePiece);
                    _sideTransform
                      ..viewport = size
                      ..rackSize = drawing.contentSize;
                    final viewer = InteractiveViewer(
                      key: const ValueKey('rack-side-viewport'),
                      transformationController: _sideTransform,
                      constrained: false,
                      panAxis: PanAxis.aligned,
                      boundaryMargin: const EdgeInsets.all(double.infinity),
                      interactionEndFrictionCoefficient: 1e-12,
                      minScale: 1,
                      maxScale: 24,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) {
                          final pointer = details.localPosition;
                          if (_placingSupport) {
                            setState(() => _placeSupport(
                                drawing.previewSupport(pointer, positions)));
                            return;
                          }
                          if (_removingSupport) {
                            setState(() => _removeSupportAt(
                                drawing.supportAt(pointer, forTap: true)));
                            return;
                          }
                          if (drawing.wallCalloutRect?.contains(pointer) == true) {
                            _selectView(_RackView.wall);
                            return;
                          }
                          setState(() {
                            _selectedSupport =
                                drawing.supportAt(pointer, forTap: true)?.index;
                            _showSupportActions = _selectedSupport != null;
                            _selectedStage = _selectedSupport == null
                                ? drawing.stageAt(pointer) : null;
                            _selectedSidePiece = _selectedStage == null
                                ? null : drawing.pieceAt(pointer);
                            _selectedPipe = null;
                          });
                        },
                        onLongPressStart: (details) {
                          final pointer = details.localPosition;
                          final support = drawing.supportAt(pointer);
                          if (support == null) return;
                          _beginSupportDrag(support,
                              drawing.stationAt(pointer, support.leg));
                        },
                        onLongPressMoveUpdate: (details) {
                          final support = _draggingSupport;
                          if (support == null) return;
                          _updateSupportDrag(drawing.stationAt(
                              details.localPosition, support.leg));
                        },
                        onLongPressEnd: (_) => _finishSupportDrag(save: true),
                        onLongPressCancel: () => _finishSupportDrag(save: false),
                        child: CustomPaint(
                          key: const ValueKey('rack-side-run'),
                          size: size,
                          painter: drawing,
                        ),
                      ),
                    );
                    return _withStrutAction(
                      viewer: viewer,
                      viewport: size,
                      controller: _sideTransform,
                      support: _showSupportActions ? support : null,
                      center: (strut) => drawing._screen(strut.center),
                      halfWidth: drawing._supportHalfWidth,
                    );
                  }
                  final drawing = _RackDrawing(_plan, size, _selectedStage,
                      pipe, supports, selected, _selectedCoupling, _transform,
                      tightFit: _tightTopFit)
                    ..showSupportDimension = _draggingSupport == null;
                  _topViewport = size;
                  _transform
                    ..viewport = size
                    ..rackSize = Size(_plan.bounds.width * drawing.scale,
                        _plan.bounds.height * drawing.scale);
                  final viewer = InteractiveViewer(
                    transformationController: _transform,
                    constrained: false,
                    panAxis: PanAxis.aligned,
                    // The controller bounds movement by the drawing rather
                    // than the blank area around it.
                    boundaryMargin: const EdgeInsets.all(double.infinity),
                    interactionEndFrictionCoefficient: 1e-12,
                    minScale: 1,
                    maxScale: math.max(12.0, 8 / drawing.scale),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onLongPressStart: (details) =>
                          _startSupportDrag(drawing, details.localPosition),
                      onLongPressMoveUpdate: (details) {
                        final support = _draggingSupport;
                        if (support == null) return;
                        _updateSupportDrag(drawing.stationAt(
                            details.localPosition, support.leg));
                      },
                      onLongPressEnd: (_) => _finishSupportDrag(save: true),
                      onLongPressCancel: () => _finishSupportDrag(save: false),
                      onTapUp: (details) {
                        setState(() {
                          final scale = _transform.value.getMaxScaleOnAxis();
                          final pointer = details.localPosition;
                          if (_placingSupport) {
                            _placeSupport(drawing.previewSupport(pointer, positions));
                            return;
                          }
                          final handle = drawing.supportAt(pointer, 22 * _strutHandleUnit(scale),
                              handlesOnly: true);
                          if (_removingSupport) {
                            _removeSupportAt(handle ?? drawing.supportAt(pointer, 9 / scale));
                            return;
                          }
                          final pipeStage = drawing.stageAt(pointer, 7 / scale);
                          final strut = handle ??
                              drawing.supportAt(pointer, (pipeStage == null ? 9 : 2) / scale);
                          _selectedCoupling = strut == null
                              ? drawing.couplingAt(pointer, 8 / scale)
                              : null;
                          _selectedSupport = strut?.index;
                          _showSupportActions = _selectedSupport != null;
                          final stageIndex = _selectedSupport == null &&
                                  _selectedCoupling == null
                              ? pipeStage ?? drawing.stageAt(
                                  details.localPosition, 24 / scale)
                              : null;
                          _selectedPipe =
                              stageIndex != null && stageIndex == _selectedStage
                                  ? drawing.pipeAt(pointer, stageIndex) ??
                                      _selectedPipe
                                  : null;
                          _selectedStage = stageIndex;
                        });
                      },
                      child: CustomPaint(size: size, painter: drawing),
                    ),
                  );
                  return _withStrutAction(
                    viewer: viewer,
                    viewport: size,
                    controller: _transform,
                    support: _showSupportActions ? support : null,
                    center: (strut) => drawing._screen(strut.center),
                    halfWidth: (strut) => _plan.isStackedInTop(strut.leg)
                        ? 0
                        : drawing.plan.profiles[strut.leg.stage]
                          .fold(strut.width / 2, (edge, pipe) => math.max(
                              edge, pipe.center.abs() + pipe.diameter / 2)) *
                          drawing.scale,
                  );
                }),
              ),
              if (!_showTips)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
                  child: Align(alignment: Alignment.centerRight, child: _tipsButton()),
                ),
              if (_showTips) Container(
                key: const ValueKey('rack-info-bar'),
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF20272B),
                  border: Border.all(color: Colors.white38),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(children: [
                  SizedBox(height: 42, child: Center(child: Text(
                    _placingSupport
                            ? 'Tap where you want to add the strut'
                            : _removingSupport ? 'Tap a strut to remove it'
                            : _wallView && selected == null &&
                                _selectedCoupling == null && stage == null
                            ? 'Wall view'
                            : _sideView && _selectedSidePiece != null
                                ? '${_selectedSidePiece!.description}'
                                    '${kickSlope == null ? '' : ' · ${kickSlope.description}'}'
                            : _sideView && stage?.isBoxTransition == true
                                ? _boxStartReadout(stage!)
                                : _selectedCoupling != null
                                    ? 'Coupling · ${_rackInches(_selectedCoupling!)} from run start'
                                    : selected != null && station != null
                                        ? (_draggingSupport != null
                                            ? selected == positions.length - 1 && _plan.panelEndStation != null
                                                ? _supportReadout(selected, positions, support)
                                                    .replaceFirst('Strut', 'Moving strut')
                                                : 'Moving strut ${selected + 1}'
                                            : _supportReadout(selected, positions, support))
                                        : stage?.type == RunSegmentType.fitting
                                            ? '${stage!.label} · ${_rackInches(_plan.stageStarts[_selectedStage!])} from start'
                                            : wallSummary != null
                                                ? wallSummary
                                            : stage == null
                                                ? 'Hold a strut dot to move it'
                                                : turn != null
                                                    ? 'Stage ${_selectedStage! + 1} · ${turn.pipeLabel(pipe!)} · '
                                                        'In ${_rackInches(turn.before + turn.extra(pipe))} · '
                                                        'Out ${_rackInches(turn.after + turn.extra(pipe))} to back of 90'
                                                    : kick != null && pipe != null
                                                        ? 'Stage ${_selectedStage! + 1} · Kick 90 · '
                                                            '${pipe == 0 ? 'Inside pipe (Pipe 1)' : 'Pipe ${pipe + 1}'} · '
                                                            'Leg ${_rackInches(kick[pipe].leg)} · '
                                                            'Stub ${_rackInches(kick[pipe].stub)}'
                                                            '${kickSlope == null ? '' : ' · ${kickSlope.description}'}'
                                                    : 'Stage ${_selectedStage! + 1} · ${stage.label} · '
                                                        '${offset == null ? _rackInches(stage.supportLength) : 'Finished ${_rackInches(offset.finishedLength)}'}'
                                                        '${stage.has90Corner ? ' · '
                                                            '${_rackInches(stage.distanceBefore90!)} in / '
                                                            '${_rackInches(stage.distanceAfter90 ?? 0)} out' : ''}'
                                                        '${offset == null ? '' : ' · ${offset.description}'}',
                    key: const ValueKey('rack-selection-readout'),
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ))),
                  const Divider(height: 8, color: Colors.white24),
                  SizedBox(height: 38, child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 90),
                        child: Text(
                          _placingSupport
                              ? 'Tap the run to place one strut · Cancel exits placement'
                              : _removingSupport
                              ? 'Tap a strut to remove it · Cancel exits removal'
                              : 'Pinch to zoom · Drag to pan · Tap pipes to measure · Drag strut dots to move',
                          style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.15),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Align(alignment: Alignment.centerRight, child: _tipsButton()),
                    ],
                  )),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _boxStartReadout(RunSegment stage) {
    final profile = RackBoxStartPainter.fromStage(widget.rack, stage);
    return '90 Up from Box · Back of 90 ${_rackInches(profile.rise)} · '
        'Off wall ${_rackInches(profile.run)}'
        '${profile.verticalSupport == null ? '' : ' · Strut ${_rackInches(profile.verticalSupport!)} from box'}'
        '${profile.horizontalSupport == null ? '' : ' · Strut ${_rackInches(profile.horizontalSupport!)} off wall'}';
  }

  String _supportReadout(int index, List<double> positions, _RackSupport? support) {
    final station = _previewStation ?? positions[index];
    final String reference;
    if (index == 0) {
      reference = '${_rackInches(station)} from ${_plan.startsAtBox ? 'box' : 'run start'}';
    } else {
      final span = support == null ? null : _plan.outsideSupportSpan(support);
      final distance = _rackInches(station - positions[index - 1]);
      reference = span != null
          ? '${_rackInches(span.length)} along outside pipe from previous strut'
          : support != null && _plan.supportSpanCrosses90(support)
              ? '$distance layout distance from previous strut'
              : '$distance from previous strut';
    }
    final shared =
        widget.rack.isSharedSupport(station) ? ' · Shared before split' : '';
    var next = '';
    if (_wallView && index + 1 < positions.length) {
      final nextSupport = _plan.sideSupportAt(index + 1, positions[index + 1], station);
      final span = nextSupport == null ? null : _plan.outsideSupportSpan(nextSupport);
      next = span == null
          ? ' · ${_rackInches(positions[index + 1] - station)} to next strut'
          : ' · ${_rackInches(span.length)} along outside pipe to next strut';
    }
    var box = '';
    final end = _plan.panelEndStation;
    if (index == positions.length - 1 && end != null) {
      final endpoint = _plan.sideSupportAt(index + 1, end, station);
      final span = endpoint == null ? null : _plan.outsideSupportSpan(endpoint);
      final crossesBend = endpoint != null && _plan.supportSpanCrosses90(endpoint);
      final gap = span?.length ?? end - station;
      if (gap >= 0) {
        final path = crossesBend ? (span == null ? ' layout distance' : ' along outside pipe') : '';
        box = ' · ${_rackInches(gap)}$path to box / panel entry'
            '${gap > 36.001 ? ' · Over 36" from box' : ''}';
      }
    }
    return 'Strut ${index + 1} · $reference$next$box$shared';
  }

}

double _strutHandleUnit(double zoom) =>
    (1 + (math.sqrt(zoom) - 1) * .35).clamp(1.0, 1.6) / zoom;

void _drawPanelSupportGap(Canvas canvas, Offset from, Offset to,
    Offset normal, double gap, double unit) {
  final color = gap > 36.001 ? Colors.amber : const Color(0xFF6BE5A7);
  final ink = Paint()..color = color..strokeWidth = 1.25 * unit;
  final tick = normal * (5 * unit);
  canvas.drawLine(from, to, ink);
  canvas.drawLine(from - tick, from + tick, ink);
  canvas.drawLine(to - tick, to + tick, ink);
  final text = TextPainter(
    text: TextSpan(text: 'To box ${_rackInches(gap)}',
        style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700)),
    textDirection: TextDirection.ltr,
  )..layout();
  final size = text.size * unit;
  final depth = normal.dx.abs() * size.width + normal.dy.abs() * size.height;
  final origin = (from + to) / 2 + normal * (depth / 2 + 5 * unit) - size.center(Offset.zero);
  canvas.drawRect((origin & size).inflate(2 * unit),
      Paint()..color = const Color(0xFF101215));
  _paintRackText(canvas, text, origin, unit);
  text.dispose();
}

void _paintRackText(Canvas canvas, TextPainter text, Offset origin, double unit) {
  if (unit == 1) {
    text.paint(canvas, origin);
    return;
  }
  canvas.save();
  canvas.translate(origin.dx, origin.dy);
  canvas.scale(unit);
  text.paint(canvas, Offset.zero);
  canvas.restore();
}

typedef _PipeProfile = ({double center, double diameter});
typedef _SidePiece = ({
  double start,
  double end,
  String description,
  bool boxBend,
});
typedef _RackLeg = ({
  Offset start,
  Offset end,
  Offset sideStart,
  Offset sideEnd,
  double station,
  double length,
  int stage,
  double stationInset,
  double stationSpan,
});
typedef _RackSupport = ({
  int index,
  double station,
  double previousStation,
  _RackLeg leg,
  Offset center,
  Offset normal,
  double width,
});
typedef _OutsideSupportSpan = ({int stage, int pipe, double length});

Offset _pointAt(_RackLeg leg, double station) {
  final delta = leg.end - leg.start;
  if (delta == Offset.zero) return leg.start;
  final distance =
      leg.stationInset + (station - leg.station) / leg.length * leg.stationSpan;
  return leg.start + delta / delta.distance * distance;
}

typedef _RackCoupling = ({_RackLeg leg, double station, _PipeProfile pipe});

void _drawCouplingGroup(Canvas canvas, List<(Offset, double)> sleeves,
    double angle, double uiUnit, bool selected) {
  final border = Paint()
    ..color = selected ? const Color(0xFF6BE5A7) : const Color(0xFFE6BB81)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.15 * uiUnit;
  for (var i = 1; i < sleeves.length; i++) {
    if ((sleeves[i].$1 - sleeves[i - 1].$1).distance < 5.5 * uiUnit) {
      canvas.drawLine(sleeves.first.$1, sleeves.last.$1, border);
      return;
    }
  }
  final fill = Paint()..color = const Color(0xFF101215);
  for (final (center, diameter) in sleeves) {
    final sleeve = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: math.max(7 * uiUnit, diameter),
        height: math.max(4 * uiUnit, diameter + .8 * uiUnit),
      ),
      Radius.circular(uiUnit),
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.drawRRect(sleeve, fill);
    canvas.drawRRect(sleeve, border);
    canvas.restore();
  }
}

typedef _RackOffset = ({
  double lead,
  double advance,
  double tail,
  double travelStationLength,
  double lateral,
  double rise,
  double finishedLength,
  String description,
});

typedef _KickPipeDimensions = ({double leg, double stub});
typedef _KickSlope = ({double advance, double rise, double lateral, String description});

class _ParallelKickOutlet {
  const _ParallelKickOutlet(this.heading, this.side, this.edge, this.multiplier);

  final Offset heading;
  final double side, edge, multiplier;
  Offset get normal => Offset(-heading.dy, heading.dx);
  double distanceFromEdge(double center) => edge - center * side;
  Offset endAt(Offset reference, double center) =>
      reference + heading * (distanceFromEdge(center) * multiplier);
}

class _CrossRackKickOutlet {
  const _CrossRackKickOutlet(this.heading);

  final Offset heading;
  Offset get normal => Offset(-heading.dy, heading.dx);
  Offset at(Offset reference, double center) => reference + normal * center;
}

class _WallKick {
  const _WallKick(this.heading, this.turnSide, this.insideEdge, this.slope,
      {required this.matchesBendStart});

  final Offset heading;
  final double turnSide, insideEdge;
  final _KickSlope slope;
  final bool matchesBendStart;

  Offset get across => Offset(-heading.dy, heading.dx);
  double spacing(double center) => insideEdge - center * turnSide;
  Offset cornerAt(Offset reference, double center) => reference + across * center;
  Offset sideBendAt(Offset reference, double center) =>
      matchesBendStart ? reference
          : reference + Offset(spacing(center) * slope.advance / slope.rise.abs(), 0);
  Offset sideEndAt(Offset reference, double center) =>
      reference - Offset(0, spacing(center) * slope.rise.sign);
}

class _RackTurn {
  _RackTurn(this.before, this.after, this.profile, this.radii, bool right)
      : order = List.generate(profile.length, (index) => index) {
    order.sort((a, b) =>
        (right ? -1 : 1) * profile[a].center.compareTo(profile[b].center));
  }

  final double before, after;
  final List<_PipeProfile> profile;
  final List<double> radii;
  final List<int> order;

  int get inside => order.first;
  int get outside => order.last;
  double extra(int pipe) =>
      (profile[pipe].center - profile[inside].center).abs();
  double radius(int pipe) => pipe < radii.length ? radii[pipe] : 0;
  String pipeLabel(int pipe) => pipe == inside
      ? 'Inside pipe'
      : pipe == outside
          ? 'Outside pipe'
          : 'Pipe ${order.indexOf(pipe) + 1} from inside';
}

class _RackPlan {
  _RackPlan(RackState rack, double strutLength, int quarterTurns)
      : stages = List.of(rack.runSequence),
        startsAtBox = rack.hubStartsAtBox {
    final currentPipes = <String, _PipeProfile>{};
    for (var i = 0; i < rack.allConduits.length; i++) {
      final pipe = rack.allConduits[i];
      currentPipes[pipe.id] = (
        center: i < rack.pipeProgressionOffsets.length
            ? rack.pipeProgressionOffsets[i]
            : 0,
        diameter: _diameter(pipe.size, pipe.conduitType.name),
      );
    }

    var point = Offset.zero;
    var sidePoint = Offset.zero;
    final initialHeading = const [
      Offset(1, 0),
      Offset(0, 1),
      Offset(-1, 0),
      Offset(0, -1),
    ][quarterTurns];
    var heading = initialHeading;
    var vertical = false;
    var verticalGrade = 0.0;
    Map<Object, double>? wallElevations;
    final activePaths = <Object>{};
    final firstHorizontalTurn = stages
        .where((stage) => stage.has90Corner && !stage.isBoxTransition)
        .map(_cornerDirection)
        .firstWhereOrNull((direction) => direction == 'left' || direction == 'right');
    final profileSign = firstHorizontalTurn == 'right' ? -1 : 1;
    for (var index = 0; index < stages.length; index++) {
      final stage = stages[index];
      stageStarts.add(length);
      final firstLegIndex = legs.length;
      final saved = stage.savedResult;
      final profile = <_PipeProfile>[
        if (saved != null)
          for (var i = 0;
              i < saved.pipes.length && i < saved.progression.length;
              i++)
            (
              center: saved.progression[i],
              diameter:
                  _diameter(saved.pipes[i].size, saved.pipes[i].conduitType)
            )
        else
          for (final id in stage.pipeIds ?? currentPipes.keys)
            if (currentPipes[id] case final pipe?) pipe,
      ];
      if (profile.isEmpty)
        profile.addAll(currentPipes.values.take(stage.multiplier));
      final left = profile.fold(
          0.0, (edge, p) => math.min(edge, p.center - p.diameter / 2));
      final right = profile.fold(
          0.0, (edge, p) => math.max(edge, p.center + p.diameter / 2));
      profiles.add([
        for (final pipe in profile)
          (
            center: (pipe.center - (left + right) / 2) * profileSign,
            diameter: pipe.diameter
          ),
      ]);
      final savedStrut = saved?.settings['strutLength'];
      final stageStrut =
          savedStrut == null ? strutLength : RackState.parseInches(savedStrut);
      struts.add(stageStrut > 0
          ? stageStrut
          : RackState.suggestedStrutLength(right - left));

      final direction = stage.has90Corner ? _cornerDirection(stage) : null;
      final wallTurn = wallElevations != null &&
          stage.has90Corner && !stage.isKick90 && !stage.isBoxTransition;
      final bendsUpOrDown = wallTurn && (direction == 'up' || direction == 'down');
      if (stage.type != RunSegmentType.straight && !wallTurn) {
        wallElevations = null;
      }
      final wall = wallElevations;
      final elevations = [
        if (wall != null)
          for (var i = 0; i < profiles[index].length; i++)
            wall[stage.pipePathAt(i)] ?? 0.0,
      ];

      void addLeg(Offset displacement, double inches,
          {double stationInset = 0,
          double? stationSpan,
          double? sideAdvance,
          double? rise}) {
        if (inches <= 0) return;
        final nextSide = sidePoint +
            Offset(
              -(sideAdvance ?? stationSpan ?? displacement.distance),
              -(rise ?? verticalGrade * inches),
            );
        final segment = (
          start: point,
          end: point + displacement,
          sideStart: sidePoint,
          sideEnd: nextSide,
          station: length,
          length: inches,
          stage: index,
          stationInset: stationInset,
          stationSpan: stationSpan ?? displacement.distance,
        );
        legs.add(segment);
        if (wall != null && displacement != Offset.zero) {
          stackedPlanLegs.add(segment);
          if (!bendsUpOrDown && elevations.isNotEmpty) {
            wallSideLines[segment] = [
              for (final elevation in elevations)
                (sidePoint + Offset(0, elevation),
                    nextSide + Offset(0, elevation)),
            ];
          }
        }
        point += displacement;
        sidePoint = nextSide;
        length += inches;
      }

      if (stage.type == RunSegmentType.fitting) {
        fittings.add((point, index, heading, struts[index]));
        addLeg(vertical ? Offset.zero : heading * stage.length, stage.length);
      } else if (stage.has90Corner) {
        final before = stage.distanceBefore90!;
        final after =
            stage.distanceAfter90 ?? math.max(0.0, stage.length - before);
        final fromBox = stage.isBoxTransition;
        if (stage.isKick90 && profiles[index].isNotEmpty) {
          kickDimensions[index] = [
            for (var pipe = 0; pipe < profiles[index].length; pipe++)
              _kickPipeDimensions(saved, pipe, leg: before, stub: after -
                  (saved?.panelStraightCuts ?? const <double>[]).fold(0.0, (sum, cut) => sum + cut)),
          ];
        }
        final hasPipeDimensions = wall == null && !fromBox &&
            !vertical &&
            !stage.isKick90 &&
            (direction == 'left' || direction == 'right') &&
            profiles[index].isNotEmpty &&
            before > 0 &&
            after > 0;
        final turn = hasPipeDimensions
            ? _RackTurn(
                before,
                after,
                profiles[index],
                [for (final pipe in saved?.pipes ?? []) pipe.clr],
                direction == 'right')
            : null;
        if (turn != null) turns[index] = turn;
        final inset =
            turn == null ? 0.0 : turn.profile[turn.inside].center.abs();
        final slope = stage.isKick90 && !fromBox && !vertical
            ? _kickSlope(stage, before, direction)
            : null;
        if (slope != null) {
          kickSlopes[index] = slope;
          final normal = _rightNormal(heading);
          var lateral = slope.lateral;
          var planExtension = 0.0;
          final lead = before - slope.advance;
          if (lateral != 0 && saved?.settings['kickStyle'] == 'parallel') {
            final angle = saved?.pipes.firstOrNull?.angle ??
                saved?.inputs['Kick angle'] ?? 0;
            final side = lateral.sign;
            final edge = profiles[index].fold(
                0.0, (edge, pipe) => math.max(edge, pipe.center * side));
            parallelOutlets[index] = _ParallelKickOutlet(
                heading, side, edge, bending.calculateCosecant(angle));
            // The nearest pipe travels the entered kick distance to the plane.
            lateral += side * edge;
          } else if (lateral != 0 && saved?.settings['kickStyle'] == 'perpendicular') {
            crossRackOutlets[index] = _CrossRackKickOutlet(heading);
          } else if (slope.rise != 0 && stage.isWallPlaneKick &&
              profiles[index].isNotEmpty) {
            final sign = direction == 'left' ? -1.0 : 1.0;
            final centers = profiles[index].map((pipe) => pipe.center * sign);
            final wallKick = _WallKick(
                heading, sign, centers.reduce(math.max), slope,
                matchesBendStart: stage.isMatchBendPlaneChange);
            wallKicks[index] = wallKick;
            final stagger = wallKick.sideBendAt(
                Offset.zero, centers.reduce(math.min) * sign).dx;
            // Provide room to draw the outside bend on short schematic legs.
            planExtension = math.max(0.0, stagger + 2 - lead);
          }
          final stationLead = lead == 0
              ? math.min(planExtension, before / 2)
              : lead;
          if (stationLead > 0) {
            addLeg(heading * (lead + planExtension), stationLead,
                sideAdvance: lead + planExtension);
          }
          addLeg(
            heading * slope.advance + normal * lateral,
            before - stationLead,
            sideAdvance: slope.advance,
            rise: slope.rise,
          );
          kickSlopeLegs.add(legs.last);
        } else {
          addLeg(fromBox || vertical ? Offset.zero : heading * (before + inset),
              before,
              stationSpan: fromBox || vertical ? 0 : before,
              rise: fromBox ? before : null);
        }
        if (fromBox) {
          heading = initialHeading;
          vertical = false;
          verticalGrade = 0;
        } else if (direction == 'up' || direction == 'down') {
          vertical = !vertical;
          verticalGrade = vertical ? (direction == 'up' ? 1.0 : -1.0) : 0.0;
        } else {
          heading = _rightNormal(heading) * (direction == 'left' ? -1 : 1);
          vertical = false;
          verticalGrade = 0;
        }
        final wallKick = wallKicks[index];
        final outletInset = wallKick == null ? inset : wallKick.insideEdge;
        final wallCorner = sidePoint;
        final wallInside = bendsUpOrDown && elevations.isNotEmpty
            ? elevations.reduce(direction == 'up' ? math.min : math.max)
            : 0.0;
        if (bendsUpOrDown) {
          wallElevations = null;
          sidePoint += Offset(0, wallInside);
        }
        final outletIndex = legs.length;
        addLeg(vertical ? Offset.zero : heading * (after + outletInset), after,
            stationInset: outletInset, stationSpan: vertical ? 0 : after,
            sideAdvance: wallKick == null ? null : 0);
        if (!fromBox && wallKick == null && !wallTurn && vertical && after > 0) {
          verticalWallOutlets.add(legs.last);
        }
        if (wallKick != null) {
          wallElevations = {
            for (var i = 0; i < profiles[index].length; i++)
              stage.pipePathAt(i):
                  wallKick.sideEndAt(Offset.zero, profiles[index][i].center).dy,
          };
          if (after > 0) wallKickOutlets.add(legs.last);
        }
        if (bendsUpOrDown && elevations.isNotEmpty && before > 0) {
          final incoming = legs[outletIndex - 1];
          final elbows = [
            for (final elevation in elevations)
              wallCorner + Offset(-(elevation - wallInside).abs(), elevation),
          ];
          wallSideLines[incoming] = [
            for (var i = 0; i < elevations.length; i++)
              (incoming.sideStart + Offset(0, elevations[i]), elbows[i]),
          ];
          if (after > 0) {
            wallSideLines[legs.last] = [
              for (final elbow in elbows) (elbow, Offset(elbow.dx, sidePoint.dy)),
            ];
          }
        }
      } else if (stage.type == RunSegmentType.bend) {
        final geometry = _offsetGeometry(stage);
        if (geometry != null) offsets[index] = geometry;
        if (!vertical && geometry != null) {
          offsetHeadings[index] = heading;
          addLeg(heading * geometry.lead, geometry.lead);
          addLeg(
              heading * geometry.advance +
                  _rightNormal(heading) * geometry.lateral,
              geometry.travelStationLength,
              sideAdvance: geometry.advance,
              rise: geometry.rise);
          addLeg(heading * geometry.tail, geometry.tail);
        } else {
          final direction = saved?.settings['offsetDirection'];
          final roll = saved?.inputs['Horizontal roll'] ?? 0;
          final offset = saved?.inputs['Offset height'] ?? 0;
          final inches = stage.supportLength;
          final lateral = roll > 0
              ? roll
              : (direction == '-1' || direction == '1' ? offset : 0.0);
          final signed = direction == '-1' ? -lateral : lateral;
          if (!vertical && lateral > 0 && inches > 0) {
            final shiftRun = math.min(inches, lateral);
            addLeg(
                heading * shiftRun + _rightNormal(heading) * signed, shiftRun);
            addLeg(heading * (inches - shiftRun), inches - shiftRun);
          } else {
            addLeg(vertical ? Offset.zero : heading * inches, inches);
          }
        }
      } else {
        addLeg(vertical ? Offset.zero : heading * stage.length, stage.length);
      }

      if (stage.type == RunSegmentType.fitting) {
        activePaths.clear();
        continue;
      }
      final paths = List<Object>.generate(stage.multiplier, stage.pipePathAt);
      activePaths.removeWhere((path) => !paths.contains(path));
      for (var i = 0; i < paths.length; i++) {
        final sticks = stage.stockStickCountAt(i);
        if (sticks == 0) continue;
        final connects = !activePaths.add(paths[i]);
        if (firstLegIndex == legs.length || i >= profiles[index].length)
          continue;
        final leg = legs[firstLegIndex];
        if (leg.start == leg.end) continue;
        final pipe = profiles[index][i];
        if (connects) {
          couplings.add((leg: leg, station: leg.station, pipe: pipe));
        }
        if (stage.type == RunSegmentType.straight) {
          for (var stick = 1; stick < sticks; stick++) {
            couplings.add((
              leg: leg,
              station: leg.station + stick * RunSegment.stockStickLength,
              pipe: pipe,
            ));
          }
        }
        final cuts = stage.savedResult?.panelStraightCuts;
        if (cuts != null && cuts.isNotEmpty) {
          final drop = legs.last;
          var station = drop.station + drop.length;
          for (final cut in cuts.reversed) {
            station -= cut;
            couplings.add((leg: drop, station: station, pipe: pipe));
          }
        }
      }
    }
    final points = [
      Offset.zero,
      for (final leg in legs) ...[
        leg.end,
        if (kickSlopeLegs.contains(leg))
          if (parallelOutlets[leg.stage] case final outlet?)
            for (final pipe in profiles[leg.stage])
              outlet.endAt(leg.end, pipe.center)
          else if (crossRackOutlets[leg.stage] case final outlet?)
            for (final pipe in profiles[leg.stage])
              outlet.at(leg.end, pipe.center),
      ],
    ];
    final padding = math.max(12.0, struts.fold(0.0, math.max) / 2 + 4);
    bounds = Rect.fromLTRB(
      points.map((p) => p.dx).reduce(math.min),
      points.map((p) => p.dy).reduce(math.min),
      points.map((p) => p.dx).reduce(math.max),
      points.map((p) => p.dy).reduce(math.max),
    ).inflate(padding);
    sideWallOutlet = wallKickOutlets.firstOrNull;
    sideLegs = sideWallOutlet == null
        ? legs
        : legs.take(legs.indexOf(sideWallOutlet!)).toList();
    final sidePoints = [
      Offset.zero,
      if (sideEndBox case final box?) ...[box.topLeft, box.bottomRight],
      if (sideWallPlane case (final top, final bottom)) ...[top, bottom],
      for (final leg in sideLegs) ...[
        leg.sideEnd,
        for (final (start, end) in wallSideLines[leg] ?? <(Offset, Offset)>[])
          ...[start, end],
        if (kickSlopeLegs.contains(leg))
          if (wallKicks[leg.stage] case final kick?)
            for (final pipe in profiles[leg.stage])
              kick.sideEndAt(leg.sideEnd, pipe.center),
      ],
    ];
    sideBounds = Rect.fromLTRB(
      sidePoints.map((p) => p.dx).reduce(math.min),
      sidePoints.map((p) => p.dy).reduce(math.min),
      sidePoints.map((p) => p.dx).reduce(math.max),
      sidePoints.map((p) => p.dy).reduce(math.max),
    ).inflate(12);
  }

  static Offset _rightNormal(Offset vector) => Offset(-vector.dy, vector.dx);

  double? get panelEndStation {
    if (legs.isEmpty) return null;
    final leg = legs.last;
    if (stages[leg.stage].savedResult?.settings.containsKey('panelEntryAboveFloor') != true) {
      return null;
    }
    return leg.station + leg.length;
  }

  Rect? get sideEndBox {
    if (sideLegs.isEmpty) return null;
    final leg = sideLegs.last;
    if (leg != legs.last || leg.sideStart.dx != leg.sideEnd.dx ||
        stages[leg.stage].savedResult?.settings.containsKey('panelEntryAboveFloor') != true) return null;
    final down = leg.sideEnd.dy > leg.sideStart.dy;
    return Rect.fromLTWH(leg.sideEnd.dx - 18,
        leg.sideEnd.dy - (down ? 0 : 54), 36, 54);
  }

  bool isStackedInTop(_RackLeg leg) =>
      stackedPlanLegs.contains(leg) || wallKickOutlets.contains(leg);

  double wallLengthForPipe(_RackLeg leg, int pipe) {
    if (kickDimensions[leg.stage] case final kick? when pipe < kick.length) {
      return kick[pipe].stub;
    }
    final lines = wallSideLines[leg];
    if (stages[leg.stage].has90Corner && lines != null && pipe < lines.length) {
      final (start, end) = lines[pipe];
      return (end - start).distance;
    }
    return leg.length;
  }

  String? wall90Readout(int stage, int pipe) {
    if (!stages[stage].has90Corner || stages[stage].isKick90) return null;
    final legsOfTurn = legs.where((leg) => leg.stage == stage).toList();
    if (legsOfTurn.length != 2 ||
        !legsOfTurn.every(wallSideLines.containsKey)) return null;
    final before = wallLengthForPipe(legsOfTurn.first, pipe);
    final cuts = stages[stage].savedResult?.panelStraightCuts ?? const <double>[];
    final after = wallLengthForPipe(legsOfTurn.last, pipe) - cuts.fold(0.0, (sum, cut) => sum + cut);
    final straight = cuts.isEmpty ? '' : ' · Straight ${cuts.map(RackState.inchFmt).join(' + ')}';
    return 'Stage ${stage + 1} · ${stages[stage].label} · Pipe ${pipe + 1} · '
        'Stub ${RackState.inchFmt(math.min(before, after))} · '
        'Leg ${RackState.inchFmt(math.max(before, after))}$straight';
  }

  (Offset, Offset)? get sideWallPlane {
    final leg = sideWallOutlet;
    if (leg == null) return null;
    final kick = wallKicks[leg.stage]!;
    var top = double.infinity;
    var bottom = double.negativeInfinity;
    for (final pipe in profiles[leg.stage]) {
      final elevation = kick.sideEndAt(leg.sideEnd, pipe.center).dy;
      top = math.min(top, elevation - pipe.diameter / 2);
      bottom = math.max(bottom, elevation + pipe.diameter / 2);
    }
    return (Offset(leg.sideStart.dx, top), Offset(leg.sideStart.dx, bottom));
  }

  static String? _cornerDirection(RunSegment stage) {
    final settings = stage.savedResult?.settings;
    // The earlier Same Angle drawing stored a vertical turn with the photo arrow.
    if (stage.isWallPlaneKick) {
      return stage.wallKickTurn;
    }
    return stage.direction ??
        settings?[stage.isKick90 ? 'kickVerticalTurn' : 'direction'] ??
        (stage.isKick90 ? (settings?['kickDirection']) : null);
  }

  static _RackOffset? _offsetGeometry(RunSegment stage) {
    final saved = stage.savedResult;
    if (saved == null || saved.settings['view'] != 'offset') return null;
    final direction = saved.settings['offsetDirection'];
    if (direction != '-1' &&
        direction != '1' &&
        direction != '0' &&
        direction != '2') return null;
    final angle = saved.inputs['Bend angle'] ?? 0.0;
    final distance = saved.inputs['Distance'] ?? double.nan;
    final height = saved.inputs['Offset height'] ?? 0.0;
    final inches = stage.supportLength;
    final rolling = saved.mode.toLowerCase().contains('rolling');
    final horizontal = direction == '-1' || direction == '1';
    final roll = rolling ? saved.inputs['Horizontal roll'] ?? 0.0 : 0.0;
    if (!(angle > 0 && angle < 90) ||
        !distance.isFinite ||
        !height.isFinite ||
        height < 0 ||
        !roll.isFinite ||
        roll < 0 ||
        (height == 0 && roll == 0) ||
        !inches.isFinite ||
        inches <= 0) {
      return null;
    }

    final fullStick = saved.settings['fullStick'] == 'true';
    final layout = bending.calculateOffsetLayout(
      verticalOffset: height,
      horizontalRoll: roll,
      angleDeg: angle,
      distanceToObstruction: distance,
      requestedFinishedOverallLength: inches,
      layoutDirection: saved.settings['layout'] == 'pastObstruction'
          ? bending.OffsetLayoutDirection.pastObstruction
          : bending.OffsetLayoutDirection.towardObstruction,
      useFullStick: fullStick,
      stockLength: inches,
    );
    final lead = layout.markB;
    final advance = layout.distanceBetweenBends - layout.shrink;
    final tail = layout.finishedOverallLength - lead - advance;
    if (!advance.isFinite || lead < 0 || tail < -1e-8) return null;

    // The rolling-offset input specifies a height and a left/right direction.
    final rise =
        rolling || !horizontal ? (direction == '2' ? -height : height) : 0.0;
    final lateral = (direction == '-1' ? -1 : 1) *
        (rolling ? roll : (horizontal ? height : 0.0));
    final description = [
      if (rise != 0) '${rise > 0 ? 'Rise' : 'Drop'} ${_rackInches(rise.abs())}',
      if (lateral != 0)
        '${_rackInches(lateral.abs())} ${lateral < 0 ? 'left' : 'right'}',
    ].join(' · ');
    return (
      lead: lead,
      advance: advance,
      tail: math.max(0.0, tail),
      travelStationLength: fullStick ? layout.distanceBetweenBends : advance,
      finishedLength: layout.finishedOverallLength,
      lateral: lateral,
      rise: rise,
      description: description,
    );
  }

  _RackSupport? supportAt(int index, double station, double previousStation) {
    for (final leg in legs) {
      if (station < leg.station || station > leg.station + leg.length) continue;
      final delta = leg.end - leg.start;
      if (delta == Offset.zero ||
          stages[leg.stage].type == RunSegmentType.fitting) {
        continue;
      }
      return (
        index: index,
        station: station,
        previousStation: previousStation,
        leg: leg,
        center: _pointAt(leg, station),
        normal: _rightNormal(delta / delta.distance),
        width: struts[leg.stage],
      );
    }
    return null;
  }

  static _KickSlope? _kickSlope(
      RunSegment stage, double leg, String? turnDirection) {
    final saved = stage.savedResult;
    final height = saved?.inputs['Kick height'] ?? 0;
    final angle = saved?.pipes.firstOrNull?.angle ??
        saved?.inputs['Kick angle'] ?? 0;
    if (!height.isFinite || height <= 0 ||
        !angle.isFinite || angle <= 0 || angle >= 90) return null;
    final advance = stage.matchBendRun ?? height / math.tan(angle * math.pi / 180);
    if (!advance.isFinite || advance <= 0 || advance > leg) return null;

    final verticalTurn = turnDirection == 'up' || turnDirection == 'down';
    final down = saved?.settings['kickVertical'] == 'down';
    final left = saved?.settings['kickDirection'] == 'left';
    final rise = verticalTurn ? 0.0 : (down ? -height : height);
    final lateral = verticalTurn ? (left ? -height : height) : 0.0;
    final displacement = verticalTurn
        ? '${_rackInches(height)} ${left ? 'left' : 'right'} · 90° $turnDirection'
        : '${down ? 'Drop' : 'Rise'} ${_rackInches(height)}';
    return (
      advance: advance,
      rise: rise,
      lateral: lateral,
      description: 'Kick ${angle.toStringAsFixed(angle % 1 == 0 ? 0 : 1)}° · $displacement',
    );
  }

  _RackSupport? sideSupportAt(int index, double station, double previousStation) {
    for (final leg in legs) {
      if (station < leg.station || station > leg.station + leg.length ||
          stages[leg.stage].type == RunSegmentType.fitting) continue;
      final delta = leg.sideEnd - leg.sideStart;
      if (delta == Offset.zero) continue;
      final fraction = (station - leg.station) / leg.length;
      final normal = _rightNormal(delta / delta.distance);
      var center = leg.sideStart + delta * fraction;
      var width = struts[leg.stage];
      if (wallSideLines[leg] case final lines?) {
        final positions = lines.map((line) {
          final relative = Offset.lerp(line.$1, line.$2, fraction)! - center;
          return relative.dx * normal.dx + relative.dy * normal.dy;
        }).toList();
        final first = positions.reduce(math.min);
        final last = positions.reduce(math.max);
        center += normal * ((first + last) / 2);
        width = math.max(width, last - first);
      }
      return (
        index: index,
        station: station,
        previousStation: previousStation,
        leg: leg,
        center: center,
        normal: normal,
        width: width,
      );
    }
    return null;
  }

  (double, double) supportDragRange(_RackLeg leg, {required bool side}) {
    final index = legs.indexOf(leg);
    var first = index;
    var last = index;
    Offset start(_RackLeg item) => side ? item.sideStart : item.start;
    Offset end(_RackLeg item) => side ? item.sideEnd : item.end;
    bool continues(_RackLeg a, _RackLeg b) {
      if (a.stage == b.stage ||
          stages[a.stage].type == RunSegmentType.fitting ||
          stages[b.stage].type == RunSegmentType.fitting ||
          (a.station + a.length - b.station).abs() > 1e-8 ||
          (end(a) - start(b)).distance > 1e-8) return false;
      final firstStep = (end(a) - start(a)) / a.length;
      final secondStep = (end(b) - start(b)) / b.length;
      if ((firstStep - secondStep).distance > 1e-8) return false;
      if (!side) return a.stationInset == 0 && b.stationInset == 0;
      final firstPlan = (a.end - a.start) / a.length;
      final secondPlan = (b.end - b.start) / b.length;
      return (firstPlan - secondPlan).distance < 1e-8;
    }

    while (first > 0 && continues(legs[first - 1], legs[first])) {
      first--;
    }
    while (last + 1 < legs.length && continues(legs[last], legs[last + 1])) {
      last++;
    }
    return (legs[first].station, legs[last].station + legs[last].length);
  }

  _OutsideSupportSpan? outsideSupportSpan(_RackSupport support) {
    if (support.index == 0) return null;
    _OutsideSupportSpan? span;
    for (var index = 0; index <= support.leg.stage; index++) {
      final stage = stages[index];
      final end = stageStarts[index] + stage.supportLength;
      if (end <= support.previousStation || stageStarts[index] >= support.station) {
        continue;
      }
      if (stage.type == RunSegmentType.fitting || offsets.containsKey(index)) return null;
      if (!stage.has90Corner) continue;
      final corner = stageStarts[index] + stage.distanceBefore90!;
      if (corner <= support.previousStation || corner >= support.station) continue;
      if (span != null) return null;
      final slope = kickSlopes[index];
      final turn = turns[index] ?? _samePlaneSupportTurn(index, slope);
      if (turn == null) {
        final wallLegs = legs.where((leg) => leg.stage == index && wallSideLines.containsKey(leg)).toList();
        final savedPipes = stage.savedResult?.pipes;
        if (wallLegs.length != 2 || savedPipes == null) return null;
        final incoming = wallSideLines[wallLegs.first]!;
        final outgoing = wallSideLines[wallLegs.last]!;
        for (var pipe = 0; pipe < math.min(savedPipes.length, incoming.length); pipe++) {
          final radius = savedPipes[pipe].clr;
          final before = corner - support.previousStation +
              (wallLegs.first.sideEnd.dx - incoming[pipe].$2.dx).abs();
          final after = support.station - corner +
              (outgoing[pipe].$1.dy - wallLegs.last.sideStart.dy).abs();
          if (!radius.isFinite || radius <= 0 || radius > math.min(before, after)) continue;
          final length = before + after - _bendLengthDeduction(radius, math.pi / 2);
          if (span == null || length > span.length) {
            span = (stage: index, pipe: pipe, length: length);
          }
        }
        if (span == null) return null;
        continue;
      }
      final pipe = turn.outside;
      final extra = turn.extra(pipe);
      final radius = turn.radius(pipe);
      if (!radius.isFinite || radius <= 0) return null;
      var before = corner - support.previousStation + extra;
      final after = support.station - corner + extra;
      if (slope != null) {
        final slopedRun = math.min(before, slope.advance);
        final slopedLength = math.sqrt(
            slope.advance * slope.advance + slope.rise * slope.rise);
        before += slopedRun * (slopedLength / slope.advance - 1);
        final angle = math.atan2(slope.rise.abs(), slope.advance);
        final tangent = radius * math.tan(angle / 2);
        if (slopedRun == slope.advance) {
          if (before - slopedLength < tangent || slopedLength - radius < tangent) {
            return null;
          }
          before -= _bendLengthDeduction(radius, angle);
        } else if (slopedLength - before < tangent) {
          return null;
        }
      }
      if (math.min(before, after) < radius) return null;
      span = (stage: index, pipe: pipe,
          length: before + after - _bendLengthDeduction(radius, math.pi / 2));
    }
    return span;
  }

  bool supportSpanCrosses90(_RackSupport support) {
    for (var index = 0; index <= support.leg.stage; index++) {
      final stage = stages[index];
      if (!stage.has90Corner) continue;
      final corner = stageStarts[index] + stage.distanceBefore90!;
      if (corner > support.previousStation && corner < support.station) return true;
    }
    return false;
  }

  // Replace the two straight tangents to the corner with the centerline arc.
  static double _bendLengthDeduction(double radius, double angle) =>
      radius * (2 * math.tan(angle / 2) - angle);

  _RackTurn? _samePlaneSupportTurn(int index, _KickSlope? slope) {
    final stage = stages[index];
    final saved = stage.savedResult;
    final direction = _cornerDirection(stage);
    final after = stage.distanceAfter90;
    if (saved?.settings['kickStyle'] != 'sameAngleSamePlane' ||
        slope == null || slope.rise == 0 ||
        (direction != 'left' && direction != 'right') ||
        after == null || after <= 0 || profiles[index].isEmpty) return null;
    return _RackTurn(stage.distanceBefore90!, after,
        profiles[index], [for (final pipe in saved!.pipes) pipe.clr],
        direction == 'right');
  }

  static double _diameter(String size, String type) {
    final key = RackState.parseInches(size).toString();
    final diameters = type == 'grc' ? bending.grcOD : bending.emtOD;
    return diameters[key] ?? RackState.parseInches(size);
  }

  static _KickPipeDimensions _kickPipeDimensions(
    SavedBendResult? saved,
    int pipe, {
    required double leg,
    required double stub,
  }) {
    if (pipe == 0 || saved == null || pipe >= saved.progression.length) {
      return (leg: leg, stub: stub);
    }
    final spacing = saved.progression[pipe];
    final angle = saved.inputs['Kick angle'] ?? 0;
    switch (saved.settings['kickStyle']) {
      case 'sameAngleSamePlane':
      case 'sameStartSamePlane':
        return (leg: leg + spacing, stub: stub + spacing);
      case 'sameAngle':
      case 'sameStart':
        return (leg: leg, stub: stub + spacing);
      case 'parallel' when angle > 0:
        return (leg: leg + spacing * bending.calculateCosecant(angle), stub: stub);
      default:
        return (leg: leg, stub: stub);
    }
  }

  final List<RunSegment> stages;
  final offsets = <int, _RackOffset>{};
  final offsetHeadings = <int, Offset>{};
  final turns = <int, _RackTurn>{};
  final kickDimensions = <int, List<_KickPipeDimensions>>{};
  final kickSlopes = <int, _KickSlope>{};
  final kickSlopeLegs = <_RackLeg>{};
  final parallelOutlets = <int, _ParallelKickOutlet>{};
  final crossRackOutlets = <int, _CrossRackKickOutlet>{};
  final wallKicks = <int, _WallKick>{};
  final wallKickOutlets = <_RackLeg>{};
  final verticalWallOutlets = <_RackLeg>{};
  final stackedPlanLegs = <_RackLeg>{};
  final wallSideLines = <_RackLeg, List<(Offset, Offset)>>{};
  final couplings = <_RackCoupling>[];
  final stageStarts = <double>[];
  final bool startsAtBox;
  final legs = <_RackLeg>[];
  final profiles = <List<_PipeProfile>>[];
  final struts = <double>[];
  final fittings = <(Offset, int, Offset, double)>[];
  late final Rect bounds;
  late final Rect sideBounds;
  late final _RackLeg? sideWallOutlet;
  late final List<_RackLeg> sideLegs;
  double length = 0;
  Offset get end => legs.isEmpty ? Offset.zero : legs.last.end;
}

// Orthographic elevation in the direction of the Same Angle outlet. Side
// uses running distance, so it cannot show the turn onto this wall face-on.
class _WallElevation extends CustomPainter {
  _WallElevation(this.plan, this.outlet, this.viewport, this.transform)
      : super(repaint: transform) {
    _buildProjection();
  }

  final _RackPlan plan;
  final _RackLeg outlet;
  final Size viewport;
  final TransformationController transform;
  final supports = <_RackSupport>[];
  int? selectedStage, selectedPipe, selectedSupport;
  int? selectedStraight;
  double? selectedCoupling;
  final runs = <_RackLeg, List<(Offset, Offset)>>{};
  late final Rect bounds;
  late final double scale;
  Rect? endBox;
  int? boxStage;
  double? panelEntryAboveFloor;
  double get _uiUnit => 1 / transform.value.getMaxScaleOnAxis();
  double get _handleUnit => _strutHandleUnit(transform.value.getMaxScaleOnAxis());
  double get _wallXSign => plan.wallKicks[outlet.stage]?.turnSide ?? 1;

  double _project(Offset point) {
    final kick = plan.wallKicks[outlet.stage];
    if (kick == null) return point.dx - outlet.start.dx;
    final alongWall = kick.across * kick.turnSide;
    final relative = point - outlet.start;
    return relative.dx * alongWall.dx + relative.dy * alongWall.dy;
  }

  void _buildProjection() {
    final kick = plan.wallKicks[outlet.stage];
    List<double>? dropPositions;
    for (final leg in plan.legs.skip(plan.legs.indexOf(outlet))) {
      if (leg == outlet) {
        if (kick == null) {
          dropPositions = [for (final pipe in plan.profiles[leg.stage]) pipe.center];
          runs[leg] = [for (final x in dropPositions)
            (Offset(x, leg.sideStart.dy), Offset(x, leg.sideEnd.dy))];
          continue;
        }
        runs[leg] = [
          for (final pipe in plan.profiles[leg.stage])
            (
              Offset(_project(kick.cornerAt(leg.start, pipe.center)),
                  kick.sideEndAt(leg.sideEnd, pipe.center).dy),
              Offset(_project(leg.end), kick.sideEndAt(leg.sideEnd, pipe.center).dy),
            ),
        ];
        continue;
      }
      final span = leg.end - leg.start;
      final from = _project(leg.start);
      final to = _project(leg.end);
      final lines = plan.wallSideLines[leg];
      if (span == Offset.zero && leg.sideStart.dy != leg.sideEnd.dy) {
        if (lines != null) {
          dropPositions = [
            for (final (start, _) in lines) from + leg.sideStart.dx - start.dx,
          ];
        }
        if (dropPositions == null) break;
        runs[leg] = [
          for (var pipe = 0; pipe < dropPositions.length; pipe++)
            (
              Offset(dropPositions[pipe], lines?[pipe].$1.dy ?? leg.sideStart.dy),
              Offset(dropPositions[pipe], lines?[pipe].$2.dy ?? leg.sideEnd.dy),
            ),
        ];
      } else if (lines != null && (to - from - span.distance).abs() < 1e-8) {
        runs[leg] = [
          for (final (start, end) in lines)
            (Offset(from, start.dy),
                Offset(to + leg.sideEnd.dx - end.dx, end.dy)),
        ];
      } else {
        break;
      }
    }

    final points = [
      for (final lines in runs.values)
        for (final (start, end) in lines) ...[start, end],
    ];
    final last = runs.keys.last;
    final nextStage = last.stage + 1;
    final endsAtFitting = nextStage < plan.stages.length &&
        plan.stages[nextStage].type == RunSegmentType.fitting;
    final down = last.sideEnd.dy > last.sideStart.dy;
    if (_vertical(last) && (endsAtFitting || nextStage == plan.stages.length)) {
      final height = double.tryParse(
          plan.stages[last.stage].savedResult?.settings['panelEntryAboveFloor'] ?? '');
      if (height != null && height.isFinite && height >= 0) {
        panelEntryAboveFloor = height;
      }
    }
    if (dropPositions != null && (endsAtFitting || panelEntryAboveFloor != null)) {
      final y = last.sideEnd.dy;
      final margin = panelEntryAboveFloor == null ? 4.0 : 6.0;
      final width = dropPositions.reduce(math.max) - dropPositions.reduce(math.min) + 2 * margin;
      // A schematic panel silhouette; actual enclosure sizing belongs to Box Layout.
      final depth = math.max(24.0, width * 1.5);
      endBox = Rect.fromLTRB(
          dropPositions.reduce(math.min) - margin, down ? y : y - depth,
          dropPositions.reduce(math.max) + margin, down ? y + depth : y);
      boxStage = endsAtFitting ? nextStage : last.stage;
      points.addAll([endBox!.topLeft, endBox!.bottomRight]);
    }
    bounds = Rect.fromLTRB(
      points.map((p) => p.dx).reduce(math.min),
      points.map((p) => p.dy).reduce(math.min),
      points.map((p) => p.dx).reduce(math.max),
      points.map((p) => p.dy).reduce(math.max),
    ).inflate(6);
    scale = math.min(math.max(1.0, viewport.width - 56) / bounds.width,
        math.max(1.0, viewport.height - 80) / bounds.height);
  }

  Offset screen(Offset point) {
    final delta = point - bounds.center;
    return viewport.center(const Offset(0, 12)) +
        Offset(delta.dx * _wallXSign, delta.dy) * scale;
  }

  bool _vertical(_RackLeg leg) => leg.start == leg.end;

  double stationAt(Offset pointer, _RackLeg leg) {
    final start = screen(Offset(_project(leg.start), leg.sideStart.dy));
    final delta = screen(Offset(_project(leg.end), leg.sideEnd.dy)) - start;
    if (_vertical(leg)) {
      return leg.station + (pointer.dy - start.dy) / delta.dy * leg.length;
    }
    return leg.station +
        ((pointer.dx - start.dx) * _wallXSign / scale - leg.stationInset) /
            leg.stationSpan * leg.length;
  }

  _RackSupport? supportAtStation(int index, double station, double previousStation) {
    for (final leg in runs.keys) {
      if (station < leg.station || station > leg.station + leg.length) continue;
      return _supportOnLeg(leg, index, station, previousStation);
    }
    return null;
  }

  _RackSupport? _supportOnLeg(
      _RackLeg leg, int index, double station, double previousStation) {
    final fraction = (station - leg.station) / leg.length;
    final vertical = _vertical(leg);
    final along = vertical
        ? leg.sideStart.dy + (leg.sideEnd.dy - leg.sideStart.dy) * fraction
        : _project(leg.start) + leg.stationInset + leg.stationSpan * fraction;
    final across = <double>[];
    for (final (start, end) in runs[leg]!) {
      final a = vertical ? start.dy : start.dx;
      final b = vertical ? end.dy : end.dx;
      if (along >= math.min(a, b) - 1e-8 && along <= math.max(a, b) + 1e-8) {
        across.add(vertical ? start.dx : start.dy);
      }
    }
    if (across.isEmpty) return null;
    final low = across.reduce(math.min);
    final high = across.reduce(math.max);
    final middle = (low + high) / 2;
    return (
      index: index, station: station, previousStation: previousStation, leg: leg,
      center: vertical ? Offset(middle, along) : Offset(along, middle),
      normal: vertical ? Offset(_wallXSign, 0) : const Offset(0, -1),
      width: math.max(high - low, plan.struts[leg.stage]),
    );
  }

  double supportHalfWidth(_RackSupport support) => support.width * scale / 2;

  Offset _supportEdge(_RackSupport support) =>
      screen(support.center) + support.normal * supportHalfWidth(support);

  Offset _supportHandle(_RackSupport support) =>
      _supportEdge(support) + support.normal * (12 * _handleUnit);

  _RackSupport? supportNear(Offset pointer, {double bodyTolerance = 7}) => supports.firstWhereOrNull((support) {
    final half = support.normal * supportHalfWidth(support);
    return (pointer - _supportHandle(support)).distance <= 20 * _handleUnit ||
        _distance(pointer, screen(support.center) - half, _supportEdge(support))
            <= bodyTolerance * _uiUnit;
  });

  _RackSupport? previewSupport(Offset pointer, List<double> positions) {
    _RackSupport? nearest;
    var closest = 32 * _uiUnit;
    for (final leg in runs.keys) {
      final station = (stationAt(pointer, leg) * _supportStepsPerInch).round() /
          _supportStepsPerInch;
      if (station <= leg.station || station >= leg.station + leg.length ||
          positions.contains(station)) continue;
      final support = _supportOnLeg(leg, -1, station, 0);
      if (support == null) continue;
      final half = support.normal * supportHalfWidth(support);
      final distance = _distance(
          pointer, screen(support.center) - half, _supportEdge(support));
      if (distance >= closest) continue;
      nearest = support;
      closest = distance;
    }
    return nearest;
  }

  double _distance(Offset point, Offset start, Offset end) {
    final delta = end - start;
    if (delta == Offset.zero) return (point - start).distance;
    final from = point - start;
    final fraction = ((from.dx * delta.dx + from.dy * delta.dy) /
        delta.distanceSquared).clamp(0.0, 1.0);
    return (from - delta * fraction).distance;
  }

  (int, int?)? hitAt(Offset pointer) {
    if (endBox case final box?
        when Rect.fromPoints(screen(box.topLeft), screen(box.bottomRight)).contains(pointer)) {
      return (boxStage!, null);
    }
    (int, int)? hit;
    var nearest = 10 * _uiUnit;
    for (final entry in runs.entries) {
      for (final (pipe, (start, end)) in entry.value.indexed) {
        final distance = _distance(pointer, screen(start), screen(end));
        final diameter = plan.profiles[entry.key.stage][pipe].diameter * scale;
        if (distance > math.max(10 * _uiUnit, diameter / 2 + 4 * _uiUnit) ||
            (hit != null && distance >= nearest)) continue;
        nearest = distance;
        hit = (entry.key.stage, pipe);
      }
    }
    return hit;
  }

  int? straightAt(Offset pointer, int stage, int pipe) {
    final cuts = plan.stages[stage].savedResult?.panelStraightCuts ?? const <double>[];
    if (cuts.isEmpty) return null;
    final drop = runs.keys.lastWhereOrNull((leg) => leg.stage == stage);
    if (drop == null) return null;
    final lines = runs[drop]!;
    if (pipe >= lines.length) return null;
    final (start, end) = lines[pipe];
    final relative = transform.value.getMaxScaleOnAxis();
    if (_distance(pointer, screen(start), screen(end)) >
        math.max(10 / relative, plan.profiles[stage][pipe].diameter * scale / 2 + 4 / relative)) {
      return null;
    }
    final station = stationAt(pointer, drop);
    var boundary = drop.station + drop.length - cuts.fold(0.0, (sum, cut) => sum + cut);
    for (var index = 0; index < cuts.length; index++) {
      final end = boundary + cuts[index];
      if (station >= boundary && station <= end) return index;
      boundary = end;
    }
    return null;
  }

  Iterable<(_RackCoupling, Offset)> get _couplings sync* {
    for (final coupling in plan.couplings) {
      final leg = coupling.leg;
      final lines = runs[leg];
      if (lines == null) continue;
      final pipe = plan.profiles[leg.stage].indexOf(coupling.pipe);
      if (pipe < 0 || pipe >= lines.length) continue;
      final (start, end) = lines[pipe];
      final center = _pointOnWallRun(leg, pipe, coupling.station);
      if (_distance(center, start, end) > 1e-8) continue;
      yield (coupling, center);
    }
  }

  Offset _pointOnWallRun(_RackLeg leg, int pipe, double station) {
    final (start, _) = runs[leg]![pipe];
    final fraction = (station - leg.station) / leg.length;
    return _vertical(leg)
        ? Offset(start.dx, leg.sideStart.dy + (leg.sideEnd.dy - leg.sideStart.dy) * fraction)
        : Offset(_project(leg.start) + leg.stationInset + leg.stationSpan * fraction, start.dy);
  }

  double? couplingNear(Offset pointer) {
    for (final (coupling, at) in _couplings) {
      if ((screen(at) - pointer).distance <= 7 * _uiUnit) return coupling.station;
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final strut = Paint()
      ..strokeWidth = math.max(2.0, scale * 1.625);
    const highlight = Color(0xFF6BE5A7);
    canvas.drawRect(Rect.fromPoints(screen(bounds.topLeft), screen(bounds.bottomRight))
        .inflate(12 * _uiUnit), Paint()..color = const Color(0x145CA9C8));
    for (final support in supports) {
      strut.color = support.index == selectedSupport || support.index == -1
          ? highlight : const Color(0xFF838E9D);
      final half = support.normal * supportHalfWidth(support);
      canvas.drawLine(screen(support.center) - half, _supportHandle(support), strut);
    }
    if (endBox case final box?) {
      final rect = Rect.fromPoints(screen(box.topLeft), screen(box.bottomRight));
      if (panelEntryAboveFloor case final height?) {
        final text = TextPainter(
          text: TextSpan(
            text: 'Box / panel entry\n${RackState.feetInchFmt(height)} above finished floor',
            style: TextStyle(color: Colors.white70, fontSize: 12 * _uiUnit),
          ),
          textDirection: TextDirection.ltr,
          textAlign: _wallXSign > 0 ? TextAlign.right : TextAlign.left,
        )..layout(maxWidth: size.width);
        final left = (_wallXSign > 0
                ? rect.left - text.width - 8 * _uiUnit
                : rect.right + 8 * _uiUnit)
            .clamp(0.0, math.max(0.0, size.width - text.width)).toDouble();
        final top = (rect.center.dy - text.height / 2)
            .clamp(0.0, math.max(0.0, size.height - text.height)).toDouble();
        text.paint(canvas, Offset(left, top));
        text.dispose();
      }
    }

    final conduit = Paint()
      ..strokeCap = StrokeCap.round;
    final legs = runs.keys.toList();
    for (var i = 0; i < legs.length; i++) {
      final leg = legs[i];
      final profile = plan.profiles[leg.stage];
      final lines = runs[leg]!;
      for (var pipe = 0; pipe < lines.length; pipe++) {
        final selected = leg.stage == selectedStage &&
            (selectedPipe == null || pipe == selectedPipe);
        conduit.color = selected && selectedStraight == null
            ? highlight : const Color(0xFFD2DEE7);
        final (start, end) = lines[pipe];
        final delta = end - start;
        if (delta == Offset.zero) continue;
        final direction = delta / delta.distance;
        final trimStart = _cornerTrim(legs, i - 1, pipe);
        final trimEnd = _cornerTrim(legs, i, pipe);
        final from = screen(start + direction * trimStart);
        final to = screen(end - direction * trimEnd);
        final diameter = pipe < profile.length ? profile[pipe].diameter : 1.0;
        conduit.strokeWidth = math.max(1.1 * _uiUnit, diameter * scale);
        final endsAtBox = endBox != null && i == legs.length - 1;
        conduit.strokeCap = endsAtBox ? StrokeCap.butt : StrokeCap.round;
        final cuts = plan.stages[leg.stage].savedResult?.panelStraightCuts ?? const <double>[];
        final outgoing = leg.station != plan.stageStarts[leg.stage];
        final straightStart = leg.station + leg.length - cuts.fold(0.0, (sum, cut) => sum + cut);
        final hasExtension = outgoing && cuts.isNotEmpty;
        if (selected && hasExtension) {
          canvas.drawLine(from, to, conduit..color = const Color(0xFFD2DEE7));
          var pieceStart = straightStart;
          if (selectedStraight == null) {
            canvas.drawLine(from, screen(_pointOnWallRun(leg, pipe, pieceStart)),
                conduit..color = highlight..strokeCap = StrokeCap.butt);
          } else {
            for (var index = 0; index < cuts.length; index++) {
              final pieceEnd = pieceStart + cuts[index];
              if (index == selectedStraight) {
                canvas.drawLine(screen(_pointOnWallRun(leg, pipe, pieceStart)),
                    screen(_pointOnWallRun(leg, pipe, pieceEnd)),
                    conduit..color = highlight..strokeCap = StrokeCap.butt);
              }
              pieceStart = pieceEnd;
            }
          }
        } else {
          canvas.drawLine(from, to, conduit);
        }
        if (trimEnd > 0) {
          final next = runs[legs[i + 1]]![pipe].$2 - end;
          final curveEnd = screen(end + next / next.distance * trimEnd);
          final control = screen(end);
          final curve = Path()
            ..moveTo(to.dx, to.dy)
            ..quadraticBezierTo(control.dx, control.dy, curveEnd.dx, curveEnd.dy);
          canvas.drawPath(curve, Paint()
            ..color = selected && selectedStraight == null
                ? highlight : const Color(0xFFD2DEE7)
            ..strokeWidth = conduit.strokeWidth
            ..style = PaintingStyle.stroke);
        }
      }
    }
    if (endBox case final box?) {
      canvas.drawRect(Rect.fromPoints(screen(box.topLeft), screen(box.bottomRight)),
          Paint()
            ..color = selectedStage == boxStage && selectedStraight == null
                ? highlight : Colors.white70
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5 * _uiUnit);
    }
    final couplingGroups = groupBy(_couplings, (item) => (item.$1.leg, item.$1.station));
    for (final entry in couplingGroups.entries) {
      final (leg, station) = entry.key;
      _drawCouplingGroup(canvas, [
        for (final (coupling, center) in entry.value)
          (screen(center), coupling.pipe.diameter * scale),
      ], _vertical(leg) ? math.pi / 2 : 0, _uiUnit, station == selectedCoupling);
    }
    _drawKickStart(canvas, highlight);
    final dimensionPipe = selectedPipe ??
        (selectedStage != null &&
            plan.stages[selectedStage!].type == RunSegmentType.straight ? 0 : null);
    if (dimensionPipe != null) _drawDimensions(canvas, dimensionPipe, highlight);
    if (supports.firstWhereOrNull((item) => item.index == selectedSupport) case final support?) {
      final next = supports.firstWhereOrNull((item) => item.index == support.index + 1);
      final nextCorner = next == null ? null : plan.outsideSupportSpan(next);
      // Prioritize the around-corner span when this is its first support.
      // Drawing the preceding straight span too crowds the same tick line.
      if (nextCorner == null) _drawStrutSpan(canvas, support, highlight);
      final end = plan.panelEndStation;
      if (end != null && support.index == supports.last.index &&
          support.leg == plan.legs.last && endBox != null) {
        final offset = support.normal * (supportHalfWidth(support) + 28 * _handleUnit);
        _drawPanelSupportGap(canvas, screen(support.center) + offset,
            screen(Offset(support.center.dx, support.leg.sideEnd.dy)) + offset,
            support.normal, end - support.station, _uiUnit);
      }
      if (next != null) {
        if (plan.outsideSupportSpan(next) case final span?) {
          _drawOutsideWallSpan(canvas, support, next, span, highlight);
        }
      }
    }
    for (final support in supports) {
      final handle = _supportHandle(support);
      canvas.drawCircle(handle, 9 * _handleUnit, Paint()
        ..color = support.index == selectedSupport || support.index == -1
            ? highlight : const Color(0xFFB4C3D1));
      canvas.drawCircle(handle, 5 * _handleUnit, Paint()..color = const Color(0xFF344552));
    }
  }

  void _drawStrutSpan(Canvas canvas, _RackSupport support, Color color) {
    final previous = supports.firstWhereOrNull((item) => item.index == support.index - 1);
    if (previous == null) return;
    if (plan.outsideSupportSpan(support) case final span?) {
      if (_drawOutsideWallSpan(canvas, previous, support, span, color)) return;
    }
    if (support.normal != previous.normal) return;
    final vertical = _vertical(support.leg);
    final a = screen(previous.center);
    final b = screen(support.center);
    if (vertical ? (a.dx - b.dx).abs() > 1 : (a.dy - b.dy).abs() > 1) return;
    final offset = support.normal * math.max(supportHalfWidth(support), supportHalfWidth(previous));
    final clearance = support.normal * (28 * _handleUnit);
    final from = a + offset + clearance;
    final to = b + offset + clearance;
    final tick = support.normal * (5 * _uiUnit);
    final ink = Paint()..color = color..strokeWidth = 1.25 * _uiUnit;
    canvas.drawLine(from, to, ink);
    canvas.drawLine(from - tick, from + tick, ink);
    canvas.drawLine(to - tick, to + tick, ink);
    _drawSupportLabel(canvas, (from + to) / 2, support.normal,
        support.station - previous.station, color);
  }

  bool _drawOutsideWallSpan(Canvas canvas, _RackSupport previous,
      _RackSupport support, _OutsideSupportSpan span, Color color) {
    final legs = runs.keys.toList();
    final cornerIndex = legs.indexWhere((leg) => leg.stage == span.stage);
    if (cornerIndex < 0 || cornerIndex + 1 >= legs.length) return false;
    final incoming = legs[cornerIndex];
    final outgoing = legs[cornerIndex + 1];
    if (outgoing.stage != span.stage || _vertical(incoming) == _vertical(outgoing)) return false;
    final incomingPipes = runs[incoming]!;
    final outgoingPipes = runs[outgoing]!;
    if (span.pipe >= incomingPipes.length || span.pipe >= outgoingPipes.length) return false;
    final joint = incomingPipes[span.pipe].$2;
    if ((joint - outgoingPipes[span.pipe].$1).distance > 1e-8) return false;

    final pathId = plan.stages[span.stage].pipePathAt(span.pipe);
    Offset? atSupport(_RackSupport item) {
      final lines = runs[item.leg];
      if (lines == null) return null;
      final stage = plan.stages[item.leg.stage];
      final index = List.generate(lines.length, stage.pipePathAt).indexOf(pathId);
      return index < 0 ? null : _pointOnWallRun(item.leg, index, item.station);
    }

    final a = atSupport(previous);
    final b = atSupport(support);
    if (a == null || b == null) return false;
    final from = screen(a);
    final corner = screen(joint);
    final to = screen(b);
    final before = corner - from;
    final after = to - corner;
    if (before.distance == 0 || after.distance == 0 ||
        (_vertical(incoming) ? before.dx.abs() : before.dy.abs()) > 1e-6 ||
        (_vertical(outgoing) ? after.dx.abs() : after.dy.abs()) > 1e-6) return false;
    final approach = before / before.distance;
    final departure = after / after.distance;
    final clockwise = approach.dx * departure.dy - approach.dy * departure.dx > 0;
    final outside = clockwise ? -1.0 : 1.0;
    final outsideIn = _RackPlan._rightNormal(approach) * outside;
    final outsideOut = _RackPlan._rightNormal(departure) * outside;
    final diameter = plan.profiles[span.stage][span.pipe].diameter;
    final gap = diameter * scale / 2 + 22 * _uiUnit;
    final start = from + outsideIn * gap;
    final finish = to + outsideOut * gap;
    final elbow = corner + (outsideIn + outsideOut) * gap;
    final trim = _cornerTrim(legs, cornerIndex, span.pipe) * scale;
    final radius = math.min(trim + gap,
        math.min((elbow - start).distance, (finish - elbow).distance));
    final arcStart = elbow - approach * radius;
    final arcEnd = elbow + departure * radius;
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..lineTo(arcStart.dx, arcStart.dy)
      ..arcToPoint(arcEnd, radius: Radius.circular(radius), clockwise: clockwise)
      ..lineTo(finish.dx, finish.dy);
    final ink = Paint()..color = color..strokeWidth = 1.25 * _uiUnit;
    canvas.drawPath(path, ink..style = PaintingStyle.stroke);
    final tick = 5 * _uiUnit;
    canvas.drawLine(start - outsideIn * tick, start + outsideIn * tick, ink);
    canvas.drawLine(finish - outsideOut * tick, finish + outsideOut * tick, ink);
    final metric = path.computeMetrics().first;
    final midpoint = metric.getTangentForOffset(metric.length / 2)!;
    _drawSupportLabel(canvas, midpoint.position,
        _RackPlan._rightNormal(midpoint.vector) * outside, span.length, color);
    return true;
  }

  void _drawSupportLabel(Canvas canvas, Offset anchor, Offset outward,
      double length, Color color) {
    final label = TextPainter(
      text: TextSpan(text: _rackInches(length),
          style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700)),
      textDirection: TextDirection.ltr,
    )..layout();
    final labelSize = label.size * _uiUnit;
    final depth = outward.dx.abs() * labelSize.width + outward.dy.abs() * labelSize.height;
    final center = anchor + outward * (depth / 2 + 5 * _uiUnit);
    final origin = center - labelSize.center(Offset.zero);
    canvas.drawRect((origin & labelSize).inflate(2 * _uiUnit),
        Paint()..color = const Color(0xFF101215));
    _paintRackText(canvas, label, origin, _uiUnit);
    label.dispose();
  }

  void _drawKickStart(Canvas canvas, Color color) {
    final text = TextPainter(
      text: TextSpan(text: plan.wallKicks.containsKey(outlet.stage)
          ? 'From Kick 90°' : 'From 90° · Wall view', style: TextStyle(
          color: color, fontSize: 12 * _uiUnit, fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
    )..layout();
    final profile = plan.profiles[outlet.stage];
    final starts = [
      for (final (index, (start, _)) in runs[outlet]!.indexed)
        (screen(start), math.max(1.1 * _uiUnit, profile[index].diameter * scale) / 2),
    ];
    final topPipe = starts.reduce((a, b) => a.$1.dy - a.$2 <= b.$1.dy - b.$2 ? a : b);
    final bottomPipe = starts.reduce((a, b) => a.$1.dy + a.$2 >= b.$1.dy + b.$2 ? a : b);
    const leaderLength = 28.0;
    final roomNeeded = text.height + (leaderLength + 3) * _uiUnit;
    final roomAbove = topPipe.$1.dy - topPipe.$2;
    final roomBelow = viewport.height - bottomPipe.$1.dy - bottomPipe.$2;
    final above = roomAbove >= roomNeeded || roomAbove >= roomBelow;
    final (start, radius) = above ? topPipe : bottomPipe;
    final end = start +
        Offset(0, (above ? -1 : 1) * (radius + leaderLength * _uiUnit));
    canvas.drawLine(start, end, Paint()..color = color..strokeWidth = 1.4 * _uiUnit);
    final left = (end.dx - 3 * _uiUnit - (_wallXSign < 0 ? text.width : 0))
        .clamp(0.0, math.max(0.0, viewport.width - text.width)).toDouble();
    final top = (end.dy + (above ? -text.height - 3 * _uiUnit : 3 * _uiUnit))
        .clamp(0.0, math.max(0.0, viewport.height - text.height)).toDouble();
    text.paint(canvas, Offset(left, top));
    text.dispose();
  }

  void _drawDimensions(Canvas canvas, int pipe, Color color) {
    final ink = Paint()..color = color..strokeWidth = 1.2 * _uiUnit;
    for (final entry in runs.entries) {
      final leg = entry.key;
      if (leg.stage != selectedStage || pipe >= entry.value.length) continue;
      final (start, end) = entry.value[pipe];
      if (start == end) continue;
      final stage = plan.stages[leg.stage];
      final length = plan.wallLengthForPipe(leg, pipe);
      final incoming = leg.station == plan.stageStarts[leg.stage];
      final cuts = incoming ? const <double>[] : stage.savedResult?.panelStraightCuts ?? const <double>[];
      final remaining = cuts.fold(0.0, (sum, cut) => sum + cut);
      final bentLength = length - remaining;
      final bentLegs = runs.keys.where((item) => item.stage == leg.stage).toList();
      final beforeLength = plan.wallLengthForPipe(bentLegs.first, pipe);
      final afterLength = plan.wallLengthForPipe(bentLegs.last, pipe) -
          (stage.savedResult?.panelStraightCuts ?? const <double>[])
              .fold(0.0, (sum, cut) => sum + cut);
      final isStub = incoming == (beforeLength <= afterLength);
      var from = start;
      var station = leg.station + leg.length - remaining;
      for (final (index, pieceLength) in [bentLength, ...cuts].indexed) {
        if (pieceLength <= 0) continue;
        if (index > 0) station += pieceLength;
        final to = index == cuts.length ? end : _pointOnWallRun(leg, pipe, station);
        final showPiece = selectedStraight == null ? index == 0
            : !incoming && index == selectedStraight! + 1;
        final kind = index > 0 ? 'Straight ' : stage.isKick90 ? 'Stub '
            : stage.has90Corner ? (isStub ? 'Stub ' : 'Leg ') : '';
        if (showPiece) _drawPieceDimension(canvas, leg, from, to,
            '$kind${RackState.inchFmt(pieceLength)}', ink,
            witnessAtEnd: index < cuts.length,
            witnessAtStart: index > 0,
            outsideBend: stage.has90Corner && !stage.isKick90 && index == 0);
        from = to;
      }
    }
  }

  void _drawPieceDimension(Canvas canvas, _RackLeg leg, Offset start, Offset end,
      String label, Paint ink, {required bool witnessAtEnd,
      required bool witnessAtStart, required bool outsideBend}) {
    final text = TextPainter(
      text: TextSpan(text: label, style: TextStyle(
          color: ink.color, fontSize: 13, fontWeight: FontWeight.w700)),
      textDirection: TextDirection.ltr,
    )..layout();
    final textSize = text.size * _uiUnit;
    final vertical = _vertical(leg);
    final profile = plan.profiles[leg.stage];
    var lowEdge = double.infinity;
    var highEdge = double.negativeInfinity;
    for (final (index, (edge, _)) in runs[leg]!.indexed) {
      final at = screen(edge);
      final cross = vertical ? at.dx : at.dy;
      final radius = index < profile.length ? profile[index].diameter * scale / 2 : 0.0;
      lowEdge = math.min(lowEdge, cross - radius);
      highEdge = math.max(highEdge, cross + radius);
    }
    final lowRoom = lowEdge;
    final highRoom = (vertical ? viewport.width : viewport.height) - highEdge;
    final labelDepth = vertical ? textSize.width : textSize.height;
    final roomNeeded = labelDepth + 21 * _uiUnit;
    // Prefer the open area under horizontal pipes and to the left of a drop.
    final stageLegs = runs.keys.where((item) => item.stage == leg.stage).toList();
    final firstLine = runs[stageLegs.first]!.first;
    final lastLine = runs[stageLegs.last]!.first;
    final approach = screen(firstLine.$2) - screen(firstLine.$1);
    final departure = screen(lastLine.$2) - screen(lastLine.$1);
    final clockwise = approach.dx * departure.dy - approach.dy * departure.dx > 0;
    final along = screen(end) - screen(start);
    final outerNormal = _RackPlan._rightNormal(along / along.distance) * (clockwise ? -1 : 1);
    final useHigh = outsideBend ? (vertical ? outerNormal.dx > 0 : outerNormal.dy > 0) : vertical
        ? lowRoom < roomNeeded && highRoom > lowRoom
        : leg == outlet || highRoom >= roomNeeded || highRoom >= lowRoom;
    final side = useHigh ? 1.0 : -1.0;
    final across = vertical ? Offset(side, 0) : Offset(0, side);
    final dimensionEdge = (useHigh ? highEdge : lowEdge) + side * 7 * _uiUnit;
    final a = screen(start);
    final b = screen(end);
    final from = vertical ? Offset(dimensionEdge, a.dy) : Offset(a.dx, dimensionEdge);
    final to = vertical ? Offset(dimensionEdge, b.dy) : Offset(b.dx, dimensionEdge);
    final tick = across * (5 * _uiUnit);
    canvas.drawLine(from, to, ink);
    canvas.drawLine(from - tick, from + tick, ink);
    canvas.drawLine(to - tick, to + tick, ink);
    if (witnessAtEnd) {
      final witness = Paint()..color = ink.color..strokeWidth = _uiUnit;
      canvas.drawLine(b, to, witness);
    }
    if (witnessAtStart) canvas.drawLine(a, from,
        Paint()..color = ink.color..strokeWidth = _uiUnit);
    final anchor = (from + to) / 2 + across * (8 * _uiUnit + labelDepth / 2);
    final origin = anchor - textSize.center(Offset.zero);
    var labelAt = Offset(
      origin.dx.clamp(3.0, math.max(3.0, viewport.width - textSize.width - 3)).toDouble(),
      origin.dy.clamp(3.0, math.max(3.0, viewport.height - textSize.height - 3)).toDouble(),
    );
    for (final support in supports) {
      final handle = _supportHandle(support);
      final clearance = 9 * _handleUnit + 5 * _uiUnit;
      if (!(labelAt & textSize).inflate(2 * _uiUnit).overlaps(
          Rect.fromCircle(center: handle, radius: clearance))) continue;
      labelAt = vertical
          ? Offset(side > 0 ? handle.dx + clearance : handle.dx - clearance - textSize.width,
              labelAt.dy)
          : Offset(labelAt.dx,
              side > 0 ? handle.dy + clearance : handle.dy - clearance - textSize.height);
    }
    canvas.drawRect((labelAt & textSize).inflate(2 * _uiUnit),
        Paint()..color = const Color(0xFF101215));
    _paintRackText(canvas, text, labelAt, _uiUnit);
    text.dispose();
  }

  double _cornerTrim(List<_RackLeg> legs, int index, int pipe) {
    if (index < 0 || index + 1 >= legs.length) return 0;
    final incoming = legs[index];
    final outgoing = legs[index + 1];
    if (incoming.stage != outgoing.stage || _vertical(incoming) == _vertical(outgoing)) return 0;
    final before = runs[incoming]!;
    final after = runs[outgoing]!;
    if (pipe >= before.length || pipe >= after.length) return 0;
    final (start, corner) = before[pipe];
    final (next, end) = after[pipe];
    if ((corner - next).distance > 1e-8) return 0;
    final saved = plan.stages[incoming.stage].savedResult?.pipes;
    final radius = saved != null && pipe < saved.length && saved[pipe].clr > 0
        ? saved[pipe].clr : 6.0;
    return math.min(radius, .45 * math.min((corner - start).distance, (end - corner).distance));
  }

  @override
  bool shouldRepaint(_WallElevation oldDelegate) =>
      plan != oldDelegate.plan || outlet != oldDelegate.outlet ||
      viewport != oldDelegate.viewport || selectedStage != oldDelegate.selectedStage ||
      selectedStraight != oldDelegate.selectedStraight ||
      selectedPipe != oldDelegate.selectedPipe ||
      selectedSupport != oldDelegate.selectedSupport ||
      selectedCoupling != oldDelegate.selectedCoupling ||
      !const ListEquality<_RackSupport>().equals(supports, oldDelegate.supports);
}

class _RackSideDrawing extends CustomPainter {
  static const fitMargin = 40.0;
  static const wallEdge = 12.0;
  static const wallCalloutGap = 34.0;
  static const wallCalloutHeight = 40.0;
  static const startBoxWidth = 36.0;
  static const startBoxHeight = 54.0;

  _RackSideDrawing(this.plan, this.viewport, this.supports,
      this.selectedSupport, this.selectedStage, this.transform,
      {this.selectedPiece})
      : super(repaint: transform);

  final _RackPlan plan;
  final Size viewport;
  final List<_RackSupport> supports;
  final int? selectedSupport;
  final _SidePiece? selectedPiece;
  final int? selectedStage;
  final TransformationController transform;
  late final Offset? _calloutAnchor = plan.sideWallPlane?.$2;
  late final Offset? _calloutClearance = () {
    final anchor = _calloutAnchor;
    if (anchor == null) return null;
    final slope = plan.sideLegs.lastWhereOrNull((leg) =>
        leg.stage == plan.sideWallOutlet!.stage && plan.kickSlopeLegs.contains(leg));
    return Offset(anchor.dx, math.max(anchor.dy, slope?.sideStart.dy ?? anchor.dy));
  }();
  Iterable<(Offset, double)> get _bottomAnnotations sync* {
    if (_calloutClearance case final anchor?) {
      yield (anchor, wallCalloutGap + wallCalloutHeight);
    }
    if (plan.startsAtBox) yield (Offset.zero, startBoxHeight);
  }
  late final double scale = _fitScale();

  double _fitScale() {
    final anchor = _calloutAnchor;
    final margin = anchor == null ? fitMargin : 2 * wallEdge;
    var fit = math.min(
      math.max(1.0, viewport.width - margin) / plan.sideBounds.width,
      math.max(1.0, viewport.height - margin) / plan.sideBounds.height,
    );
    for (final (point, depth) in _bottomAnnotations) {
      final room = math.max(1.0, viewport.height - 2 * wallEdge - depth);
      fit = math.min(fit, room / (point.dy - plan.sideBounds.top));
    }
    return fit;
  }

  late final Offset _center = () {
    final center = viewport.center(Offset.zero);
    var shift = 0.0;
    for (final (point, depth) in _bottomAnnotations) {
      final bottom = center.dy + (point.dy - plan.sideBounds.center.dy) * scale + depth;
      shift = math.max(shift, bottom - (viewport.height - wallEdge));
    }
    return center - Offset(0, shift);
  }();

  double get _uiUnit => 1 / transform.value.getMaxScaleOnAxis();
  Size get contentSize =>
      Size(plan.sideBounds.width * scale, plan.sideBounds.height * scale);
  Offset _screen(Offset point) =>
      _center + (point - plan.sideBounds.center) * scale;

  Offset? get _wallCalloutStart {
    final anchor = _calloutAnchor;
    return anchor == null ? null : _screen(anchor);
  }

  Rect? get wallCalloutRect {
    final clearance = _calloutClearance;
    if (clearance == null) return null;
    final start = _screen(clearance);
    final width = math.min(240 * _uiUnit, viewport.width);
    final height = wallCalloutHeight * _uiUnit;
    return Rect.fromLTWH(
      (start.dx - width / 2).clamp(0.0, viewport.width - width).toDouble(),
      (start.dy + wallCalloutGap * _uiUnit)
          .clamp(0.0, math.max(0.0, viewport.height - height)).toDouble(),
      width,
      height,
    );
  }

  bool _hasWallStrut(_RackSupport support) =>
      plan.wallSideLines.containsKey(support.leg);

  double _supportHalfWidth(_RackSupport support) =>
      _hasWallStrut(support) ? support.width * scale / 2 : 8 * _uiUnit;

  Offset _handle(_RackSupport support) =>
      _screen(support.center) +
      support.normal * (_sideHandleOffset * _handleUnit +
          (_hasWallStrut(support) ? _supportHalfWidth(support) : 0));

  double get _handleUnit => _strutHandleUnit(transform.value.getMaxScaleOnAxis());

  _RackSupport? supportAt(Offset pointer, {bool forTap = false}) {
    _RackSupport? hit;
    var nearest = double.infinity;
    for (final support in supports) {
      final center = _screen(support.center);
      final relative = pointer - center;
      final along = relative.dx * support.normal.dx +
          relative.dy * support.normal.dy;
      final half = _hasWallStrut(support) ? _supportHalfWidth(support) : 0.0;
      final barDistance = (relative - support.normal *
          along.clamp(-math.max(half, 6 * _uiUnit),
              half + _sideHandleOffset * _handleUnit)).distance;
      final handleDistance = (pointer - _handle(support)).distance;
      final nearHandle = handleDistance <= 22 * _handleUnit &&
          (!forTap || along >= math.max(half, 8 * _uiUnit));
      final onPipe = forTap && along.abs() < 5 * _uiUnit &&
          _legAt(pointer, 5 * _uiUnit) != null;
      final distance = math.min(
          !onPipe && barDistance <= (forTap ? 7 : 17) * _uiUnit
              ? barDistance : double.infinity,
          nearHandle ? handleDistance : double.infinity);
      if (distance < nearest) {
        hit = support;
        nearest = distance;
      }
    }
    return hit;
  }

  _RackSupport? previewSupport(Offset pointer, List<double> positions) {
    _RackSupport? preview;
    var nearest = 38 * _uiUnit;
    for (final leg in plan.sideLegs) {
      if (leg.sideStart == leg.sideEnd ||
          !plan.stages[leg.stage].isBoxTransition ||
          leg.sideStart.dx != leg.sideEnd.dx) continue;
      final station = (stationAt(pointer, leg) * _supportStepsPerInch).round() /
          _supportStepsPerInch;
      if (station <= leg.station || station >= leg.station + leg.length ||
          positions.contains(station)) continue;
      final candidate = plan.sideSupportAt(-1, station, 0);
      if (candidate == null) continue;
      final distance = (pointer - _screen(candidate.center)).distance;
      if (distance > nearest) continue;
      nearest = distance;
      preview = candidate;
    }
    return preview;
  }

  double stationAt(Offset pointer, _RackLeg leg) {
    final delta = _screen(leg.sideEnd) - _screen(leg.sideStart);
    final relative = pointer - _screen(leg.sideStart);
    return leg.station + leg.length *
        (delta.dx * relative.dx + delta.dy * relative.dy) / delta.distanceSquared;
  }

  _RackLeg? _legAt(Offset pointer, double tolerance) {
    _RackLeg? hit;
    var nearest = tolerance;
    void consider(_RackLeg leg, Offset from, Offset to) {
      final start = _screen(from);
      final delta = _screen(to) - start;
      if (delta == Offset.zero) return;
      final relative = pointer - start;
      final fraction = ((relative.dx * delta.dx + relative.dy * delta.dy) /
              delta.distanceSquared)
          .clamp(0.0, 1.0);
      final distance = (relative - delta * fraction).distance;
      if (distance < nearest) {
        nearest = distance;
        hit = leg;
      }
    }

    for (final leg in plan.sideLegs) {
      final kick = plan.wallKicks[leg.stage];
      if (plan.wallSideLines[leg] case final lines?) {
        for (final (start, end) in lines) {
          consider(leg, start, end);
        }
      } else if (kick != null && plan.kickSlopeLegs.contains(leg)) {
        for (final pipe in plan.profiles[leg.stage]) {
          consider(leg, kick.sideBendAt(leg.sideStart, pipe.center),
              kick.sideEndAt(leg.sideEnd, pipe.center));
        }
      } else {
        consider(leg, leg.sideStart, leg.sideEnd);
      }
    }
    return hit;
  }

  int? stageAt(Offset pointer, {double tolerance = 22}) =>
      _legAt(pointer, tolerance * _uiUnit)?.stage;

  _SidePiece? pieceAt(Offset pointer) {
    final leg = _legAt(pointer, 12 * _uiUnit);
    if (leg == null) return null;
    final stage = plan.stages[leg.stage];
    final firstStation = plan.stageStarts[leg.stage];
    final station = stationAt(pointer, leg);
    if (stage.isBoxTransition) {
      var start = firstStation;
      for (var index = 0; index < stage.riserCuts.length; index++) {
        final cut = stage.riserCuts[index];
        final end = start + cut;
        if (station < end) {
          return (
            start: start,
            end: end,
            boxBend: false,
            description: 'Riser piece ${index + 1} · ${_pieceInches(cut)}'
                '${cut == RunSegment.stockStickLength ? ' full stick' : ' cut'}',
          );
        }
        start = end;
      }
      final pipes = stage.savedResult?.pipes ?? const <SavedPipeResult>[];
      final cuts = pipes.isEmpty
          ? [stage.length - stage.riserLength]
          : pipes.map((pipe) => pipe.markC).toList();
      final low = cuts.reduce(math.min);
      final high = cuts.reduce(math.max);
      final cut = _pieceInches(low);
      final cutText = cut == _pieceInches(high) ? cut : '$cut to ${_pieceInches(high)}';
      final marks = stage.hasMatchingBoxStartMarks || pipes.length == 1
          ? '${pipes.length == 1 ? '' : 'All ${pipes.length} pipes · '}'
              'Mark A ${_pieceInches(pipes.first.markA)} · Mark C $cutText'
          : '${pipes.isEmpty ? '' : 'Marks vary by pipe · '}Mark C $cutText';
      return (
        start: start,
        end: firstStation + stage.supportLength,
        boxBend: true,
        description: 'Starting point · 90 Up from Box\n$marks',
      );
    }
    final cuts = stage.savedResult?.panelStraightCuts ?? const <double>[];
    if (cuts.isNotEmpty) {
      final stageEnd = firstStation + stage.supportLength;
      final bentEnd = stageEnd - cuts.fold(0.0, (sum, cut) => sum + cut);
      var from = bentEnd;
      for (final cut in cuts) {
        if (station >= from && station <= from + cut) {
          return (start: from, end: from + cut, boxBend: false,
              description: 'Straight Pipe · ${_pieceInches(cut)}');
        }
        from += cut;
      }
      return (start: firstStation, end: bentEnd, boxBend: false,
          description: '${stage.label} · Bent section');
    }
    if (stage.type != RunSegmentType.straight) return null;
    const stock = RunSegment.stockStickLength;
    final offset = ((station - firstStation) / stock).floor().clamp(
        0, math.max(0, (stage.length / stock).ceil() - 1));
    final start = firstStation + offset * stock;
    final end = math.min(start + stock, firstStation + stage.length);
    return (start: start, end: end, boxBend: false,
      description: 'Straight piece · ${_pieceInches(end - start)}');
  }

  String _pieceInches(double inches) => RackState.inchFmt(inches);

  @override
  void paint(Canvas canvas, Size size) {
    const highlight = Color(0xFF6BE5A7);
    // Wall references belong to the current connected layout; they are not
    // surveyed/fixed destinations independent of later run edits.
    void wallReference(double edge, bool start) {
      final label = TextPainter(text: TextSpan(
        text: start ? 'Start wall' : 'End wall',
        style: TextStyle(color: const Color(0xFF83B7CF), fontSize: 11 * _uiUnit)),
        textDirection: TextDirection.ltr)..layout();
      final lineTop = label.height + 10 * _uiUnit;
      final band = Rect.fromLTWH(edge - (start ? 0 : 14 * _uiUnit),
          lineTop, 14 * _uiUnit, math.max(0, size.height - lineTop));
      canvas.drawRect(band, Paint()..color = const Color(0x245CA9C8));
      canvas.drawLine(Offset(edge, lineTop), Offset(edge, size.height),
          Paint()..color = const Color(0xFF83B7CF)..strokeWidth = _uiUnit);
      label.paint(canvas, Offset((edge - label.width / 2)
          .clamp(0.0, math.max(0.0, size.width - label.width)).toDouble(), 4 * _uiUnit));
      label.dispose();
    }
    if (plan.startsAtBox) {
      wallReference(_screen(Offset.zero).dx + startBoxWidth / 2 * _uiUnit, true);
    }
    if (plan.sideEndBox case final box?) {
      wallReference(_screen(Offset(box.left, 0)).dx, false);
    }
    if (plan.sideWallPlane case (final top, final bottom)) {
      final start = _screen(top) - Offset(0, 10 * _uiUnit);
      final end = _screen(bottom);
      final ink = Paint()..color = Colors.white54..strokeWidth = 1.2 * _uiUnit;
      for (var y = start.dy; y < end.dy; y += 7 * _uiUnit) {
        canvas.drawLine(Offset(start.dx, y),
            Offset(start.dx, math.min(end.dy, y + 4 * _uiUnit)), ink);
      }
    }
    final line = Paint()..strokeCap = StrokeCap.round;
    final stageMark = Paint()
      ..color = Colors.white38
      ..strokeWidth = _uiUnit;
    for (var i = 0; i < plan.sideLegs.length; i++) {
      final leg = plan.sideLegs[i];
      final a = _screen(leg.sideStart);
      final b = _screen(leg.sideEnd);
      if (a == b) continue;
      if (plan.wallSideLines[leg] case final lines?) {
        final profile = plan.profiles[leg.stage];
        line
          ..strokeCap = StrokeCap.round
          ..color = leg.stage == selectedStage ? highlight : const Color(0xFFD2DEE7);
        for (var pipe = 0; pipe < lines.length; pipe++) {
          final (start, end) = lines[pipe];
          line.strokeWidth = _pipeStroke(profile[pipe].diameter);
          canvas.drawLine(_screen(start), _screen(end), line);
          _drawCouplings(canvas, leg, _screen(start), _screen(end));
        }
        continue;
      }
      final wallKick = plan.wallKicks[leg.stage];
      if (wallKick != null) {
        if (plan.kickSlopeLegs.contains(leg)) {
          final previous = i == 0 ? null : plan.sideLegs[i - 1];
          final start = previous?.stage == leg.stage ? previous!.sideStart : leg.sideStart;
          _drawWallKick(canvas, leg, start, wallKick);
          continue;
        }
        if (i + 1 < plan.sideLegs.length &&
            plan.kickSlopeLegs.contains(plan.sideLegs[i + 1]) &&
            plan.sideLegs[i + 1].stage == leg.stage) {
          _drawCouplings(canvas, leg, a, b);
          continue;
        }
      }
      final offset = plan.offsets[leg.stage];
      final stage = plan.stages[leg.stage];
      final startsAtBox = stage.isBoxTransition &&
          leg.station == plan.stageStarts[leg.stage] && a.dx == b.dx;
      final kickRise = plan.kickSlopeLegs.contains(leg)
          ? plan.kickSlopes[leg.stage]!.rise : 0.0;
      final rise = offset?.rise ?? kickRise;
      final isSlope = rise != 0 && leg.sideStart.dy != leg.sideEnd.dy;
      line
        ..strokeCap = startsAtBox ? StrokeCap.butt : StrokeCap.round
        ..color = selectedPiece == null && (leg.stage == selectedStage || isSlope)
            ? highlight
            : const Color(0xFFD2DEE7)
        ..strokeWidth = plan.sideWallOutlet != null
            ? _pipeStroke(plan.profiles[leg.stage].fold(0.0,
                (diameter, pipe) => math.max(diameter, pipe.diameter)))
            : (leg.stage == selectedStage ? 9.0 : 7.0) *
                math.max(0.55, math.sqrt(_uiUnit));
      canvas.drawLine(a, b, line);
      final piece = selectedPiece;
      if (piece != null) {
        final start = math.max(piece.start, leg.station);
        final end = math.min(piece.end, leg.station + leg.length);
        if (end > start) {
          Offset at(double station) =>
              Offset.lerp(a, b, (station - leg.station) / leg.length)!;
          final from = at(start);
          final to = at(end);
          final direction = (b - a) / (b - a).distance;
          canvas.drawLine(from, to, line..color = highlight);
          final dimension = Paint()
            ..color = highlight
            ..strokeWidth = 1.5 * _uiUnit;
          final tick = _RackPlan._rightNormal(direction) * (12 * _uiUnit);
          if (piece.boxBend) {
            final vertical = from.dx == to.dx;
            final stage = plan.stages[leg.stage];
            final label = vertical
                ? (stage.riserCuts.isEmpty ? 'Rise to back of 90' : 'Bent riser')
                : 'Off wall';
            _drawBoxBendDimension(canvas, size, from, to, -tick,
                '$label ${_pieceInches(end - start)}', dimension);
          } else {
            canvas.drawLine(from + tick, to + tick, dimension);
            if (start == piece.start) {
              canvas.drawLine(from + tick * .65, from + tick * 1.35, dimension);
            }
            if (end == piece.end) {
              canvas.drawLine(to + tick * .65, to + tick * 1.35, dimension);
            }
          }
        }
      }
      if (stage.isBoxTransition && leg.sideStart.dx == leg.sideEnd.dx) {
        _drawRiserCouplings(canvas, a, b, stage.riserCuts, leg.length, _uiUnit);
      }
      _drawCouplings(canvas, leg, a, b);
      if (isSlope) {
        final offsetLabel = TextPainter(
          text: TextSpan(
              text:
                  '${rise > 0 ? 'Rise' : 'Drop'} ${_rackInches(rise.abs())}',
              style: TextStyle(
                  color: highlight,
                  fontSize: 13,
                  fontWeight: FontWeight.w700)),
          textDirection: TextDirection.ltr,
        )..layout();
        final labelSize = offsetLabel.size * _uiUnit;
        final gap = line.strokeWidth / 2 + 10 * _uiUnit;
        final above = math.min(a.dy, b.dy) - gap - labelSize.height;
        final below = math.max(a.dy, b.dy) + gap;
        final left = ((a.dx + b.dx - labelSize.width) / 2)
            .clamp(0.0, math.max(0.0, size.width - labelSize.width)).toDouble();
        _paintRackText(canvas, offsetLabel, Offset(left, above >= 0 ? above : below), _uiUnit);
        offsetLabel.dispose();
        final tick = Offset(0, 5 * _uiUnit);
        canvas.drawLine(a - tick, a + tick, stageMark);
        canvas.drawLine(b - tick, b + tick, stageMark);
        if (leg.stage == selectedStage) {
          final dimensionX = a.dx + 12 * _uiUnit;
          final from = Offset(dimensionX, a.dy);
          final to = Offset(dimensionX, b.dy);
          canvas.drawLine(a, from, stageMark);
          canvas.drawLine(b, to, stageMark);
          final dimension = Paint()
            ..color = highlight
            ..strokeWidth = 1.25 * _uiUnit;
          final endTick = Offset(4 * _uiUnit, 0);
          canvas.drawLine(from, to, dimension);
          canvas.drawLine(from - endTick, from + endTick, dimension);
          canvas.drawLine(to - endTick, to + endTick, dimension);
        }
      } else if (i > 0 && plan.sideLegs[i - 1].stage != leg.stage) {
        final tick = Offset(0, 4 * _uiUnit);
        canvas.drawLine(a - tick, a + tick, stageMark);
      }
    }
    if (plan.sideEndBox case final box?) {
      final screenBox = Rect.fromPoints(_screen(box.topLeft), _screen(box.bottomRight));
      canvas.drawRect(screenBox, Paint()..color = const Color(0xFF101215));
      canvas.drawRect(screenBox, Paint()..color = highlight
        ..style = PaintingStyle.stroke..strokeWidth = 1.5 * _uiUnit);
      final height = double.tryParse(plan.stages[plan.sideLegs.last.stage]
          .savedResult!.settings['panelEntryAboveFloor']!);
      final label = TextPainter(text: TextSpan(
          text: 'Box / panel entry\n${height == null ? '' : RackState.feetInchFmt(height)}',
          style: TextStyle(color: Colors.white70, fontSize: 12 * _uiUnit)),
          textDirection: TextDirection.ltr)..layout();
      label.paint(canvas, Offset(screenBox.right + 6 * _uiUnit, screenBox.center.dy - label.height / 2));
      label.dispose();
    }
    final strut = Paint()
      ..color = Colors.white70
      ..strokeWidth = 2 * _uiUnit;
    for (final support in supports) {
      final at = _screen(support.center);
      final handle = _handle(support);
      strut.color = support.index == selectedSupport || support.index == -1
          ? highlight : Colors.white70;
      final half = _hasWallStrut(support)
          ? _supportHalfWidth(support) : 6 * _uiUnit;
      canvas.drawLine(at - support.normal * half, handle, strut);
      canvas.drawCircle(handle, 9 * _handleUnit, strut);
      canvas.drawCircle(handle, 5 * _handleUnit,
          Paint()..color = const Color(0xFF344552));
    }
    final selected = supports.firstWhereOrNull((item) => item.index == selectedSupport);
    final panelEnd = plan.panelEndStation;
    if (selected != null && panelEnd != null && plan.sideEndBox != null &&
        selected.index == supports.last.index && selected.leg == plan.legs.last) {
      final offset = selected.normal * (math.max(_supportHalfWidth(selected), 26 * _handleUnit) + 18 * _uiUnit);
      _drawPanelSupportGap(canvas, _screen(selected.center) + offset,
          _screen(selected.leg.sideEnd) + offset, selected.normal,
          panelEnd - selected.station, _uiUnit);
    }
    if (_wallCalloutStart case final start?) {
      final outlet = plan.sideWallOutlet!;
      final kick = plan.wallKicks[outlet.stage]!;
      final height = _rackInches(kick.slope.rise.abs());
      final slope = kick.slope.rise > 0 ? 'rise' : 'drop';
      final turn = kick.turnSide < 0 ? 'left' : 'right';
      final rect = wallCalloutRect!;
      final ink = Paint()..color = highlight..strokeWidth = 1.4 * _uiUnit;
      canvas.drawLine(start, Offset(start.dx, rect.top), ink);
      final text = TextPainter(
        text: TextSpan(
          text: 'Kick 90° $turn · ${kick.matchesBendStart ? 'inside ' : ''}$slope $height'
              '\nOpen Wall view',
          style: TextStyle(
              color: highlight, fontSize: 14 * _uiUnit, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: rect.width);
      text.paint(canvas, rect.topCenter - Offset(text.width / 2, 0));
      text.dispose();
    }
    if (plan.startsAtBox) {
      final start = _screen(Offset.zero);
      canvas.drawRect(
          Rect.fromCenter(
              center: start + Offset(0, startBoxHeight / 2 * _uiUnit),
              width: startBoxWidth * _uiUnit,
              height: startBoxHeight * _uiUnit),
          Paint()
            ..color = Colors.white70
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5 * _uiUnit);
    }
  }

  void _drawBoxBendDimension(Canvas canvas, Size size, Offset from, Offset to,
      Offset tick, String label, Paint ink) {
    final a = from + tick;
    final b = to + tick;
    canvas.drawLine(a, b, ink);
    canvas.drawLine(a - tick * .4, a + tick * .4, ink);
    canvas.drawLine(b - tick * .4, b + tick * .4, ink);

    final text = TextPainter(
      text: TextSpan(text: label, style: TextStyle(
          color: ink.color, fontSize: 13, fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
    )..layout();
    final textSize = text.size * _uiUnit;
    final middle = (a + b) / 2;
    final margin = 7 * _uiUnit;
    final left = tick.dx < 0 ? middle.dx - margin - textSize.width
        : middle.dx - textSize.width / 2;
    final top = tick.dy > 0 ? middle.dy + margin : middle.dy - textSize.height / 2;
    _paintRackText(canvas, text, Offset(
      left.clamp(0.0, math.max(0.0, size.width - textSize.width)).toDouble(),
      top.clamp(0.0, math.max(0.0, size.height - textSize.height)).toDouble(),
    ), _uiUnit);
    text.dispose();
  }

  void _drawCouplings(Canvas canvas, _RackLeg leg, Offset a, Offset b) {
    if (a == b) return;
    for (final station in plan.couplings
        .where((coupling) => coupling.leg == leg)
        .map((coupling) => coupling.station).toSet()) {
      final center = Offset.lerp(a, b, (station - leg.station) / leg.length)!;
      final normal = _RackPlan._rightNormal((b - a) / (b - a).distance);
      canvas.drawLine(center - normal * (7 * _uiUnit),
          center + normal * (7 * _uiUnit),
          Paint()..color = const Color(0xFFE6BB81)..strokeWidth = 2 * _uiUnit);
    }
  }

  void _drawWallKick(
      Canvas canvas, _RackLeg leg, Offset start, _WallKick kick) {
    final ink = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..color = leg.stage == selectedStage
          ? const Color(0xFF6BE5A7)
          : const Color(0xFFD2DEE7);
    for (final pipe in plan.profiles[leg.stage]) {
      final bend = kick.sideBendAt(leg.sideStart, pipe.center);
      final end = kick.sideEndAt(leg.sideEnd, pipe.center);
      final diagonal = end - bend;
      final trim = math.min(6.0,
          math.min((start - bend).distance, diagonal.distance) / 3);
      final from = _screen(bend + Offset(trim, 0));
      final control = _screen(bend);
      final to = _screen(bend + diagonal / diagonal.distance * trim);
      final first = _screen(start);
      final last = _screen(end);
      ink.strokeWidth = _pipeStroke(pipe.diameter);
      canvas.drawLine(first, from, ink);
      canvas.drawPath(Path()
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(control.dx, control.dy, to.dx, to.dy), ink);
      canvas.drawLine(to, last, ink);
    }
  }

  double _pipeStroke(double diameter) => math.max(1.05 * _uiUnit, diameter * scale);

  @override
  bool shouldRepaint(_RackSideDrawing oldDelegate) =>
      plan != oldDelegate.plan ||
      viewport != oldDelegate.viewport ||
      selectedPiece != oldDelegate.selectedPiece ||
      selectedSupport != oldDelegate.selectedSupport ||
      selectedStage != oldDelegate.selectedStage ||
      !const ListEquality<_RackSupport>().equals(supports, oldDelegate.supports);
}

class _RackViewportController extends TransformationController {
  Size viewport = Size.zero;
  Size rackSize = Size.zero;

  @override
  set value(Matrix4 next) {
    if (viewport.isEmpty || rackSize.isEmpty) {
      super.value = next;
      return;
    }
    final zoom = next.getMaxScaleOnAxis();
    final translation = next.getTranslation();
    final x = _boundedTranslation(
        viewport.width, rackSize.width, zoom, translation.x);
    final y = _boundedTranslation(
        viewport.height, rackSize.height, zoom, translation.y);
    super.value = next.clone()..setTranslationRaw(x, y, translation.z);
  }

  double _boundedTranslation(
      double viewport, double content, double zoom, double proposed) {
    // Reserve space for the endpoint labels and support handles.
    final extent = content * zoom + 56;
    final center = (viewport - viewport * zoom) / 2;
    // Let endpoints and their dimensions move well past the viewport center.
    final travel = math.max(viewport * .75, (extent - viewport) / 2 + viewport * .75);
    return proposed.clamp(center - travel, center + travel).toDouble();
  }
}

class _RackDrawing extends CustomPainter {
  _RackDrawing(
      this.plan,
      Size viewport,
      this.selectedStage,
      this.selectedPipe,
      this.supports,
      this.selectedSupport,
      this.selectedCoupling,
      this.transform,
      {required bool tightFit})
      : scale = fitScale(plan, viewport, tight: tightFit),
        viewportCenter = viewport.center(Offset.zero),
        super(repaint: transform);

  static double fitScale(_RackPlan plan, Size viewport, {required bool tight}) {
    final margin = tight ? 32.0 : 64.0;
    return math.min(
      math.max(1.0, viewport.width - margin) / plan.bounds.width,
      math.max(1.0, viewport.height - margin) / plan.bounds.height,
    );
  }

  final _RackPlan plan;
  final double scale;
  final Offset viewportCenter;
  final int? selectedStage;
  final int? selectedPipe;
  final List<_RackSupport> supports;
  final int? selectedSupport;
  final double? selectedCoupling;
  final TransformationController transform;
  double get _uiUnit => 1 / transform.value.getMaxScaleOnAxis();
  double get _handleUnit => _strutHandleUnit(transform.value.getMaxScaleOnAxis());
  bool showSupportDimension = true;
  late final _visibleLegs =
      plan.legs.where((leg) => leg.start != leg.end).toList();
  late final _normals = [
    for (final leg in _visibleLegs)
      _RackPlan._rightNormal(
          (leg.end - leg.start) / (leg.end - leg.start).distance),
  ];
  late final _cornerRadii = [
    0.0,
    for (var i = 1; i < _visibleLegs.length; i++) _cornerRadius(i),
    0.0,
  ];
  late final _visibleCouplings = plan.couplings
      .where((coupling) => coupling.leg.start != coupling.leg.end).toList();
  late final _couplingGroups =
      groupBy(_visibleCouplings, (coupling) => (coupling.leg, coupling.station));

  Offset _screen(Offset point) =>
      viewportCenter + (point - plan.bounds.center) * scale;

  Offset _incomingNormal(int index) =>
      index > 0 && _visibleLegs[index - 1].end == _visibleLegs[index].start
          ? _normals[index - 1]
          : _normals[index];

  Offset _outgoingNormal(int index) => index + 1 < _visibleLegs.length &&
          _visibleLegs[index].end == _visibleLegs[index + 1].start
      ? _normals[index + 1]
      : _normals[index];

  double _bendRadius(int cornerIndex, int pipeIndex) {
    if (cornerIndex <= 0 || cornerIndex >= _visibleLegs.length) return 0;
    final incoming = _visibleLegs[cornerIndex - 1];
    final outgoing = _visibleLegs[cornerIndex];
    final turn = plan.turns[incoming.stage];
    if (turn == null ||
        incoming.stage != outgoing.stage ||
        incoming.end != outgoing.start) return 0;
    final radius = turn.radius(pipeIndex);
    return radius.isFinite &&
            radius > 0 &&
            radius <= math.min(turn.before, turn.after) + turn.extra(pipeIndex)
        ? radius
        : 0;
  }

  double _cornerRadius(int index) {
    final incoming = _visibleLegs[index - 1];
    final outgoing = _visibleLegs[index];
    final stage = plan.stages[incoming.stage];
    if (incoming.stage != outgoing.stage ||
        incoming.end != outgoing.start || !stage.has90Corner) return 0;
    final available = .45 * math.min(
        (incoming.end - incoming.start).distance,
        (outgoing.end - outgoing.start).distance);
    if (stage.isKick90 || plan.isStackedInTop(incoming)) {
      return (_normals[index - 1] - _normals[index]).distance > 1e-8
          ? math.min(6.0, available) : 0;
    }
    final outerEdge = plan.profiles[incoming.stage].fold(
        0.0, (edge, pipe) => math.max(edge, pipe.center.abs() + pipe.diameter / 2));
    return available > outerEdge ? math.min(outerEdge + 6, available) : 0;
  }

  bool _clockwise(Offset incoming, Offset outgoing) =>
      incoming.dx * outgoing.dy - incoming.dy * outgoing.dx > 0;

  Offset _couplingCenter(_RackCoupling coupling, int index) {
    final leg = coupling.leg;
    if (plan.isStackedInTop(leg)) return _screen(_pointAt(leg, coupling.station));
    final fraction = (coupling.station - leg.station) / leg.length;
    final normal = _normals[index];
    final offset = fraction == 0
        ? _join(normal, _incomingNormal(index), coupling.pipe.center)
        : normal * coupling.pipe.center;
    return _screen(_pointAt(leg, coupling.station) + offset);
  }

  void _terminal(Canvas canvas, Size size, Offset point, Offset outward,
      String text, Paint paint) {
    final anchor = _screen(point);
    final marker = anchor + outward * (15 * _uiUnit);
    paint.strokeWidth = 1.5 * _uiUnit;
    canvas.drawLine(anchor, marker, paint);
    if (text == 'Start box') {
      canvas.drawRect(
          Rect.fromCenter(
              center: marker, width: 9 * _uiUnit, height: 12 * _uiUnit),
          paint);
    } else {
      canvas.drawCircle(marker, 3 * _uiUnit, paint);
    }
    final labelOffset =
        Offset(outward.dx * (text.length * 3.4 + 7), outward.dy * 12) * _uiUnit;
    _label(canvas, size, text, marker + labelOffset, Colors.white70,
        fontSize: 12);
  }

  double? couplingAt(Offset pointer, double tolerance) {
    double? hit;
    var nearest = tolerance;
    for (final coupling in _visibleCouplings) {
      final index = _visibleLegs.indexOf(coupling.leg);
      final distance = (pointer - _couplingCenter(coupling, index)).distance;
      if (distance < nearest) {
        nearest = distance;
        hit = coupling.station;
      }
    }
    return hit;
  }

  double stationAt(Offset pointer, _RackLeg leg) {
    final start = _screen(leg.start);
    final direction = _screen(leg.end) - start;
    final fromStart = pointer - start;
    final fraction =
        (fromStart.dx * direction.dx + fromStart.dy * direction.dy) /
            direction.distanceSquared;
    final distance = fraction * (leg.end - leg.start).distance;
    return leg.station +
        (distance - leg.stationInset) / leg.stationSpan * leg.length;
  }

  int? pipeAt(Offset pointer, int stage) {
    if (!plan.turns.containsKey(stage) &&
        !plan.kickDimensions.containsKey(stage)) return null;
    final profile = plan.profiles[stage];
    int? hit;
    var nearest = 18 * _uiUnit;
    for (var i = 0; i < _visibleLegs.length; i++) {
      final leg = _visibleLegs[i];
      if (leg.stage != stage) continue;
      for (var pipe = 0; pipe < profile.length; pipe++) {
        final distance = _pipeDistance(pointer, i, pipe, profile[pipe].center, nearest);
        if (distance < nearest) {
          nearest = distance;
          hit = pipe;
        }
      }
    }
    return hit;
  }

  Offset _pipeEnd(int index, double center) {
    final leg = _visibleLegs[index];
    final wallKick = plan.wallKicks[leg.stage];
    if (plan.kickSlopeLegs.contains(leg)) {
      if (wallKick != null) return wallKick.cornerAt(leg.end, center);
      final outlet = plan.parallelOutlets[leg.stage];
      if (outlet != null) return outlet.endAt(leg.end, center);
      final across = plan.crossRackOutlets[leg.stage];
      if (across != null) return across.at(leg.end, center);
    }
    if (plan.isStackedInTop(leg)) return leg.end;
    if (_hasKickOutletJoin(index + 1)) {
      return _pipeStart(index + 1, center);
    }
    return leg.end + _join(_normals[index], _outgoingNormal(index), center);
  }

  bool _hasKickOutletJoin(int index) =>
      index > 0 && index < _visibleLegs.length &&
      _visibleLegs[index - 1].stage == _visibleLegs[index].stage &&
      plan.kickSlopeLegs.contains(_visibleLegs[index]) &&
      (plan.parallelOutlets.containsKey(_visibleLegs[index].stage) ||
          plan.crossRackOutlets.containsKey(_visibleLegs[index].stage));

  Offset _pipeStart(int index, double center) {
    final leg = _visibleLegs[index];
    if (plan.wallKickOutlets.contains(leg)) {
      return plan.wallKicks[leg.stage]!.cornerAt(leg.start, center);
    }
    if (plan.stackedPlanLegs.contains(leg)) return leg.start;
    if (plan.kickSlopeLegs.contains(leg)) {
      final outlet = plan.parallelOutlets[leg.stage];
      if (outlet != null) {
        final slope = plan.kickSlopes[leg.stage]!;
        // Parallel pipes start at different stations to reach one side plane.
        final shift = _hasKickOutletJoin(index)
            ? outlet.distanceFromEdge(center) *
                (outlet.multiplier - slope.advance / slope.lateral.abs())
            : 0.0;
        return leg.start + outlet.normal * center + outlet.heading * shift;
      }
      final across = plan.crossRackOutlets[leg.stage];
      if (across != null) return across.at(leg.start, center);
    }
    return leg.start + _join(_normals[index], _incomingNormal(index), center);
  }

  Offset _strutEdge(_RackSupport support) {
    final bundleEdge = plan.profiles[support.leg.stage].fold(support.width / 2,
        (edge, pipe) => math.max(edge, pipe.center + pipe.diameter / 2));
    return _screen(support.center + support.normal * bundleEdge);
  }

  Offset _handle(_RackSupport support) =>
      plan.isStackedInTop(support.leg)
          ? _screen(support.center)
          : _strutEdge(support) + support.normal * (13 * _handleUnit);

  _RackSupport? supportAt(Offset pointer, double tolerance,
      {bool handlesOnly = false}) {
    _RackSupport? hit;
    var nearest = tolerance;
    for (final support in supports) {
      final relative = pointer - _screen(support.center);
      final alongStrut =
          relative.dx * support.normal.dx + relative.dy * support.normal.dy;
      final halfWidth = plan.isStackedInTop(support.leg)
          ? 0.0 : support.width * scale / 2;
      final closest = support.normal * alongStrut.clamp(-halfWidth, halfWidth);
      final handleDistance = (pointer - _handle(support)).distance;
      final distance = handlesOnly
          ? handleDistance
          : math.min(handleDistance, (relative - closest).distance);
      if (distance < nearest) {
        nearest = distance;
        hit = support;
      }
    }
    return hit;
  }

  int? stageAt(Offset position, double tolerance) {
    int? stage;
    var nearest = tolerance;
    for (final (index, leg) in _visibleLegs.indexed) {
      final profile = plan.profiles[leg.stage];
      for (final (pipeIndex, pipe) in profile.indexed) {
        final radius = math.max(1.05 * _uiUnit, pipe.diameter * scale) / 2;
        final distance = _pipeDistance(
            position, index, pipeIndex, pipe.center, nearest + radius) - radius;
        if (distance <= nearest) {
          nearest = distance;
          stage = leg.stage;
        }
      }
    }
    for (final (point, index, heading, width) in plan.fittings) {
      if (_fittingRect(point, heading, width)
          .inflate(tolerance / 3)
          .contains(position)) {
        return index;
      }
    }
    return stage;
  }

  double _pipeDistance(Offset pointer, int index, int pipe, double center,
      double tolerance) {
    final (start, end, corner, direction) = _straightPipe(index, pipe, center);
    if (direction == Offset.zero) return double.infinity;
    var distance = _distanceToSegment(pointer, _screen(start), _screen(end));
    final curve = _pipeCorner(index, pipe, center, end, corner, direction);
    if (curve == null || !curve.getBounds().inflate(tolerance).contains(pointer)) {
      return distance;
    }
    for (final metric in curve.computeMetrics()) {
      final steps = (metric.length / (6 * _uiUnit)).ceil();
      var from = _screen(end);
      for (var step = 1; step <= steps; step++) {
        final to = metric.getTangentForOffset(metric.length * step / steps)!.position;
        distance = math.min(distance, _distanceToSegment(pointer, from, to));
        from = to;
      }
    }
    return distance;
  }

  double _distanceToSegment(Offset point, Offset start, Offset end) {
    final delta = end - start;
    final relative = point - start;
    if (delta == Offset.zero) return relative.distance;
    final fraction = ((relative.dx * delta.dx + relative.dy * delta.dy) /
            delta.distanceSquared)
        .clamp(0.0, 1.0);
    return (relative - delta * fraction).distance;
  }

  _RackSupport? previewSupport(Offset pointer, List<double> positions) {
    _RackSupport? preview;
    var nearest = double.infinity;
    for (var i = 0; i < _visibleLegs.length; i++) {
      final leg = _visibleLegs[i];
      if (plan.stages[leg.stage].type == RunSegmentType.fitting) continue;
      final projected = stationAt(pointer, leg);
      if (projected <= leg.station || projected >= leg.station + leg.length) continue;
      var first = (leg.station * _supportStepsPerInch).floor() + 1;
      var last = ((leg.station + leg.length) * _supportStepsPerInch).ceil() - 1;
      final profile = plan.profiles[leg.stage];
      if (plan.stages[leg.stage].has90Corner) {
        // A strut needs the straight portion shared by all pipes in the rack.
        for (final (pipeIndex, pipe) in profile.indexed) {
          final (start, end, _, _) = _straightPipe(i, pipeIndex, pipe.center);
          first = math.max(first,
              (stationAt(_screen(start), leg) * _supportStepsPerInch).ceil());
          last = math.min(last,
              (stationAt(_screen(end), leg) * _supportStepsPerInch).floor());
        }
      }
      if (first > last) continue;
      final station = (projected * _supportStepsPerInch).round()
          .clamp(first, last) / _supportStepsPerInch;
      if (positions.contains(station)) continue;
      final point = _pointAt(leg, station);
      final stacked = plan.isStackedInTop(leg);
      final bundle = profile.fold(0.0, (edge, pipe) => math.max(
          edge, (stacked ? 0 : pipe.center.abs()) + pipe.diameter / 2));
      final delta = pointer - _screen(point);
      final width = plan.struts[leg.stage];
      if (delta.distance > math.max(bundle, width / 2) * scale + 32 * _uiUnit ||
          delta.distance >= nearest) continue;
      nearest = delta.distance;
      preview = plan.supportAt(-1, station, 0);
    }
    return preview;
  }

  (Offset, Offset, Offset, Offset) _straightPipe(int index, int pipe, double center) {
    final leg = _visibleLegs[index];
    final from = _pipeStart(index, center);
    final to = _pipeEnd(index, center);
    final delta = to - from;
    if (delta == Offset.zero) return (from, to, to, Offset.zero);
    final direction = delta / delta.distance;
    final isKick = plan.stages[leg.stage].isKick90 || plan.isStackedInTop(leg);
    final normal = _normals[index];
    final before = _bendRadius(index, pipe);
    final after = _bendRadius(index + 1, pipe);
    final trimStart = isKick ? math.min(_cornerRadii[index], delta.distance / 3)
        : _cornerRadii[index];
    final trimEnd = isKick ? math.min(_cornerRadii[index + 1], delta.distance / 3)
        : _cornerRadii[index + 1];
    final start = before > 0 ? from + direction * before
        : trimStart > 0 ? (isKick ? from : leg.start + normal * center) +
            direction * trimStart : from;
    final end = after > 0 ? to - direction * after
        : trimEnd > 0 ? (isKick ? to : leg.end + normal * center) -
            direction * trimEnd : to;
    return (start, end, to, direction);
  }

  Path? _pipeCorner(int index, int pipe, double center, Offset end,
      Offset corner, Offset direction) {
    final radius = _bendRadius(index + 1, pipe);
    final trim = _cornerRadii[index + 1];
    if (radius == 0 && trim == 0) return null;
    final leg = _visibleLegs[index];
    final outgoing = _outgoingNormal(index);
    final isKick = plan.stages[leg.stage].isKick90 || plan.isStackedInTop(leg);
    final nextDelta = _pipeEnd(index + 1, center) - corner;
    final nextDirection = isKick && nextDelta != Offset.zero
        ? nextDelta / nextDelta.distance
        : Offset(outgoing.dy, -outgoing.dx);
    final next = radius > 0
        ? corner + nextDirection * radius
        : (isKick ? corner : leg.end + outgoing * center) +
            nextDirection * (isKick ? math.min(trim, nextDelta.distance / 3) : trim);
    final from = _screen(end);
    final target = _screen(next);
    final path = Path()..moveTo(from.dx, from.dy);
    if (radius > 0) {
      path.arcToPoint(target, radius: Radius.circular(radius * scale),
          clockwise: _clockwise(direction, nextDirection));
    } else {
      final control = _screen(corner);
      path.quadraticBezierTo(control.dx, control.dy, target.dx, target.dy);
    }
    return path;
  }

  Rect _fittingRect(Offset point, Offset heading, double width) {
    final across = math.max(20.0, width * scale);
    final along = math.max(18.0, math.min(30.0, across * .5));
    return Rect.fromCenter(
      center: _screen(point),
      width: heading.dx == 0 ? across : along,
      height: heading.dx == 0 ? along : across,
    );
  }

  // Join neighboring pipe centerlines at the same distance from the rack
  // centerline, so inside and outside pipes remain distinct at a turn.
  Offset _join(Offset normal, Offset neighbor, double center) {
    final dot = normal.dx * neighbor.dx + normal.dy * neighbor.dy;
    return dot > -.8
        ? (normal + neighbor) * (center / (1 + dot))
        : normal * center;
  }

  void _label(Canvas canvas, Size size, String text, Offset anchor, Color color,
      {double fontSize = 11, Offset outward = Offset.zero}) {
    final painter = TextPainter(
      text: TextSpan(
          text: text, style: TextStyle(color: color, fontSize: fontSize)),
      textDirection: TextDirection.ltr,
    )..layout();
    final textSize = painter.size * _uiUnit;
    final center = anchor + Offset(
      outward.dx * (textSize.width / 2 + 5 * _uiUnit),
      outward.dy * (textSize.height / 2 + 5 * _uiUnit),
    );
    final position = Offset(
      (center.dx - textSize.width / 2)
          .clamp(2.0, math.max(2.0, size.width - textSize.width - 2)),
      (center.dy - textSize.height / 2)
          .clamp(2.0, math.max(2.0, size.height - textSize.height - 2)),
    );
    canvas.drawRect((position & textSize).inflate(2 * _uiUnit),
        Paint()..color = const Color(0xFF101215));
    _paintRackText(canvas, painter, position, _uiUnit);
    painter.dispose();
  }

  void _supportDimension(Canvas canvas, Size size, _RackSupport support) {
    final outsideSpan = plan.outsideSupportSpan(support);
    if (outsideSpan != null &&
        _drawOutsideSupportSpan(canvas, size, support, outsideSpan)) {
      return;
    }
    final stage = plan.stages[support.leg.stage];
    final corner = (stage.distanceBefore90 ?? 0) + plan.stageStarts[support.leg.stage];
    final previousStation = stage.isBoxTransition && support.station >= corner
        ? corner : support.previousStation;
    final midpoint = (previousStation + support.station) / 2;
    final ink = Paint()
      ..color = const Color(0xFF6BE5A7)
      ..strokeWidth = 1.25 * _uiUnit;
    Offset? previousEnd;
    Offset? endTick;
    Offset? label;
    var nearestToMidpoint = double.infinity;
    for (var i = 0; i < _visibleLegs.length; i++) {
      final leg = _visibleLegs[i];
      final start = math.max(previousStation, leg.station);
      final end = math.min(support.station, leg.station + leg.length);
      if (end <= start) continue;
      final normal = _normals[i];
      final edge = plan.profiles[leg.stage].fold(plan.struts[leg.stage] / 2,
          (edge, pipe) => math.max(edge, pipe.center + pipe.diameter / 2));
      final offset = normal * (edge * scale + 28 * _uiUnit);
      final startCenter = _screen(_pointAt(leg, start));
      final endCenter = _screen(_pointAt(leg, end));
      final a = startCenter + offset;
      final b = endCenter + offset;
      final tick = normal * (5 * _uiUnit);
      if (previousEnd != a) {
        if (previousEnd != null && endTick != null) {
          canvas.drawLine(previousEnd - endTick, previousEnd + endTick, ink);
        }
        canvas.drawLine(a - tick, a + tick, ink);
      }
      canvas.drawLine(a, b, ink);
      previousEnd = b;
      endTick = tick;
      final labelStation = midpoint.clamp(start, end);
      final distance = (labelStation - midpoint).abs();
      if (distance < nearestToMidpoint) {
        nearestToMidpoint = distance;
        label = Offset.lerp(a, b, (labelStation - start) / (end - start))! +
            normal * (14 * _uiUnit);
      }
    }
    if (previousEnd != null && endTick != null) {
      canvas.drawLine(previousEnd - endTick, previousEnd + endTick, ink);
    }
    if (label != null) {
      _label(canvas, size, _rackInches(support.station - previousStation),
          label, ink.color,
          fontSize: 12);
    }
  }

  bool _drawOutsideSupportSpan(Canvas canvas, Size size,
      _RackSupport support, _OutsideSupportSpan span) {
    final path = Path();
    final clearance = math.max(1.1 * _uiUnit,
        plan.profiles[span.stage][span.pipe].diameter * scale) / 2 + 14 * _uiUnit;
    var outsideSide = 1.0;
    final pipeId = plan.stages[span.stage].pipePathAt(span.pipe);
    Offset? first, last, firstTick, lastTick, label;
    for (final (index, leg) in _visibleLegs.indexed) {
      final legEnd = leg.station + leg.length;
      if (legEnd <= support.previousStation || leg.station >= support.station) continue;
      final stage = plan.stages[leg.stage];
      final profile = plan.profiles[leg.stage];
      final pipe = leg.stage == span.stage ? span.pipe
          : List.generate(profile.length, stage.pipePathAt).indexOf(pipeId);
      if (pipe < 0) return false;
      final center = profile[pipe].center;
      final (start, end, corner, direction) = _straightPipe(index, pipe, center);
      final normal = _normals[index];
      final trimmedLength = (end - start).distance;
      if (trimmedLength == 0) continue;
      Offset onPipe(double station) {
        final delta = _pointAt(leg, station) - start;
        final along = delta.dx * direction.dx + delta.dy * direction.dy;
        return start + direction * along.clamp(0.0, trimmedLength);
      }
      final a = _screen(support.previousStation > leg.station
          ? onPipe(support.previousStation) : start);
      final b = _screen(support.station < legEnd ? onPipe(support.station) : end);
      path.moveTo(a.dx, a.dy);
      path.lineTo(b.dx, b.dy);
      first ??= a;
      firstTick ??= normal;
      last = b;
      lastTick = normal;
      if (legEnd < support.station) {
        final curve = _pipeCorner(index, pipe, center, end, corner, direction);
        if (curve != null) {
          path.addPath(curve, Offset.zero);
          if (leg.stage == span.stage) {
            final metric = curve.computeMetrics().firstOrNull;
            if (metric != null) {
              final incoming = metric.getTangentForOffset(0)!.vector;
              final outgoing = metric.getTangentForOffset(metric.length)!.vector;
              outsideSide = incoming.dx * outgoing.dy - incoming.dy * outgoing.dx > 0 ? -1 : 1;
              final middle = metric.getTangentForOffset(metric.length / 2)!;
              final curveOutward = Offset(-middle.vector.dy, middle.vector.dx) * outsideSide;
              label = middle.position + curveOutward * (clearance + 14 * _uiUnit);
            }
          }
        }
      }
    }
    if (first == null || label == null) return false;
    // Keep the dimension visibly outside the conduit silhouette. Offset the
    // same physical route rather than drawing a green line on its centerline.
    final dimension = Path();
    first = null;
    for (final metric in path.computeMetrics()) {
      final steps = math.max(1, (metric.length / (3 * _uiUnit)).ceil());
      for (var step = 0; step <= steps; step++) {
        final tangent = metric.getTangentForOffset(metric.length * step / steps);
        if (tangent == null) continue;
        final normal = Offset(-tangent.vector.dy, tangent.vector.dx) * outsideSide;
        final at = tangent.position + normal * clearance;
        if (step == 0) {
          dimension.moveTo(at.dx, at.dy);
        } else {
          dimension.lineTo(at.dx, at.dy);
        }
        first ??= at;
        last = at;
      }
    }
    if (first == null || last == null) return false;
    final ink = Paint()
      ..color = const Color(0xFF6BE5A7)
      ..strokeWidth = 1.5 * _uiUnit
      ..style = PaintingStyle.stroke;
    canvas.drawPath(dimension, ink);
    final fromTick = firstTick! * (6 * _uiUnit);
    final toTick = lastTick! * (6 * _uiUnit);
    canvas.drawLine(first - fromTick, first + fromTick, ink);
    canvas.drawLine(last! - toTick, last + toTick, ink);
    _label(canvas, size, _rackInches(span.length), label, ink.color,
        fontSize: 12);
    return true;
  }

  void _drawOffsetDimension(Canvas canvas, Size size, int stageIndex) {
    final offset = plan.offsets[stageIndex];
    final heading = plan.offsetHeadings[stageIndex];
    if (offset == null || heading == null) return;
    final first = _visibleLegs.firstWhere((leg) => leg.stage == stageIndex);
    final normal =
        _RackPlan._rightNormal(heading) * (offset.lateral < 0 ? -1.0 : 1.0);
    final bundleEdge = plan.profiles[stageIndex].fold(0.0,
        (edge, pipe) => math.max(edge, pipe.center.abs() + pipe.diameter / 2));
    final a =
        _screen(first.start + normal * (bundleEdge + offset.lateral.abs())) +
            normal * (15 * _uiUnit);
    final b = a + heading * (offset.finishedLength * scale);
    final tick = normal * (5 * _uiUnit);
    final ink = Paint()
      ..color = const Color(0xFF6BE5A7)
      ..strokeWidth = 1.2 * _uiUnit;
    canvas.drawLine(a, b, ink);
    canvas.drawLine(a - tick, a + tick, ink);
    canvas.drawLine(b - tick, b + tick, ink);
    // Leave enough room for a horizontal label alongside a vertical run.
    final label = _rackInches(offset.finishedLength);
    final gap = normal.dx.abs() * label.length * 3.5 + 11;
    _label(
        canvas, size, label, (a + b) / 2 + normal * (gap * _uiUnit), ink.color,
        fontSize: 12);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final supportPaint = Paint()
      ..color = const Color(0xFF838E9D)
      ..strokeWidth = math.max(2.0, 1.625 * scale);
    for (final support in supports) {
      if (plan.isStackedInTop(support.leg)) continue;
      final half = support.normal * (support.width / 2);
      supportPaint.color = support.index == selectedSupport
          ? const Color(0xFF6BE5A7)
          : const Color(0xFF838E9D);
      canvas.drawLine(_screen(support.center - half),
          _screen(support.center + half), supportPaint);
    }
    final visibleLegs = _visibleLegs;
    final normals = _normals;
    final conduitPaint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < visibleLegs.length; i++) {
      final leg = visibleLegs[i];
      final profile = plan.profiles[leg.stage];
      for (var pipeIndex = 0; pipeIndex < profile.length; pipeIndex++) {
        final pipe = profile[pipeIndex];
        conduitPaint.color = leg.stage == selectedStage &&
                (selectedPipe == null || selectedPipe == pipeIndex)
            ? const Color(0xFF6BE5A7)
            : const Color(0xFFD2DEE7);
        conduitPaint.strokeWidth =
            math.max(1.05 * _uiUnit, pipe.diameter * scale);
        final (start, end, cornerEnd, direction) =
            _straightPipe(i, pipeIndex, pipe.center);
        if (direction == Offset.zero) continue;
        canvas.drawLine(
          _screen(start),
          _screen(end),
          conduitPaint,
        );
        if (_pipeCorner(i, pipeIndex, pipe.center, end, cornerEnd, direction)
            case final path?) {
          canvas.drawPath(
            path,
            conduitPaint..style = PaintingStyle.stroke,
          );
        }
      }
    }
    const highlight = Color(0xFF6BE5A7);
    for (final entry in _couplingGroups.entries) {
      final (leg, station) = entry.key;
      final index = visibleLegs.indexOf(leg);
      _drawCouplingGroup(canvas, [
        for (final coupling in entry.value)
          (_couplingCenter(coupling, index), coupling.pipe.diameter * scale),
      ], (leg.end - leg.start).direction, _uiUnit, station == selectedCoupling);
    }
    final tick = Paint()..strokeWidth = 1.2;
    (String, Offset)? stubLabel;
    for (var i = 0; i < visibleLegs.length; i++) {
      final leg = visibleLegs[i];
      final stage = plan.stages[leg.stage];
      final selected = leg.stage == selectedStage;
      if (selected && stage.savedResult?.settings['view'] == 'offset') continue;
      if (!selected) continue;
      final normal = normals[i];
      final turn = selected ? plan.turns[leg.stage] : null;
      final kick = selected ? plan.kickDimensions[leg.stage] : null;
      if ((turn != null || kick != null) && selectedPipe != null) {
        final slopeLeg = plan.kickSlopeLegs.contains(leg);
        final nextIsSlope = i + 1 < visibleLegs.length &&
            visibleLegs[i + 1].stage == leg.stage &&
            plan.kickSlopeLegs.contains(visibleLegs[i + 1]);
        if (nextIsSlope) continue;
        final pipe = plan.profiles[leg.stage][selectedPipe!];
        final incoming = slopeLeg || leg.station == plan.stageStarts[leg.stage];
        final startIndex = slopeLeg && i > 0 &&
                visibleLegs[i - 1].stage == leg.stage
            ? i - 1
            : i;
        final a = _screen(_pipeStart(startIndex, pipe.center));
        final b = _screen(_pipeEnd(i, pipe.center));
        final length = kick == null
            ? leg.length + turn!.extra(selectedPipe!)
            : incoming ? kick[selectedPipe!].leg : kick[selectedPipe!].stub;
        final label = kick == null
            ? (incoming ? 'In' : 'Out')
            : (incoming ? 'Leg' : 'Stub');
        final side = pipe.center < 0 ? -1.0 : 1.0;
        final delta = b - a;
        if (delta == Offset.zero) continue;
        final dimensionNormal = _RackPlan._rightNormal(delta / delta.distance);
        final offset = dimensionNormal *
            side * (pipe.diameter * scale / 2 + 7 * _uiUnit);
        final halfTick = dimensionNormal * (5 * _uiUnit);
        tick
          ..color = highlight
          ..strokeWidth = 1.2 * _uiUnit;
        canvas.drawLine(a + offset, b + offset, tick);
        canvas.drawLine(a + offset - halfTick, a + offset + halfTick, tick);
        canvas.drawLine(b + offset - halfTick, b + offset + halfTick, tick);
        final text = '$label ${_rackInches(length)}';
        final labelGap = kick != null && !incoming ? 22.0 : 10.0;
        final anchor = (a + b) / 2 + offset +
            dimensionNormal * side * (labelGap * _uiUnit);
        if (kick != null && !incoming) {
          stubLabel = (text, anchor);
        } else {
          _label(canvas, size, text, anchor, highlight, fontSize: 12);
        }
        continue;
      }
      final hasHandleBesideRun = !plan.isStackedInTop(leg) &&
          supports.any((support) => support.leg == leg);
      final side = hasHandleBesideRun ? -1.0 : 1.0;
      final outside = normal * side;
      final edge = plan.profiles[leg.stage].fold(
          0.0, (edge, pipe) => math.max(edge, pipe.center * side + pipe.diameter / 2));
      final offset = outside * (edge * scale + 8 * _uiUnit);
      final end = _screen(leg.end) + offset;
      final start = _screen(leg.start) + offset;
      final halfTick = normal * (3 * _uiUnit);
      tick.color = highlight;
      canvas.drawLine(end - halfTick, end + halfTick, tick);
      canvas.drawLine(start - halfTick, start + halfTick, tick);
      canvas.drawLine(start, end, tick);
      _label(canvas, size, _rackInches(leg.length), (start + end) / 2,
          highlight, fontSize: 12, outward: outside);
    }
    if (selectedStage != null)
      _drawOffsetDimension(canvas, size, selectedStage!);
    final boxPaint = Paint()
      ..color = const Color(0xFF6BE5A7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final start = _screen(Offset.zero);
    if (visibleLegs.isNotEmpty &&
        (_screen(plan.end) - start).distance >= 24 * _uiUnit &&
        !plan.fittings.any((fitting) => fitting.$1 == plan.end)) {
      final normal = normals.last;
      final lastStage = plan.stages.last;
      final direction = _RackPlan._cornerDirection(lastStage);
      final label = lastStage.isKick90 && (direction == 'up' || direction == 'down')
          ? '90° $direction' : 'End';
      final outlet = plan.parallelOutlets[visibleLegs.last.stage];
      final across = plan.crossRackOutlets[visibleLegs.last.stage];
      final terminal = outlet == null
          ? across == null
              ? plan.end
              : across.at(plan.end, 0)
          : outlet.endAt(plan.end, 0);
      final outward = outlet == null
          ? across?.heading ?? Offset(normal.dy, -normal.dx)
          : outlet.normal * outlet.side;
      _terminal(canvas, size, terminal, outward, label, boxPaint);
    }
    if (!plan.fittings.any((fitting) => fitting.$1 == Offset.zero)) {
      final normal = normals.firstOrNull ?? const Offset(0, 1);
      _terminal(canvas, size, Offset.zero, Offset(-normal.dy, normal.dx),
          plan.startsAtBox ? 'Start box' : 'Start', boxPaint);
    }
    for (final (point, index, heading, width) in plan.fittings) {
      final rect = _fittingRect(point, heading, width);
      canvas.drawRect(rect, Paint()..color = const Color(0xFF29323B));
      boxPaint.color = index == selectedStage ? highlight : Colors.white70;
      canvas.drawRect(rect, boxPaint);
      _label(canvas, size, plan.stages[index].label,
          rect.topCenter - const Offset(0, 9), boxPaint.color);
    }
    for (final support in supports) {
      if (support.index == selectedSupport) {
        if (showSupportDimension) _supportDimension(canvas, size, support);
      }
    }
    for (final outlet in plan.wallKickOutlets) {
      final run = plan.stackedPlanLegs
          .firstWhereOrNull((leg) =>
              leg.station == outlet.station + outlet.length) ?? outlet;
      final kick = plan.wallKicks[outlet.stage]!;
      final direction = run.end - run.start;
      if (direction == Offset.zero) continue;
      final point = _screen(_pointAt(run, run.station + run.length * .7));
      final heading = kick.heading;
      final room = (heading.dx > 0 ? size.width - point.dx : point.dx) * heading.dx.abs() +
          (heading.dy > 0 ? size.height - point.dy : point.dy) * heading.dy.abs();
      final otherRoom = size.width * heading.dx.abs() +
          size.height * heading.dy.abs() - room;
      final labelRoom = (heading.dx.abs() * 100 + heading.dy.abs() * 36) * _uiUnit;
      final awayFromIncoming = room < labelRoom && otherRoom > room ? -heading : heading;
      final end = point + awayFromIncoming * (15 * _uiUnit);
      canvas.drawLine(point, end, Paint()
        ..color = highlight
        ..strokeWidth = 1.2 * _uiUnit);
      _label(canvas, size, 'Use Wall view', end, highlight,
          fontSize: 12, outward: awayFromIncoming);
    }
    final handleInk = Paint();
    for (final support in supports) {
      final center = _handle(support);
      final selected = support.index == selectedSupport;
      handleInk
        ..color = selected ? highlight : const Color(0xFFB4C3D1)
        ..strokeWidth = 1.5 * _uiUnit;
      if (!plan.isStackedInTop(support.leg)) {
        canvas.drawLine(_strutEdge(support), center, handleInk);
      }
      canvas.drawCircle(center, 9 * _handleUnit, handleInk);
      handleInk.color =
          selected ? const Color(0xFF28553F) : const Color(0xFF344552);
      canvas.drawCircle(center, 5 * _handleUnit, handleInk);
    }
    if (visibleLegs.isEmpty && plan.legs.isNotEmpty) {
      final marker = Paint()
        ..color = Colors.white70
        ..strokeWidth = 1;
      canvas.drawCircle(start, 9, marker..style = PaintingStyle.stroke);
    }
    if (stubLabel case (final text, final anchor)?) {
      _label(canvas, size, text, anchor, highlight, fontSize: 12);
    }
  }

  @override
  bool shouldRepaint(_RackDrawing oldDelegate) =>
      plan != oldDelegate.plan ||
      scale != oldDelegate.scale ||
      viewportCenter != oldDelegate.viewportCenter ||
      selectedStage != oldDelegate.selectedStage ||
      selectedPipe != oldDelegate.selectedPipe ||
      selectedSupport != oldDelegate.selectedSupport ||
      selectedCoupling != oldDelegate.selectedCoupling ||
      showSupportDimension != oldDelegate.showSupportDimension ||
      supports != oldDelegate.supports;
}

void _drawRiserCouplings(Canvas canvas, Offset start, Offset end,
    List<double> cuts, double rise, double unit) {
  final fill = Paint()..color = const Color(0xFF101215);
  final outline = Paint()
    ..color = const Color(0xFFE6BB81)
    ..style = PaintingStyle.stroke
    ..strokeWidth = unit;
  var station = 0.0;
  for (final cut in cuts) {
    station += cut;
    final center = Offset.lerp(start, end, station / rise)!;
    final sleeve =
        Rect.fromCenter(center: center, width: 8 * unit, height: 5 * unit);
    canvas.drawRect(sleeve, fill);
    canvas.drawRect(sleeve, outline);
  }
}

class RackBoxStartPainter extends CustomPainter {
  const RackBoxStartPainter({
    required this.rise,
    required this.run,
    required this.verticalSupports,
    required this.horizontalSupport,
    required this.riserCuts,
  });

  final double rise, run;
  final List<double> verticalSupports, riserCuts;
  double? get verticalSupport => verticalSupports.firstOrNull;
  final double? horizontalSupport;

  factory RackBoxStartPainter.fromStage(RackState rack, RunSegment stage) {
    final rise = stage.distanceBefore90 ?? 0.0;
    final vertical = rack.supportPositions.where((position) => position < rise);
    final horizontal = rack.supportPositions.firstWhereOrNull((position) =>
        rack.getSupportLabel(position)?.startsWith('Horizontal (off Wall)') ==
        true);
    return RackBoxStartPainter(
      rise: rise,
      run: stage.distanceAfter90 ?? 0,
      verticalSupports: vertical.toList(),
      riserCuts: stage.riserCuts,
      horizontalSupport:
          horizontal == null ? null : math.max(0.0, horizontal - rise),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (rise <= 0 || run <= 0 || size.width <= 48 || size.height <= 50) return;
    const boxWidth = 16.0;
    const boxHeight = 27.0;
    final scale = math.min(
      (size.width - 48) / run,
      (size.height - 50) / rise,
    );
    final runWidth = run * scale;
    final riseHeight = rise * scale;
    final cornerX = math.max(runWidth + 22, size.width * 0.73);
    final left = cornerX - runWidth;
    final top = (size.height - riseHeight - boxHeight) / 2;
    final corner = Offset(cornerX, top);
    final box = corner + Offset(0, riseHeight);
    final conduit = Paint()
      ..color = Colors.white54
      ..strokeWidth = 4;
    final support = Paint()
      ..color = Colors.white
      ..strokeWidth = 3;
    final arrow = Paint()
      ..color = const Color(0xFF6BE5A7)
      ..strokeWidth = 3;

    canvas.drawLine(box, corner, conduit);
    canvas.drawLine(corner, Offset(left, corner.dy), conduit);
    canvas.drawRect(
      Rect.fromCenter(
        center: box + const Offset(0, boxHeight / 2),
        width: boxWidth,
        height: boxHeight,
      ),
      Paint()
        ..color = Colors.white54
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    if (riseHeight >= 18) {
      final length = math.min(23.0, riseHeight - 5);
      _drawArrow(canvas, corner + Offset(0, length + 5), const Offset(0, -1),
          length, arrow);
    }
    if (runWidth >= 18) {
      final length = math.min(26.0, runWidth);
      _drawArrow(canvas, Offset(left + length, corner.dy), const Offset(-1, 0),
          length, arrow);
    }

    _drawRiserCouplings(canvas, box, corner, riserCuts, rise, 1);
    for (final vertical in verticalSupports) {
      final y = box.dy - vertical * scale;
      canvas.drawLine(
          Offset(corner.dx - 10, y), Offset(corner.dx + 10, y), support);
    }
    final horizontal = horizontalSupport;
    if (horizontal != null && run > 0 && horizontal <= run) {
      final x = corner.dx - horizontal * scale;
      canvas.drawLine(
          Offset(x, corner.dy - 8), Offset(x, corner.dy + 8), support);
    }
  }

  static void _drawArrow(Canvas canvas, Offset start, Offset direction,
      double length, Paint paint) {
    final end = start + direction * length;
    final base = end - direction * 10;
    final side = Offset(-direction.dy, direction.dx) * 5;
    canvas.drawLine(start, end, paint);
    canvas.drawPath(
        Path()
          ..moveTo(end.dx, end.dy)
          ..lineTo((base + side).dx, (base + side).dy)
          ..lineTo((base - side).dx, (base - side).dy)
          ..close(),
        paint);
  }

  @override
  bool shouldRepaint(RackBoxStartPainter oldDelegate) =>
      rise != oldDelegate.rise ||
      run != oldDelegate.run ||
      !const ListEquality<double>().equals(verticalSupports, oldDelegate.verticalSupports) ||
      !const ListEquality<double>().equals(riserCuts, oldDelegate.riserCuts) ||
      horizontalSupport != oldDelegate.horizontalSupport;
}
