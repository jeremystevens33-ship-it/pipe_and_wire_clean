import 'help_video_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'dart:math' as math;
import 'code_screen.dart';
import 'main_menu_screen.dart';
import 'rack_builder_11.dart';
import 'rack_state.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import 'box_layout_strut.dart';
import 'box_layout_group_move.dart';
import 'box_layout_distribute_dialog.dart';
import 'box_layout_print.dart';
import 'box_layout_file.dart';
import 'pw_file_button.dart';
import 'app_share.dart';
import 'swirling_help_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _boxFillColor = Color(0xFF69747D);
const _strutMetalColors = [
  Color(0xFFC2C4C6),
  Color(0xFF979A9D),
  Color(0xFFAAADB0),
];

// Leave empty-space drags to the viewport, even while choosing a group.
class _BoxGroupPanRecognizer extends PanGestureRecognizer {
  bool Function(Offset)? canStart;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      (canStart?.call(event.localPosition) ?? false) &&
      super.isPointerAllowed(event);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: BoxLayoutModeScreen(),
  ));
}

class BoxLayoutModeScreen extends StatefulWidget {
  final double? preCalculatedCenterToCenter;
  final List<ConduitData>? prePopulatedConduits;
  final List<double>? preCalculatedCenterMarks;
  final double? prePopulatedStrutDepth;
  final bool showBackButton;
  final String? initialFileContents;
  final VoidCallback? onInitialFileHandled;

  const BoxLayoutModeScreen({
    super.key,
    this.preCalculatedCenterToCenter,
    this.prePopulatedConduits,
    this.preCalculatedCenterMarks,
    this.prePopulatedStrutDepth,
    this.showBackButton = false,
    this.initialFileContents,
    this.onInitialFileHandled,
  });

  @override
  State<BoxLayoutModeScreen> createState() => _BoxLayoutModeScreenState();
}

class _BoxLayoutModeScreenState extends State<BoxLayoutModeScreen> {
  final GlobalKey<_BoxLayoutModeState> _widgetKey =
      GlobalKey<_BoxLayoutModeState>();

  @override
  void initState() {
    super.initState();
    if (widget.initialFileContents != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final handled = widget.onInitialFileHandled;
        try {
          await _widgetKey.currentState
              ?._openLayoutFile(contentsOverride: widget.initialFileContents);
        } finally {
          handled?.call();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F1F1F),
        systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: const Color(0xFF1F1F1F),
        ),
        foregroundColor: Colors.white,
        centerTitle: true,
        leadingWidth: widget.showBackButton ? 56 : 130,
        leading: widget.showBackButton
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              )
            : SizedBox(
                width: 130,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const MainMenuScreen()),
                          (route) => false,
                        );
                      },
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                        child: Icon(Icons.home, color: Colors.white, size: 22),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        _widgetKey.currentState?.clearAll();
                      },
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                        child:
                            Icon(Icons.refresh, color: Colors.white, size: 22),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _widgetKey.currentState?.goBackStep();
                      },
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                        child: RotatedBox(
                          quarterTurns: 2,
                          child: Text(
                            "➜",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        title: const Text('Box Layout'),
        actions: [
          PwFileButton(
              key: const ValueKey('box-layout-pw'),
              onSelected: (action) =>
                  _widgetKey.currentState?.pwAction(action)),
          SwirlingHelpButton(
            tooltip: 'Box Layout help',
            child: const Icon(Icons.info_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: const Color(0xFF212121),
                  insetPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 24),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side:
                        const BorderSide(color: Color(0xFFC0C0C0), width: 1.4),
                  ),
                  title: const Text(
                    "Box Layout Tool Help",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                    ),
                  ),
                  content: SizedBox(
                    width: MediaQuery.of(context).size.width * 0.9,
                    child: const SingleChildScrollView(
                      child: ListBody(
                        children: [
                          Text(
                            "This tool precisely calculates pipe spacing across a junction box.",
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 17,
                                height: 1.4),
                          ),
                          SizedBox(height: 16),
                          Text(
                            "Measurements:",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "Once you complete entering your conduits and box size, calculations will display for both top and bottom rows:",
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 17,
                                height: 1.4),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "• TOP ROW: Left edge of box to each pipe center. (Tap 'Space' to toggle center-to-center).",
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 17,
                                height: 1.4),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "• BOTTOM ROW: Box back to each pipe center: row start plus strut projection plus half the actual pipe outside diameter.",
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 17,
                                height: 1.4),
                          ),
                          SizedBox(height: 16),
                          Text(
                            "Pro Tips:",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "• You can start with a known box dimension, or determine the required box size based on the overall pipe edge-to-edge distance, including spacing.",
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 17,
                                height: 1.4),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "• Tap 'MR' (Memory Recall) to reopen up to 5 complete layouts saved on this phone, including all rows, support settings and custom centers. MR returns to results; Expand Box View continues editing.",
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 17,
                                height: 1.4),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "• Tap 'TO THE RACK' to transfer your conduits and calculated spacing straight into Rack Builder for parallel runs.",
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 17,
                                height: 1.4),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "• Strut / Offset selects stacked channel or a measured clearance to pipe outside. Center = support/offset height + half pipe OD. Show Tips changes with each step; the expanded drawing has its own help. Under 1 inch clear gap is a layout advisory, not fitting/tool clearance approval.",
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 17,
                                height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    HelpVideoActions(
                        screen: 'Box Layout',
                        onClose: () => Navigator.pop(context))
                  ],
                ),
              );
            },
          ),
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) =>
                        const CodeScreen(initialCategory: CodeCategory.boxes)),
              );
            },
            child: const Text(
              "NEC",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        minimum: const EdgeInsets.only(bottom: 10),
        maintainBottomViewPadding: true,
        child: Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: _BoxLayoutModeWidget(
            key: _widgetKey,
            preCalculatedCenterToCenter: widget.preCalculatedCenterToCenter,
            prePopulatedConduits: widget.prePopulatedConduits,
            preCalculatedCenterMarks: widget.preCalculatedCenterMarks,
            prePopulatedStrutDepth: widget.prePopulatedStrutDepth,
          ),
        )),
      ),
    );
  }
}

// A row keeps its own conduit/support inputs. Shared box dimensions stay on
// the screen. Coordinates are inches from the same box-back datum.
class _BoxLayoutRow {
  final int id;
  List<String> pipes;
  String space;
  BoxLayoutConduitType type;
  double strutDepth, startIn;
  int strutCount;
  List<double>? marks;
  List<double> pieces;
  bool customCenters;
  bool useOffset;
  double offsetHeight;
  double? centerPitch;
  _BoxLayoutRow(
      {required this.id,
      List<String>? pipes,
      this.space = '',
      this.type = BoxLayoutConduitType.emt,
      this.strutDepth = .875,
      this.strutCount = 0,
      this.startIn = 0,
      this.marks,
      this.customCenters = false,
      this.useOffset = false,
      this.offsetHeight = 0,
      this.centerPitch,
      List<double>? pieces})
      : pipes = pipes ?? [],
        pieces = pieces ?? List.filled(strutCount, strutDepth);
  _BoxLayoutRow copy({int? id}) => _BoxLayoutRow(
      id: id ?? this.id,
      pipes: List.of(pipes),
      space: space,
      type: type,
      strutDepth: strutDepth,
      strutCount: strutCount,
      startIn: startIn,
      marks: marks == null ? null : List.of(marks!),
      pieces: List.of(pieces),
      customCenters: customCenters,
      useOffset: useOffset,
      offsetHeight: offsetHeight,
      centerPitch: centerPitch);
  factory _BoxLayoutRow.fromData(List<dynamic> d) {
    double n(dynamic v) {
      final x = (v as num).toDouble();
      if (!x.isFinite) throw const FormatException('Invalid dimension');
      return x;
    }

    final pipes = (d[1] as List).cast<String>();
    if (pipes.isEmpty ||
        pipes.length > 200 ||
        pipes.any((p) => p.isEmpty || p.length > 24))
      throw const FormatException('Invalid pipes');
    return _BoxLayoutRow(
        id: d[0] as int,
        pipes: List.of(pipes),
        space: d[2] as String,
        type: BoxLayoutConduitType.values[d[3] as int],
        strutDepth: n(d[4]),
        strutCount: d[5] as int,
        startIn: n(d[6]),
        marks: d[7] == null ? null : (d[7] as List).map(n).toList(),
        pieces: (d[8] as List).map(n).toList(),
        customCenters: d[9] as bool,
        useOffset: d[10] as bool,
        offsetHeight: n(d[11]),
        centerPitch: d.length > 12 && d[12] != null ? n(d[12]) : null);
  }
  List<Object?> get data => [
        id,
        pipes,
        space,
        type.index,
        strutDepth,
        strutCount,
        startIn,
        marks,
        pieces,
        customCenters,
        useOffset,
        offsetHeight,
        centerPitch
      ];
}

class _MeasuredBoxRow {
  final _BoxLayoutRow row;
  final List<double> ods, centers;
  final double span;
  _MeasuredBoxRow(this.row, this.ods, this.centers, this.span);
  double get face =>
      row.startIn +
      (row.useOffset
          ? row.offsetHeight
          : row.pieces.fold(0.0, (a, b) => a + b));
  double get front => face + (ods.isEmpty ? 0 : ods.reduce(math.max));
  bool get complete => ods.isNotEmpty && ods.every((d) => d > 0);
}

enum _BoxDepthReference { boxBack, strutFace, wall }

class _BoxLayoutHistoryItem {
  final List<String> pipes;
  final String space;
  final String boxWidth;
  final BoxLayoutConduitType type;
  final FittingType fitting;
  final double strutDepthIn;
  final int strutCount;
  final double boxDepthIn;
  final double wallOffsetIn;
  final List<_BoxLayoutRow>? rows;
  final int activeRow;
  final Map<String, dynamic> view;

  _BoxLayoutHistoryItem({
    required this.pipes,
    required this.space,
    required this.boxWidth,
    required this.type,
    required this.fitting,
    this.strutDepthIn = .875,
    this.strutCount = 0,
    this.boxDepthIn = 0,
    this.wallOffsetIn = 0,
    this.rows,
    this.activeRow = 0,
    this.view = const {},
  });
  Map<String, dynamic> toJson() => {
        'pipes': pipes,
        'space': space,
        'width': boxWidth,
        'type': type.index,
        'fitting': fitting.index,
        'strutDepth': strutDepthIn,
        'strutCount': strutCount,
        'depth': boxDepthIn,
        'wall': wallOffsetIn,
        'rows': rows?.map((r) => r.data).toList(),
        'active': activeRow,
        'view': view
      };
  factory _BoxLayoutHistoryItem.fromJson(Map<String, dynamic> j) {
    final rows = (j['rows'] as List)
        .map((r) => _BoxLayoutRow.fromData(r as List))
        .toList();
    if (rows.isEmpty ||
        rows.length > 100 ||
        rows.map((r) => r.id).toSet().length != rows.length)
      throw const FormatException('Invalid rows');
    final width = j['width'] as String;
    if (width.isEmpty || width.length > 32)
      throw const FormatException('Invalid width');
    return _BoxLayoutHistoryItem(
        pipes: (j['pipes'] as List).cast<String>(),
        space: j['space'] as String,
        boxWidth: width,
        type: BoxLayoutConduitType.values[j['type'] as int],
        fitting: FittingType.values[j['fitting'] as int],
        strutDepthIn: (j['strutDepth'] as num).toDouble(),
        strutCount: j['strutCount'] as int,
        boxDepthIn: (j['depth'] as num).toDouble(),
        wallOffsetIn: (j['wall'] as num).toDouble(),
        rows: rows,
        activeRow: j['active'] as int,
        view: Map<String, dynamic>.from(j['view'] as Map? ?? {}));
  }
}

// Eaton Crouse-Hinds Commercial Products Catalog (2022), p.56, spacing chart.
// https://www.eaton.com/content/dam/eaton/products/conduit-cable-and-wire-management/crouse-hinds/catalog-pages/crouse-hinds-myers-hubs-catalog-page.pdf
// Pair-specific center distances already include approx. 1/8-inch locknut clearance.
// Myers reference only: not a universal lockring/bushing or tool-clearance rule.
const _myersSizes = [.5, .75, 1.0, 1.25, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0];
const _myersCenters32 = [
  [50],
  [54, 58],
  [59, 63, 68],
  [65, 69, 74, 80],
  [71, 75, 80, 86, 92],
  [79, 83, 88, 94, 100, 108],
  [87, 91, 96, 102, 108, 116, 124],
  [97, 101, 106, 112, 118, 126, 134, 144],
  [107, 111, 116, 122, 128, 136, 144, 154, 164],
  [115, 119, 124, 130, 136, 144, 152, 162, 172, 184],
];

double? myersHubSpacingIn(double firstTradeIn, double secondTradeIn) {
  final a = _myersSizes.indexOf(firstTradeIn),
      b = _myersSizes.indexOf(secondTradeIn);
  if (a < 0 || b < 0) return null;
  return _myersCenters32[math.max(a, b)][math.min(a, b)] / 32;
}

enum BoxLayoutConduitType { emt, grc, pvc }

enum FittingType { lock, hub, bush } // The three fitting types

enum WorkflowStep {
  typeSelect,
  strutSelect,
  boxWidth,
  pipeCount,
  pipeSizes,
  spacing,
  done
}

class _BoxLayoutModeWidget extends StatefulWidget {
  final double? preCalculatedCenterToCenter;
  final List<ConduitData>? prePopulatedConduits;
  final List<double>? preCalculatedCenterMarks;
  final double? prePopulatedStrutDepth;

  const _BoxLayoutModeWidget({
    super.key,
    this.preCalculatedCenterToCenter,
    this.prePopulatedConduits,
    this.preCalculatedCenterMarks,
    this.prePopulatedStrutDepth,
  });

  @override
  State<_BoxLayoutModeWidget> createState() => _BoxLayoutModeState();
}

class _BoxLayoutModeState extends State<_BoxLayoutModeWidget>
    with TickerProviderStateMixin {
  // ===== Workflow =====
  WorkflowStep _step = WorkflowStep.typeSelect;
  bool _hasCompletedOnce = false; // "Memory" for smart-edit logic
  bool _isBoxFirstWorkflow = false;

  // ===== Inputs =====
  BoxLayoutConduitType _type = BoxLayoutConduitType.emt;
  FittingType _fitting = FittingType.lock; // Legacy history metadata only.
  double _strutDepthIn = .875;
  final List<double> _strutPieces = [];
  int get _strutCount => _strutPieces.length;
  set _strutCount(int count) {
    while (_strutPieces.length > count) {
      _strutPieces.removeLast();
    }
    while (_strutPieces.length < count) {
      _strutPieces.add(_strutDepthIn);
    }
  }

  double _boxDepthIn =
      0; // Zero means preview depth is automatic, not a physical box dimension.
  int _expandedPipeIndex = 0;
  _BoxDepthReference _depthReference = _BoxDepthReference.boxBack;
  bool get _depthFromStrut => _depthReference == _BoxDepthReference.strutFace;
  set _depthFromStrut(bool value) => _depthReference =
      value ? _BoxDepthReference.strutFace : _BoxDepthReference.boxBack;
  double _wallToBoxBackIn = 0;
  double _rowStartIn = 0;
  int _activeRowIndex = 0, _nextRowId = 2;
  final List<_BoxLayoutRow> _rows = [_BoxLayoutRow(id: 1)];
  int get _selectedStrutCount =>
      _strutPieces.where((d) => d == _strutDepthIn).length;
  void _removeSelectedStrut() {
    final index = _strutPieces.lastIndexOf(_strutDepthIn);
    if (index >= 0) _strutPieces.removeAt(index);
  }

  double? _centerPitchIn;
  bool _spacingEntryCenters = false;
  bool _spacingEntryCleared = false;
  String? _spacingEntryError;
  String get _spacingEntryValue => _currentInput.trim().isNotEmpty
      ? _currentInput.trim()
      : _spacingEntryCleared
          ? ''
          : _spacingEntryCenters
              ? (_centerPitchIn != null
                  ? _formatToSixteenth(_centerPitchIn!)
                  : '')
              : _space;
  bool _useOffset = false;
  double _offsetHeightIn = 0;
  double get _supportProjection =>
      _useOffset ? _offsetHeightIn : _strut.projectionIn;
  BoxLayoutStrut get _strut => BoxLayoutStrut(
      depthIn:
          _strutPieces.isEmpty ? .875 : _strutPieces.fold(0.0, (a, b) => a + b),
      count: _strutPieces.isEmpty ? 0 : 1);
  List<String> _pipes = [];
  String _space = "";
  String _boxWidth = "";
  String? _mrBadge;

  // ===== Memory Recall History =====
  final List<_BoxLayoutHistoryItem> _calcHistory = [];
  int _historyIndex = -1;

  void _storeActiveRow() {
    final old = _rows[_activeRowIndex];
    _rows[_activeRowIndex] = _BoxLayoutRow(
        id: old.id,
        pipes: List.of(_pipes),
        space: _space,
        type: _type,
        strutDepth: _strutDepthIn,
        strutCount: _strutCount,
        pieces: List.of(_strutPieces),
        startIn: _rowStartIn,
        marks: _importedMarks == null ? null : List.of(_importedMarks!),
        customCenters: _customCenters,
        useOffset: _useOffset,
        offsetHeight: _offsetHeightIn,
        centerPitch: _centerPitchIn);
  }

  void _loadRow(int index) {
    final row = _rows[index];
    _activeRowIndex = index;
    _pipes = List.of(row.pipes);
    _space = row.space;
    _type = row.type;
    _strutDepthIn = row.strutDepth;
    _strutPieces
      ..clear()
      ..addAll(row.pieces);
    _rowStartIn = row.startIn;
    _customCenters = row.customCenters;
    _useOffset = row.useOffset;
    _offsetHeightIn = row.offsetHeight;
    _centerPitchIn = row.centerPitch;
    _importedMarks = row.marks == null ? null : List.of(row.marks!);
    _expandedPipeIndex = 0;
    _activePipeIndex = -1;
    _currentInput = '';
    _step = WorkflowStep.done;
    _spacingConfirmed = _space.isNotEmpty;
  }

  void _selectRow(int index) {
    _storeActiveRow();
    _loadRow(index);
  }

  _MeasuredBoxRow _measureRow(_BoxLayoutRow row, double width) {
    final map = row.type == BoxLayoutConduitType.emt ? _emtOD : _grcOD;
    final ods = row.pipes.map((p) {
      final trade = _parseInches(p);
      return trade > 0 ? (map[trade] ?? trade) : 0.0;
    }).toList();
    if (ods.isEmpty) return _MeasuredBoxRow(row, ods, [], 0);
    final centers = <double>[];
    if (row.marks?.length == ods.length) {
      centers.addAll(row.marks!);
    } else {
      centers.add(ods.first / 2);
      for (var i = 1; i < ods.length; i++) {
        centers.add(centers.last +
            (row.centerPitch ??
                (ods[i - 1] / 2 + _parseInches(row.space) + ods[i] / 2)));
      }
    }
    final left = List.generate(ods.length, (i) => centers[i] - ods[i] / 2)
        .reduce(math.min);
    final right = List.generate(ods.length, (i) => centers[i] + ods[i] / 2)
        .reduce(math.max);
    final span = right - left;
    if (width > 0 && !(row.customCenters && row.marks?.length == ods.length)) {
      final shift = (width - span) / 2 - left;
      for (var i = 0; i < centers.length; i++) {
        centers[i] += shift;
      }
    }
    return _MeasuredBoxRow(row, ods, centers, span);
  }

  List<_MeasuredBoxRow> get _measuredRows =>
      _rows.map((r) => _measureRow(r, _parseInches(_boxWidth))).toList();

  void _resizeExpandedBoxWidth(double value) {
    final formatted = _formatToSixteenth(value);
    final width = _parseInches(formatted);
    final oldWidth = _parseInches(_boxWidth);
    if ((width - oldWidth).abs() < 1e-9) return;
    _storeActiveRow();
    for (final row in _rows) {
      // Automatic rows already center themselves when measured at the new width.
      if (!row.customCenters || row.marks?.length != row.pipes.length) continue;
      final measured = _measureRow(row, oldWidth);
      row.marks = centerBoxConduits(measured.centers, measured.ods, width);
    }
    final marks = _rows[_activeRowIndex].marks;
    _importedMarks = marks == null ? null : List.of(marks);
    _boxWidth = formatted;
  }

  void _addRow() {
    _storeActiveRow();
    final front = _measuredRows.map((r) => r.front).reduce(math.max);
    final row = _rows[_activeRowIndex].copy(id: _nextRowId++);
    row.startIn =
        front + 1; // Explicit 1-inch default gap before the next support.
    row.marks = null;
    row.customCenters = false;
    _rows.add(row);
    _loadRow(_rows.length - 1);
  }

  String? _allRowsWarning(List<_MeasuredBoxRow> rows, double width) {
    for (final r in rows) {
      if (!r.complete) return 'Row ${r.row.id} needs valid conduit sizes';
      if (r.span > width ||
          List.generate(
              r.ods.length,
              (i) =>
                  r.centers[i] - r.ods[i] / 2 < 0 ||
                  r.centers[i] + r.ods[i] / 2 > width).any((v) => v))
        return 'Row ${r.row.id} exceeds the entered box width';
      if (_boxDepthIn > 0 && r.front > _boxDepthIn)
        return 'Conduits extend beyond the entered box depth';
    }
    for (final r in rows) {
      for (var i = 0; i < r.ods.length; i++) {
        for (var j = i + 1; j < r.ods.length; j++) {
          final dx = r.centers[j] - r.centers[i];
          final dy = (r.ods[j] - r.ods[i]) / 2;
          final gap = math.sqrt(dx * dx + dy * dy) - (r.ods[i] + r.ods[j]) / 2;
          if (gap < -.0001) return 'Conduits overlap in row ${r.row.id}';
        }
      }
    }
    for (var a = 0; a < rows.length; a++) {
      for (var b = a + 1; b < rows.length; b++) {
        final ra = rows[a], rb = rows[b];
        for (var i = 0; i < ra.ods.length; i++) {
          for (var j = 0; j < rb.ods.length; j++) {
            final dx = ra.centers[i] - rb.centers[j];
            final dy = (ra.face + ra.ods[i] / 2) - (rb.face + rb.ods[j] / 2);
            final gap =
                math.sqrt(dx * dx + dy * dy) - (ra.ods[i] + rb.ods[j]) / 2;
            if (gap < -.0001)
              return 'Conduits overlap between rows ${ra.row.id} and ${rb.row.id}';
          }
        }
        final first = ra.row.startIn <= rb.row.startIn ? ra : rb;
        final next = identical(first, ra) ? rb : ra;
        if (next.row.startIn < first.front - .0001 &&
            !next.row.useOffset &&
            next.row.strutCount > 0)
          return 'Row ${next.row.id} support intrudes into row ${first.row.id} clearance';
      }
    }
    final close = _closeGapIssue(rows);
    if (close == null) return null;
    final where = close.rowA == close.rowB
        ? 'Row ${rows[close.rowA].row.id}'
        : 'Rows ${rows[close.rowA].row.id} and ${rows[close.rowB].row.id}';
    return '$where: pipes are closer than the suggested 1″ gap. Increase the gap or keep your layout.';
  }

  // Optional layout preference, separate from any fitting-family reference.
  ({int rowA, int rowB, int pipeA, int pipeB, double required})? _closeGapIssue(
      List<_MeasuredBoxRow> rows) {
    for (var a = 0; a < rows.length; a++) {
      for (var b = a; b < rows.length; b++) {
        for (var i = 0; i < rows[a].ods.length; i++) {
          for (var j = a == b ? i + 1 : 0; j < rows[b].ods.length; j++) {
            final dx = rows[a].centers[i] - rows[b].centers[j];
            final dy = rows[a].face +
                rows[a].ods[i] / 2 -
                rows[b].face -
                rows[b].ods[j] / 2;
            final required = (rows[a].ods[i] + rows[b].ods[j]) / 2 + 1;
            if (math.sqrt(dx * dx + dy * dy) < required - .0001) {
              return (rowA: a, rowB: b, pipeA: i, pipeB: j, required: required);
            }
          }
        }
      }
    }
    return null;
  }

  ({int rowA, int rowB, int pipeA, int pipeB, double required})? _myersIssue(
      List<_MeasuredBoxRow> rows) {
    final pipes = <({int row, int pipe, double trade, double x, double y})>[];
    for (var r = 0; r < rows.length; r++) {
      final row = rows[r];
      // This manufacturer reference is for threaded rigid/IMC hubs, not EMT fittings.
      if (row.row.type != BoxLayoutConduitType.grc) continue;
      for (var i = 0; i < row.ods.length; i++) {
        pipes.add((
          row: r,
          pipe: i,
          trade: _parseInches(row.row.pipes[i]),
          x: row.centers[i],
          y: row.face + row.ods[i] / 2
        ));
      }
    }
    for (var i = 0; i < pipes.length; i++) {
      for (var j = i + 1; j < pipes.length; j++) {
        final a = pipes[i], b = pipes[j];
        final required = myersHubSpacingIn(a.trade, b.trade);
        if (required == null) continue;
        final distance =
            math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2));
        if (distance + 1e-8 < required) {
          return (
            rowA: a.row,
            rowB: b.row,
            pipeA: a.pipe,
            pipeB: b.pipe,
            required: required
          );
        }
      }
    }
    return null;
  }

  String? _fittingAdvisory(List<_MeasuredBoxRow> rows) {
    final issue = _myersIssue(rows);
    if (issue == null) return null;
    final where = issue.rowA == issue.rowB
        ? 'Row ${rows[issue.rowA].row.id}, pipes ${issue.pipeA + 1} and ${issue.pipeB + 1}'
        : 'Rows ${rows[issue.rowA].row.id} and ${rows[issue.rowB].row.id}';
    return 'Myers reference: $where need ${_formatToSixteenth(issue.required)}″ centers. Increase spacing. Grounding bushings may need more space.';
  }

  bool _liveBoxDrag = false;
  bool _restoringSnapshot = false;
  Map<String, dynamic> _viewState = {};
  final List<_BoxLayoutHistoryItem> _undoStack = [];
  static const _memoryKey = 'box_layout_memory_v1';
  late final Future<void> _memoryReady;
  Future<void> _memoryWrites = Future.value();
  String? _memoryError;
  _BoxLayoutHistoryItem _captureLayout() {
    _storeActiveRow();
    return _BoxLayoutHistoryItem(
        pipes: List.of(_pipes),
        space: _space,
        boxWidth: _boxWidth,
        type: _type,
        fitting: _fitting,
        strutDepthIn: _strutDepthIn,
        strutCount: _strutCount,
        boxDepthIn: _boxDepthIn,
        wallOffsetIn: _wallToBoxBackIn,
        rows: _rows.map((r) => r.copy()).toList(),
        activeRow: _activeRowIndex,
        view: Map<String, dynamic>.from(jsonDecode(jsonEncode({
          ..._viewState,
          'mainCenterToCenter': _centerToCenterMode,
          'mainTipsExpanded': _mainTipsExpanded
        })) as Map));
  }

  void _restoreLayout(_BoxLayoutHistoryItem item) {
    _restoringSnapshot = true;
    _boxWidth = item.boxWidth;
    _boxDepthIn = item.boxDepthIn;
    _wallToBoxBackIn = item.wallOffsetIn;
    _fitting = item.fitting;
    _rows
      ..clear()
      ..addAll(item.rows!.map((r) => r.copy()));
    _nextRowId = _rows.map((r) => r.id).reduce(math.max) + 1;
    _loadRow(item.activeRow.clamp(0, _rows.length - 1));
    _viewState = Map.of(item.view);
    _centerToCenterMode = (_viewState['mainCenterToCenter'] as bool?) ?? false;
    _mainTipsExpanded = false;
    _expandedPipeIndex =
        ((_viewState['pipe'] as int?) ?? 0).clamp(0, _pipes.length - 1);
    _depthReference = _BoxDepthReference
        .values[((_viewState['reference'] as int?) ?? 0).clamp(0, 2)];
    _spacingConfirmed = true;
    _boxWidthConfirmed = true;
    _hasCompletedOnce = true;
    _step = WorkflowStep.done;
    _tipsTopic = null;
    _recomputeLayout();
    _restoringSnapshot = false;
  }

  Future<void> _readMemory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_memoryKey);
      if (raw == null) return;
      final decoded = jsonDecode(raw) as Map;
      final items = <_BoxLayoutHistoryItem>[];
      for (final j in (decoded['layouts'] as List).take(5)) {
        try {
          items.add(_BoxLayoutHistoryItem.fromJson(
              Map<String, dynamic>.from(j as Map)));
        } catch (_) {
          /* Skip a damaged record, retaining other saved layouts. */
        }
      }
      if (!mounted) return;
      setState(() {
        final current = _calcHistory.map((r) => jsonEncode(r.toJson())).toSet();
        _calcHistory.addAll(
            items.where((r) => !current.contains(jsonEncode(r.toJson()))));
        if (_calcHistory.length > 5)
          _calcHistory.removeRange(5, _calcHistory.length);
      });
    } catch (_) {
      _memoryError = 'Could not read saved box memory.';
    }
  }

  void _persistMemory() {
    _memoryWrites = _memoryWrites.then((_) async {
      await _memoryReady;
      try {
        final prefs = await SharedPreferences.getInstance();
        final ok = await prefs.setString(
            _memoryKey,
            jsonEncode({
              'version': 1,
              'layouts': _calcHistory.map((r) => r.toJson()).toList()
            }));
        if (!ok) throw StateError('Save failed');
        _memoryError = null;
      } catch (_) {
        _memoryError = 'Could not save box memory on this phone.';
        if (mounted)
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(_memoryError!)));
      }
    });
  }

  void _saveCurrentToHistory() {
    if (_restoringSnapshot ||
        _liveBoxDrag ||
        !_hasCompletedOnce ||
        _pipes.isEmpty ||
        _pipes.contains('--') ||
        _parseInches(_boxWidth) <= 0) return;
    final item = _captureLayout();
    if (_calcHistory.isNotEmpty &&
        jsonEncode(_calcHistory.first.toJson()) == jsonEncode(item.toJson()))
      return;
    _calcHistory.insert(0, item);
    if (_calcHistory.length > 5) _calcHistory.removeLast();
    _persistMemory();
  }

  Future<void> _finishBox({bool startNew = false}) async {
    await _memoryReady;
    if (!mounted) return;
    _saveCurrentToHistory();
    // Retry a failed disk write before offering a fresh box.
    if (_memoryError != null) _persistMemory();
    await _memoryWrites;
    if (!mounted || _memoryError != null || _calcHistory.isEmpty) return;
    if (startNew) clearAll();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          backgroundColor: const Color(0xFF173C2E),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          content: Text(
              startNew
                  ? 'Box saved to MR 1. Tap MR to reopen it and keep editing.'
                  : 'Saved to MR 1, including all rows. Tap MR to reopen.',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  height: 1.35)),
          duration: const Duration(seconds: 10)));
  }

  Future<void> _handleMRPress() async {
    await _memoryReady;
    if (!mounted) return;
    if (_memoryError != null)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_memoryError!)));
    if (_calcHistory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No box layouts saved in MR history yet."),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() {
      _historyIndex = (_historyIndex + 1) % _calcHistory.length;
      final item = _calcHistory[_historyIndex];

      _restoreLayout(item);
      _undoStack.clear();
      _mrBadge = 'MR ${_historyIndex + 1}';
      _scrollToPipeOne();
    });
  }

  bool _customCenters = false;
  List<double>? _importedMarks; // ADDED
  int _activePipeIndex = -1;
  String _currentInput = "";

  // View toggle (only after spacing confirmed)
  bool _centerToCenterMode = false;
  bool _spacingConfirmed = false;
  bool _boxWidthConfirmed = false; // For ruler visibility

  // Computed outputs
  final List<double> _centerMarksIn = [];
  final List<double> _effectiveODs = [];
  final List<double> _pipeODs = [];
  final List<double> _boxBackDepthsIn = [];
  String? _fitWarning;
  String? _spacingWarning;
  String? _autoSpacingWarning;
  bool _errorAcknowledged = false;

  // ===== Pulse animation for Total box =====
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;

  // ===== Visual constants =====
  static const double kOuterPad = 8;
  static const double kInnerPad = 6;
  static const double kGridSpacing = 6;
  static const double kRadius = 6;
  static const double kButtonH = 48;
  static const double kCircleSize = 46;
  static const int kVisibleSlots = 6;

  static const List<String> _fractions = <String>[
    '1/16',
    '1/8',
    '3/16',
    '1/4',
    '5/16',
    '3/8',
    '7/16',
    '1/2',
    '9/16',
    '5/8',
    '11/16',
    '3/4',
    '13/16',
    '7/8',
    '15/16'
  ];

  // ===== OD tables (inches) =====
  static final Map<double, double> _emtOD = {
    0.5: 0.706,
    0.75: 0.922,
    1.0: 1.163,
    1.25: 1.510,
    1.5: 1.740,
    2.0: 2.197,
    2.5: 2.875,
    3.0: 3.500,
    3.5: 4.000,
    4.0: 4.500,
  };
  static final Map<double, double> _grcOD = {
    0.5: 0.840,
    0.75: 1.050,
    1.0: 1.315,
    1.25: 1.660,
    1.5: 1.900,
    2.0: 2.375,
    2.5: 2.875,
    3.0: 3.500,
    3.5: 4.000,
    4.0: 4.500,
  };

  // ===== Legacy fitting-envelope references (inches), advisory screening only.
  // Not tied to a verified manufacturer/model; never imply an installation fits. =====
  static final Map<double, double> _locknutOD = {
    0.5: 1.09,
    0.75: 1.30,
    1.0: 1.64,
    1.25: 2.08,
    1.5: 2.36,
    2.0: 2.88,
    2.5: 3.63,
    3.0: 4.25,
    3.5: 4.78,
    4.0: 5.34,
  };
  static final Map<double, double> _bushingOD = {
    0.5: 1.13,
    0.75: 1.38,
    1.0: 1.73,
    1.25: 2.17,
    1.5: 2.44,
    2.0: 2.97,
    2.5: 3.75,
    3.0: 4.38,
    3.5: 4.91,
    4.0: 5.47,
  };
  static final Map<double, double> _hubOD = {
    // Myers Hub style
    0.5: 1.44, 0.75: 1.69, 1.0: 2.06, 1.25: 2.56, 1.5: 2.88,
    2.0: 3.38, 2.5: 4.25, 3.0: 5.00, 3.5: 5.56, 4.0: 6.19,
  };

  late final ScrollController _pipeScrollController;

  void _scrollToActivePipe() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_pipeScrollController.hasClients ||
          _pipes.isEmpty ||
          _activePipeIndex < 0) return;
      const double slotW = 68.0;
      final double targetOffset = (_activePipeIndex * slotW) - 68.0;
      final double clampedOffset = targetOffset.clamp(
          0.0, _pipeScrollController.position.maxScrollExtent);
      _pipeScrollController.animateTo(
        clampedOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  void _scrollToPipeOne() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_pipeScrollController.hasClients) return;
      _pipeScrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _memoryReady = _readMemory();
    _pipeScrollController = ScrollController();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _pulseAnim = CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut);

    if (widget.prePopulatedConduits != null &&
        widget.prePopulatedConduits!.isNotEmpty) {
      final strutDepth = widget.prePopulatedStrutDepth;
      if (strutDepth != null && strutDepth.isFinite && strutDepth > 0) {
        _strutDepthIn = strutDepth;
        _strutPieces.add(strutDepth);
      }
      _pipes = widget.prePopulatedConduits!.map((c) => c.size).toList();
      _type = widget.prePopulatedConduits!.first.conduitType;

      _importedMarks = widget.preCalculatedCenterMarks != null
          ? List<double>.from(widget.preCalculatedCenterMarks!)
          : null;

      // Handle spacing calculation from imported marks
      if (_importedMarks != null && _importedMarks!.length > 1) {
        final double p1Size = _parseInches(_pipes[0]);
        final double p2Size = _parseInches(_pipes[1]);
        final od1 = (_type == BoxLayoutConduitType.emt
                ? _emtOD[p1Size]
                : _grcOD[p1Size]) ??
            0.0;
        final od2 = (_type == BoxLayoutConduitType.emt
                ? _emtOD[p2Size]
                : _grcOD[p2Size]) ??
            0.0;

        final double spaceBetween =
            (_importedMarks![1] - _importedMarks![0]) - (od1 / 2 + od2 / 2);
        _space = _formatToSixteenth(math.max(0.0, spaceBetween));
        _spacingConfirmed = true;
      } else if (widget.preCalculatedCenterToCenter != null &&
          widget.preCalculatedCenterToCenter! > 0) {
        // Fallback to single C2C value
        final double p1Size = _parseInches(_pipes[0]);
        final double p2Size =
            _pipes.length > 1 ? _parseInches(_pipes[1]) : p1Size;
        final od1 = (_type == BoxLayoutConduitType.emt
                ? _emtOD[p1Size]
                : _grcOD[p1Size]) ??
            0.0;
        final od2 = (_type == BoxLayoutConduitType.emt
                ? _emtOD[p2Size]
                : _grcOD[p2Size]) ??
            0.0;

        final spaceBetween =
            widget.preCalculatedCenterToCenter! - (od1 / 2 + od2 / 2);
        _space = _formatToSixteenth(math.max(0.0, spaceBetween));
        _spacingConfirmed = true;
      }

      // If we have conduits, go straight to box width input
      _step = WorkflowStep.boxWidth;
      _boxWidthConfirmed = false; // Ensure top row is hidden initially
      _recomputeLayout();
    } else if (widget.preCalculatedCenterToCenter != null) {
      // Convert the center-to-center to space between
      // This is an approximation, assuming two identical pipes for now.
      // A more robust solution would need the pipe sizes.
      // For now, let's assume the user can adjust if needed.
      _space = _formatToSixteenth(widget.preCalculatedCenterToCenter!);
      _spacingConfirmed = true;
      _step = WorkflowStep.pipeCount;
    }
  }

  @override
  void dispose() {
    _pipeScrollController.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  // =====================================================
  // LAYOUT STATE HELPERS
  // =====================================================

  double _totalUsedIn() {
    if (_pipes.isEmpty || _centerMarksIn.isEmpty || _pipeODs.isEmpty) {
      return 0;
    }

    final lastCenter = _centerMarksIn.last;
    final lastPipeOD = _pipeODs.last;
    final rackEnd = lastCenter + lastPipeOD / 2;

    final firstCenter = _centerMarksIn.first;
    final firstPipeOD = _pipeODs.first;
    final rackStart = firstCenter - firstPipeOD / 2;

    return rackEnd - rackStart;
  }

  String get _totalSpaceText {
    if (_pipes.isEmpty) {
      return "";
    }
    final total = _totalUsedIn();
    return _formatToSixteenth(total);
  }

  double _clearanceIn() {
    final liveW = _parseInches(_currentInput);
    final savedW = _parseInches(_boxWidth);
    final boxW = (_step == WorkflowStep.boxWidth && liveW > 0) ? liveW : savedW;
    if (boxW <= 0) {
      return double.infinity;
    }
    final total = _totalUsedIn();
    return boxW - total;
  }

  bool get isError =>
      _fitWarning != null && _fitWarning!.contains("does not fit");
  bool get hasWarning =>
      (_fitWarning != null && !_fitWarning!.contains("does not fit")) ||
      _spacingWarning != null ||
      _autoSpacingWarning != null;

  bool get isSuccess {
    if (_step != WorkflowStep.done) {
      return false;
    }
    if (isError) {
      return false;
    }
    if (!_spacingConfirmed) {
      return false;
    }
    if (_parseInches(_boxWidth) <= 0) {
      return false;
    }
    if (_parseInches(_space) < 0) {
      return false;
    }
    if (_pipes.isEmpty || _pipes.contains("--")) {
      return false;
    }
    if (_centerMarksIn.length != _pipes.length) {
      return false;
    }
    final clearance = _clearanceIn();
    if (!clearance.isFinite || clearance < 1.0) {
      return false;
    }
    return true;
  }

  bool get isNeutral => !isError && !isSuccess && !hasWarning;

  Color _totalBaseColor() {
    if (isSuccess) {
      return const Color(0xFF3AAE75);
    }
    if (isError) {
      return const Color(0xFFE24E47);
    }
    if (hasWarning) {
      return const Color(0xFFE0A72E);
    }

    final clearance = _clearanceIn();
    if (!clearance.isFinite) {
      return Colors.black;
    }
    if (clearance < 0) {
      return const Color(0xFFE24E47);
    }
    if (clearance < 1.0) {
      return const Color(0xFFE0A72E);
    }
    return Colors.black;
  }

  bool get _isDanger {
    final c = _totalBaseColor();
    return c == const Color(0xFFE24E47) || c == const Color(0xFFFFC04D);
  }

  // =====================================================
  // DISPLAY BAR (derived from workflow + state)
  // =====================================================

  bool get isEditing {
    if (_currentInput.trim().isNotEmpty) {
      return true;
    }
    switch (_step) {
      case WorkflowStep.boxWidth:
        return _boxWidth.trim().isNotEmpty;
      case WorkflowStep.pipeCount:
        return _pipes.isNotEmpty;
      case WorkflowStep.pipeSizes:
        return _activePipeIndex >= 0 &&
            _activePipeIndex < _pipes.length &&
            _pipes[_activePipeIndex].trim().isNotEmpty &&
            _pipes[_activePipeIndex] != "--";
      case WorkflowStep.spacing:
        return _spacingEntryValue.isNotEmpty;
      default:
        return false;
    }
  }

  bool get _showErrorBanner => (isError || hasWarning) && !_errorAcknowledged;
  bool get _showBoxWidthRuler =>
      isSuccess && _parseInches(_boxWidth) > 0;

  String get _displayTop {
    if (_showErrorBanner) {
      if (hasWarning) {
        return _spacingWarning ?? _fitWarning ?? "Review clearance";
      }
      return _fitWarning ?? _spacingWarning ?? "An unknown error occurred.";
    }
    if (isSuccess) {
      final rackStart = _centerMarksIn.isEmpty
          ? 0.0
          : _centerMarksIn.first - (_pipeODs.first / 2);
      final rackEnd = _centerMarksIn.isEmpty
          ? 0.0
          : _centerMarksIn.last + (_pipeODs.last / 2);
      final totalPipeWidth = rackEnd - rackStart;
      final userSpaceW = _space.trim().isNotEmpty ? '$_space"' : '0"';
      return 'Edge-to-Edge: ${_formatToSixteenth(totalPipeWidth)}"  (Pipes + $userSpaceW Spacing)';
    }
    if (!isSuccess) {
      if (_step == WorkflowStep.boxWidth && _boxWidth.isEmpty) {
        return 'Enter total box width';
      }

      if (_boxWidth.isEmpty &&
          _step == WorkflowStep.boxWidth &&
          _autoSpacingWarning != null) {
        return _autoSpacingWarning!;
      }

      switch (_step) {
        case WorkflowStep.typeSelect:
          return _isBoxFirstWorkflow
              ? 'Box width set. Choose EMT or RMC.'
              : 'Choose conduit type or enter Box width first.';
        case WorkflowStep.strutSelect:
          return "Select strut depth and stack count";
        case WorkflowStep.boxWidth:
          return 'Enter total box width';
        case WorkflowStep.pipeCount:
          return "Enter number of pipes";
        case WorkflowStep.pipeSizes:
          return "Match size to highlighted pipe";
        case WorkflowStep.spacing:
          return _spacingEntryCenters
              ? 'Enter center-to-center spacing'
              : 'Enter clear space between pipes';
        case WorkflowStep.done:
          return "Enter total box width\n(tap ✓)";
      }
    }
    return "Top row = left edge ➜ pipe centers.\nTap Space for center-to-center.";
  }

  String get _displayBottom {
    if (isSuccess) {
      final badge = _mrBadge ?? "MR 1";
      return 'Saved in Memory Recall ($badge)\nTO THE RACK transfers the selected row only';
    }
    if (_showErrorBanner) {
      if (hasWarning) {
        final live = _currentInput.trim();
        if (live.isNotEmpty) {
          return 'New Box Size: $live"  (tap ✓)';
        }
        return "Increase box size, or tap ✓ to proceed";
      }
      return "";
    }
    final live = _currentInput.trim();
    switch (_step) {
        case WorkflowStep.typeSelect:
          return _isBoxFirstWorkflow ? '' : '(tap ✓)';
      case WorkflowStep.strutSelect:
        return "(tap ✓)";
      case WorkflowStep.boxWidth:
        final value = live.isNotEmpty ? live : _boxWidth;
        return value.isNotEmpty ? '$value"' : '';
      case WorkflowStep.pipeCount:
        final value = live.isNotEmpty
            ? live
            : (_pipes.isNotEmpty ? _pipes.length.toString() : "");
        return value.isNotEmpty ? '$value pipes  (tap ✓)' : '(tap ✓)';
      case WorkflowStep.pipeSizes:
        return "(tap ✓ to confirm)";
      case WorkflowStep.spacing:
        final value = _spacingEntryValue;
        return value.isNotEmpty ? '$value"  (tap ✓)' : '(tap ✓)';
      case WorkflowStep.done:
        return "";
    }
  }

  bool get _canConfirm {
    switch (_step) {
      case WorkflowStep.typeSelect:
        return true;
      case WorkflowStep.strutSelect:
        return true;
      case WorkflowStep.boxWidth:
        return _parseInches(
                _currentInput.trim().isEmpty ? _boxWidth : _currentInput) >
            0;
      case WorkflowStep.pipeCount:
        final c = int.tryParse(_currentInput.trim());
        return c != null && c > 0;
      case WorkflowStep.pipeSizes:
        return _pipes.isNotEmpty && !_pipes.contains('--');
      case WorkflowStep.spacing:
        return _spacingEntryValue.isNotEmpty &&
            (_spacingEntryCenters
                ? _parseInches(_spacingEntryValue) > 0
                : _parseInches(_spacingEntryValue) >= 0);
      case WorkflowStep.done:
        return false;
    }
  }

  // =====================================================
  // TOP BAR BUTTON
  // =====================================================

  bool get _typeActive => !_showErrorBanner && _step == WorkflowStep.typeSelect;
  bool get _choosingBoxFirstConduit =>
      _isBoxFirstWorkflow && _step == WorkflowStep.typeSelect;

  bool get _strutActive =>
      !_showErrorBanner && _step == WorkflowStep.strutSelect;

  bool get _boxActive => _step == WorkflowStep.boxWidth;

  bool get _countActive => !_showErrorBanner && _step == WorkflowStep.pipeCount;

  bool get _pipeActive => !_showErrorBanner && _step == WorkflowStep.pipeSizes;

  bool get _spaceActive =>
      !_showErrorBanner && _step == WorkflowStep.spacing && !_spacingConfirmed;

  void _showStrutOptions() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width - 16,
          maxHeight: MediaQuery.sizeOf(context).height * .86),
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(builder: (context, refresh) {
        void change(VoidCallback update) {
          setState(() {
            update();
            _recomputeLayout();
          });
          refresh(() {});
        }

        final style = OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 48),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            side: const BorderSide(color: Color(0xFF9E9E9E), width: 1.4));
        return SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 8),
            child: Material(
                key: const ValueKey('box-strut-sheet-frame'),
                color: const Color(0xFF19191D),
                shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(16)),
                    side: BorderSide(color: Color(0xFF9E9E9E), width: 1.4)),
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    for (final offset in [false, true])
                      Expanded(
                          child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: OutlinedButton(
                                  key: ValueKey(offset
                                      ? 'box-support-offset'
                                      : 'box-support-strut'),
                                  style: style.copyWith(
                                      side: WidgetStatePropertyAll(BorderSide(
                                          color: _useOffset == offset
                                              ? Colors.redAccent
                                              : const Color(0xFF9E9E9E),
                                          width: 1.4)),
                                      backgroundColor: WidgetStatePropertyAll(
                                          _useOffset == offset
                                              ? const Color(0xFF642A2A)
                                              : const Color(0xFF29292D))),
                                  onPressed: () =>
                                      change(() => _useOffset = offset),
                                  child: Text(offset ? 'Offset' : 'Strut',
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold)))))
                  ]),
                  const SizedBox(height: 8),
                  Text(
                      _useOffset
                          ? 'Enter the offset height. Measure from the back of the box.'
                          : 'Choose a strut size, then use + or \u2212.',
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 15)),
                  if (_useOffset) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                            key: const ValueKey('box-offset-height'),
                            style: style,
                            onPressed: () async {
                              final n = await _expandedNumber(
                                  _rowStartIn == 0
                                      ? 'Offset height from box back'
                                      : 'Offset height above row start',
                                  _offsetHeightIn,
                                  allowZero: true,
                                  quarterTurns: 0);
                              if (n != null && mounted)
                                change(() => _offsetHeightIn = n);
                            },
                            child: Text(
                                'Offset height ${_formatToSixteenth(_offsetHeightIn)}\u2033',
                                style: const TextStyle(
                                    color: Colors.greenAccent, fontSize: 21)))),
                  ] else ...[
                    const SizedBox(height: 12),
                    Row(children: [
                      for (final depth in [.875, 1.625]) ...[
                        if (depth == 1.625) const SizedBox(width: 8),
                        Expanded(
                            child: OutlinedButton(
                                key: ValueKey('box-strut-depth-$depth'),
                                style: style.copyWith(
                                    side: WidgetStatePropertyAll(BorderSide(
                                        color: _strutDepthIn == depth
                                            ? Colors.redAccent
                                            : const Color(0xFF9E9E9E),
                                        width: 1.4)),
                                    backgroundColor: WidgetStatePropertyAll(
                                        _strutDepthIn == depth
                                            ? const Color(0xFF642A2A)
                                            : const Color(0xFF29292D))),
                                onPressed: () => change(() {
                                      _strutDepthIn = depth;
                                    }),
                                child: Text(depth == .875 ? '7/8″' : '1 5/8″',
                                    style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.bold)))),
                      ]
                    ]),
                    const SizedBox(height: 12),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      OutlinedButton(
                          key: const ValueKey('box-strut-minus'),
                          style: style,
                          onPressed: _selectedStrutCount == 0
                              ? null
                              : () => change(_removeSelectedStrut),
                          child: const Icon(Icons.remove)),
                      Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text('$_selectedStrutCount',
                              key: const ValueKey('box-strut-count'),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 25,
                                  fontWeight: FontWeight.bold))),
                      OutlinedButton(
                          key: const ValueKey('box-strut-plus'),
                          style: style,
                          onPressed: () =>
                              change(() => _strutPieces.add(_strutDepthIn)),
                          child: const Icon(Icons.add)),
                    ]),
                    const SizedBox(height: 10),
                    Text(
                        _strutPieces
                            .map((d) => '${_formatToSixteenth(d)}\u2033')
                            .join(' + '),
                        style: const TextStyle(color: Colors.white70)),
                    Text(
                        _strutCount == 0
                            ? 'No strut · 0″ projection'
                            : 'Total projection: ${_formatToSixteenth(_strut.projectionIn)}″',
                        key: const ValueKey('box-strut-projection'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.greenAccent,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                  ],
                  const SizedBox(height: 8),
                  const Text(
                      'The app automatically calculates each pipe center.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 14)),
                  const SizedBox(height: 14),
                  SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                          key: const ValueKey('box-strut-done'),
                          style: style,
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            if (_step == WorkflowStep.strutSelect)
                              _commitInput();
                          },
                          child: const Text('DONE',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)))),
                ]))));
      }),
    );
  }

  Widget _buildModeTopBar() {
    Widget buildBtn({
      required Widget child,
      VoidCallback? onTap,
      VoidCallback? onLongPress,
      bool active = false,
    }) {
      return Expanded(
        child: Container(
          height: kButtonH,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: active
                  ? [const Color(0xFFE24E47), const Color(0xFFD43D37)]
                  : [const Color(0xFF4E4E52), const Color(0xFF2C2C30)],
            ),
            borderRadius: BorderRadius.circular(kRadius),
            border: Border.all(color: const Color(0xFF9E9E9E), width: 1.1),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(255, 255, 255, 0.1),
                offset: Offset(-1, -1),
                blurRadius: 1,
              ),
              BoxShadow(
                color: Color.fromRGBO(0, 0, 0, 0.5),
                offset: Offset(1, 1),
                blurRadius: 2,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(kRadius),
              onTap: onTap,
              onLongPress: onLongPress,
              child: Center(child: child),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kOuterPad),
      child: Container(
        padding: const EdgeInsets.all(kInnerPad),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(kRadius),
          border: Border.all(color: const Color(0xFF9E9E9E), width: 1.5),
        ),
        child: Row(
          children: [
            buildBtn(
              child: Text(
                _choosingBoxFirstConduit
                    ? 'Type'
                    : (_type == BoxLayoutConduitType.emt ? 'EMT' : 'RMC'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              active: _typeActive,
              onTap: _choosingBoxFirstConduit ? null : () {
                HapticFeedback.lightImpact();
                setState(() {
                  _tipsTopic = WorkflowStep.typeSelect;
                  _type = (_type == BoxLayoutConduitType.emt)
                      ? BoxLayoutConduitType.grc
                      : BoxLayoutConduitType.emt;
                  if (_type == BoxLayoutConduitType.grc &&
                      _fitting == FittingType.lock) {
                    _fitting = FittingType.hub;
                  }
                  if (_type == BoxLayoutConduitType.emt &&
                      _fitting == FittingType.hub) {
                    _fitting = FittingType.lock;
                  }
                  if (_hasCompletedOnce) {
                    _recomputeLayout();
                  }
                });
              },
            ),
            const SizedBox(width: 4),
            KeyedSubtree(
                key: const ValueKey('box-strut-button'),
                child: buildBtn(
                    child: const Text('Strut',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                    active: _step == WorkflowStep.strutSelect,
                    onTap: () {
                      setState(() {
                        _tipsTopic = null;
                        _step = WorkflowStep.strutSelect;
                        _currentInput = '';
                      });
                      _showStrutOptions();
                    })),
            const SizedBox(width: 4),
            buildBtn(
              child: const Text(
                "#",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              active: _countActive,
              onTap: () {
                HapticFeedback.lightImpact();
                if (_showErrorBanner) {
                  setState(() {
                    _fitWarning = _spacingWarning = _autoSpacingWarning = null;
                    _errorAcknowledged = true;
                    _step = WorkflowStep.pipeCount;
                    _currentInput = "";
                  });
                } else {
                  _goToStep(WorkflowStep.pipeCount);
                }
              },
            ),
            const SizedBox(width: 4),
            buildBtn(
              child: Text(
                "Pipe",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
              active: _pipeActive,
              onTap: () {
                HapticFeedback.lightImpact();
                if (_pipes.isEmpty) {
                  return;
                }
                if (_showErrorBanner) {
                  setState(() {
                    _fitWarning = _spacingWarning = _autoSpacingWarning = null;
                    _errorAcknowledged = true;
                    _step = WorkflowStep.pipeSizes;
                    _currentInput = "";
                  });
                } else {
                  _goToStep(WorkflowStep.pipeSizes);
                }
              },
            ),
            const SizedBox(width: 4),
            buildBtn(
              child: const Text(
                "Space",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              active: _spaceActive,
              onTap: () {
                HapticFeedback.lightImpact();
                if (_step == WorkflowStep.spacing) {
                  setState(() {
                    _spacingEntryCenters = !_spacingEntryCenters;
                    _spacingEntryError = null;
                  });
                  return;
                }
                if (_showErrorBanner) {
                  _beginSpacingEdit();
                  return;
                }
                if (isSuccess) {
                  setState(() {
                    _centerToCenterMode = !_centerToCenterMode;
                  });
                  _saveCurrentToHistory();
                  return;
                }
                _beginSpacingEdit();
              },
              onLongPress: () {
                if (!isSuccess && !hasWarning) {
                  return;
                }
                HapticFeedback.mediumImpact();
                _beginSpacingEdit();
              },
            ),
            const SizedBox(width: 4),
            buildBtn(
              child: const Text(
                "Box",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              active: _boxActive,
              onTap: () {
                HapticFeedback.lightImpact();
                if (_showErrorBanner) {
                  setState(() {
                    _fitWarning = _spacingWarning = _autoSpacingWarning = null;
                    _errorAcknowledged = true;
                    _step = WorkflowStep.boxWidth;
                    _currentInput = "";
                  });
                } else {
                  _goToStep(WorkflowStep.boxWidth);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // KEYPAD & OPERATORS
  // =====================================================

  Widget _textBtn(String label,
      {double font = 15, double height = kButtonH, VoidCallback? onTap}) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4E4E52), Color(0xFF2C2C30)],
        ),
        borderRadius: BorderRadius.circular(kRadius),
        border: Border.all(color: const Color(0xFF9E9E9E), width: 1.1),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(kRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(kRadius),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontSize: font,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _gridBox({
    required double width,
    required List<Widget> children,
    int rows = 5,
  }) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(kInnerPad),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(kRadius),
          border: Border.all(color: const Color(0xFF9E9E9E), width: 1.5),
        ),
        child: Column(
          children: [
            for (int r = 0; r < rows; r++) ...[
              Row(
                children: [
                  Expanded(child: children[r * 3]),
                  const SizedBox(width: kGridSpacing),
                  Expanded(child: children[r * 3 + 1]),
                  const SizedBox(width: kGridSpacing),
                  Expanded(child: children[r * 3 + 2]),
                ],
              ),
              if (r != rows - 1) const SizedBox(height: kGridSpacing),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildOperatorBar() {
    Widget opBtn({
      required Widget child,
      required String op,
      VoidCallback? onTap,
      VoidCallback? onLongPress,
    }) {
      final isConfirm = op == '✓';
      final confirmReady = isConfirm && _canConfirm;

      List<Color> gradientColors;
      if (confirmReady) {
        if (hasWarning) {
          gradientColors = [const Color(0xFFFFC04D), const Color(0xFFE0A72E)];
        } else {
          gradientColors = [const Color(0xFF3DDC84), const Color(0xFF1E8E5A)];
        }
      } else {
        gradientColors = [const Color(0xFF4E4E52), const Color(0xFF2C2C30)];
      }

      return Container(
        height: kButtonH,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          borderRadius: BorderRadius.circular(kRadius),
          border: Border.all(color: const Color(0xFF9E9E9E), width: 1.1),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(kRadius),
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            borderRadius: BorderRadius.circular(kRadius),
            child: Center(child: child),
          ),
        ),
      );
    }

    Widget buildRow(List<Widget> btns, double w) {
      return SizedBox(
        width: w,
        child: Container(
          padding: const EdgeInsets.all(kInnerPad),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(kRadius),
            border: Border.all(color: const Color(0xFF9E9E9E), width: 1.5),
          ),
          child: Row(
            children: [
              Expanded(child: btns[0]),
              const SizedBox(width: kGridSpacing),
              Expanded(child: btns[1]),
              const SizedBox(width: kGridSpacing),
              Expanded(child: btns[2]),
            ],
          ),
        ),
      );
    }

    const textStyle = TextStyle(
      color: Colors.white,
      fontSize: 20,
      fontWeight: FontWeight.w700,
    );

    Widget emptyBtn() {
      return opBtn(
        op: '',
        child: const SizedBox.shrink(),
      );
    }

    final left = <Widget>[
      opBtn(
        op: '✓',
        child: const Text('✓', style: textStyle),
        onTap: () {
          HapticFeedback.lightImpact();
          SystemSound.play(SystemSoundType.click);
          _onKey('✓');
        },
      ),
      opBtn(
        op: 'MR',
        child: const Text('MR',
            style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800)),
        onTap: () {
          HapticFeedback.lightImpact();
          SystemSound.play(SystemSoundType.click);
          _onKey('MR');
        },
      ),
      emptyBtn(),
    ];
    final right = <Widget>[
      emptyBtn(),
      opBtn(
        op: 'C',
        child: const Text('C', style: textStyle),
        onTap: () {
          HapticFeedback.lightImpact();
          SystemSound.play(SystemSoundType.click);
          clearCurrentField();
        },
      ),
      opBtn(
        op: '←',
        child: const Icon(Icons.backspace, size: 20, color: Colors.white),
        onTap: () {
          HapticFeedback.lightImpact();
          SystemSound.play(SystemSoundType.click);
          _onKey('←');
        },
      ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final contentW = c.maxWidth - (kOuterPad * 2);
        final gridW = (contentW - kGridSpacing) / 2;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: kOuterPad),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildRow(left, gridW),
              const SizedBox(width: kGridSpacing),
              buildRow(right, gridW),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSpacingEntryOptions() {
    Widget choice(String text, bool centers) => Expanded(
            child: OutlinedButton(
          key: ValueKey(
              centers ? 'box-spacing-center-pitch' : 'box-spacing-clear-gap'),
          style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: _spacingEntryCenters == centers
                  ? const Color(0xFF9E2424)
                  : const Color(0xFF2C3030),
              side: BorderSide(
                  color: _spacingEntryCenters == centers
                      ? Colors.redAccent
                      : Colors.white54),
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6))),
          onPressed: () => setState(() {
            _spacingEntryCenters = centers;
            _spacingEntryError = null;
          }),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(text)),
        ));
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: Column(children: [
        SizedBox(
            height: 44,
            child: Row(children: [
              choice('Clear gap', false),
              const SizedBox(width: 6),
              if (_hasCompletedOnce) ...[
                IconButton.outlined(
                  key: const ValueKey('box-spacing-cancel'),
                  tooltip: 'Cancel spacing edit',
                  style: IconButton.styleFrom(
                      foregroundColor: Colors.white70,
                      minimumSize: const Size(44, 44),
                      side: const BorderSide(color: Colors.white54),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6))),
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => setState(() {
                    _currentInput = '';
                    _spacingEntryCleared = false;
                    _spacingEntryError = null;
                    _step = WorkflowStep.done;
                    _spacingConfirmed = true;
                    _recomputeLayout();
                  }),
                ),
                const SizedBox(width: 6),
              ],
              choice('Center-to-center', true)
            ])),
        if (_spacingEntryError != null)
          Text(_spacingEntryError!,
              key: const ValueKey('box-spacing-entry-error'),
              style: const TextStyle(color: Colors.amber, fontSize: 13)),
      ]),
    );
  }

  Widget _buildFullKeypad({bool compact = false}) {
    if (isSuccess && _step == WorkflowStep.done) {
      return const SizedBox.shrink();
    }

    final hideNumGrid = _step == WorkflowStep.pipeSizes;
    final keyHeight = compact ? 42.0 : kButtonH;

    return Column(
      children: [
        if (!hideNumGrid) ...[
          LayoutBuilder(
            builder: (context, c) {
              final contentW = c.maxWidth - (kOuterPad * 2);
              final gridW = (contentW - kGridSpacing) / 2;
              final numPad = <Widget>[
                for (int i = 1; i <= 14; i++)
                  _textBtn(i.toString(), height: keyHeight, onTap: () {
                    HapticFeedback.lightImpact();
                    _onKey(i.toString());
                  }),
                _textBtn('0', height: keyHeight, onTap: () {
                  HapticFeedback.lightImpact();
                  _onKey('0');
                }),
              ];
              final fracPad = <Widget>[
                for (final f in _fractions)
                  _textBtn(f, font: 12, height: keyHeight, onTap: () {
                    HapticFeedback.lightImpact();
                    _onKey(f);
                  }),
              ];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: kOuterPad),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _gridBox(width: gridW, children: numPad),
                    const SizedBox(width: kGridSpacing),
                    _gridBox(width: gridW, children: fracPad),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 4),
        ],
        _buildOperatorBar(),
      ],
    );
  }

  // =====================================================
  // BOTTOM PIPE STRIP
  // =====================================================

  Widget _buildBottomScrollBar({bool showMeasurements = true}) {
    final showResults = isSuccess && showMeasurements;
    final hasStrut = !_useOffset && _strutPieces.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kOuterPad),
      child: Container(
        key: const ValueKey('box-layout-preview'),
        height: 148,
        padding: hasStrut ? null : const EdgeInsets.all(kInnerPad),
        decoration: BoxDecoration(
          color: _boxFillColor,
          borderRadius: BorderRadius.circular(kRadius),
          border: Border.all(color: const Color(0xFF9E9E9E), width: 1.5),
        ),
        clipBehavior: hasStrut ? Clip.antiAlias : Clip.none,
        child: !hasStrut
            ? _buildPreviewPipes(showResults)
            : LayoutBuilder(builder: (context, bounds) {
                final labelHeight = showResults ? 29.0 : 0.0;
                final face = _rowStartIn + _strut.projectionIn;
                final largestOD = _pipeODs.fold(1.0, math.max);
                final depth = math.max(4.0, face + largestOD);
                final scale = (bounds.maxHeight - labelHeight) / depth;
                final strutHeight = _strut.projectionIn * scale;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: _rowStartIn * scale,
                      height: strutHeight,
                      child: Column(
                        key: const ValueKey('box-preview-strut'),
                        children: [
                          for (final piece in _strutPieces.reversed)
                            Expanded(
                              flex: math.max(1, (piece * 16).round()),
                              child: const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: _strutMetalColors,
                                  ),
                                  border: Border.symmetric(
                                    horizontal: BorderSide(color: Colors.white70),
                                  ),
                                ),
                                child: SizedBox.expand(),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: kInnerPad),
                      child: _buildPreviewPipes(showResults,
                          scale: scale, supportHeight: face * scale,
                          strutHeight: strutHeight,
                          maxPipeDiameter: largestOD * scale),
                    ),
                  ],
                );
              }),
      ),
    );
  }

  Widget _buildPreviewPipes(bool showResults,
      {double? scale,
      double supportHeight = 0,
      double strutHeight = 0,
      double maxPipeDiameter = 0}) {
    return LayoutBuilder(
      builder: (context, c) {
        if (_pipes.isEmpty) {
          return const SizedBox(width: double.infinity);
        }

        final contentW = c.maxWidth;
        final slotW = math.max(
          math.max(68.0, maxPipeDiameter),
          (contentW - (kVisibleSlots - 1) * kGridSpacing) / kVisibleSlots,
        );

        Widget pipeWidget(int i) {
          final label = _pipes[i];

          String topLabel = "--";
          String bottomLabel = "--";

          if (showResults) {
            if (_centerMarksIn.isNotEmpty && i < _centerMarksIn.length) {
              if (_centerToCenterMode) {
                if (i == 0) {
                  topLabel = "--";
                } else {
                  topLabel = _formatToSixteenth(
                      _centerMarksIn[i] - _centerMarksIn[i - 1]);
                }
              } else if (_boxWidth.trim().isNotEmpty &&
                  _parseInches(_boxWidth) > 0) {
                topLabel = _formatToSixteenth(_centerMarksIn[i]);
              }
            }

            if (i < _boxBackDepthsIn.length) {
              bottomLabel = _formatToSixteenth(_boxBackDepthsIn[i]);
            }
          }

          final isLastPipe = i == _pipes.length - 1;
          final od = i < _pipeODs.length ? _pipeODs[i] : 0.0;
          final diameter = scale == null ? kCircleSize : (od > 0 ? od : 1) * scale;
          final tickHeight = scale == null ? 20.0 : 6.0;
          final depthLabel = Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                bottomLabel == '--' ? bottomLabel : '$bottomLabel"',
                key: ValueKey('box-back-depth-$i'),
                maxLines: 1,
                style: TextStyle(
                  color: scale == null ? Colors.white : Colors.black,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          );

          return GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() {
                if (isError && isLastPipe && _pipes.length > 1) {
                  _pipes.removeAt(i);
                  _recomputeLayout();
                  if (!isError) {
                    _step = WorkflowStep.done;
                    _hasCompletedOnce = true;
                  }
                  return;
                }

                if (_showErrorBanner) {
                  _errorAcknowledged = true;
                }
                _activePipeIndex = i;
                _scrollToActivePipe();
                _step = WorkflowStep.pipeSizes;
                _currentInput = "";
              });
            },
            child: SizedBox(
              width: slotW,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (showResults) ...[
                    SizedBox(
                      height: tickHeight,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          width: 2,
                          height: tickHeight - 2,
                          color: const Color(0xFFD0D0D0),
                        ),
                      ),
                    ),
                    const SizedBox(height: 1),
                    SizedBox(
                      height: 18,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            topLabel == "--" ? topLabel : '$topLabel"',
                            maxLines: 1,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  if (scale != null) const Spacer(),
                  Container(
                    width: diameter,
                    height: diameter,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: (isError && isLastPipe)
                            ? const Color(0xFFE24E47)
                            : (_activePipeIndex == i)
                                ? Colors.redAccent
                                : Colors.grey.shade300,
                        width: ((isError && isLastPipe) ||
                                _activePipeIndex == i)
                            ? 3.0
                            : 2.2,
                      ),
                      color: Colors.black,
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: EdgeInsets.all(scale == null ? 4 : 2),
                          child: Text(
                            (isError && isLastPipe)
                                ? "-"
                                : (label == "--" ? label : '$label"'),
                            textAlign: TextAlign.center,
                            softWrap: false,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (scale != null) ...[
                    SizedBox(
                      height: strutHeight,
                      child: showResults ? depthLabel : null,
                    ),
                    SizedBox(height: supportHeight - strutHeight),
                  ],
                  if (showResults && scale == null) ...[
                    const SizedBox(height: 4),
                    SizedBox(
                      height: tickHeight,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          width: 2,
                          height: tickHeight - 2,
                          color: const Color(0xFFD0D0D0),
                        ),
                      ),
                    ),
                    const SizedBox(height: 1),
                    SizedBox(height: 18, child: depthLabel),
                  ],
                ],
              ),
            ),
          );
        }

        return SingleChildScrollView(
          controller: _pipeScrollController,
          scrollDirection: Axis.horizontal,
          child: Container(
            constraints: BoxConstraints(minWidth: c.maxWidth),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < _pipes.length; i++) ...[
                  pipeWidget(i),
                  if (i != _pipes.length - 1)
                    const SizedBox(width: kGridSpacing),
                ]
              ],
            ),
          ),
        );
      },
    );
  }

  // =====================================================
  // MEASUREMENT RULER WIDGET
  // =====================================================
  Widget _buildMeasurementRuler() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kOuterPad),
      child: SizedBox(
        height: 20,
        width: double.infinity,
        child: CustomPaint(
          painter: _RulerPainter(boxWidthText: '$_boxWidth"'),
        ),
      ),
    );
  }

  // =====================================================
  // DISPLAY BAR
  // =====================================================
  Widget _buildDisplayBar() {
    final top = _displayTop;
    final bottom = _displayBottom;
    final totalTxt = _totalSpaceText;
    final baseColor = _totalBaseColor();
    final enteringBoxWidth = _step == WorkflowStep.boxWidth && !_showErrorBanner;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kOuterPad),
      child: IntrinsicHeight(
        child: Column(
          children: [
            IntrinsicHeight(
                child: Row(
              crossAxisAlignment: isSuccess
                  ? CrossAxisAlignment.stretch
                  : CrossAxisAlignment.center,
              children: [
                if (totalTxt.isNotEmpty) ...[
                  AnimatedBuilder(
                    animation: _pulseAnim,
                    builder: (context, _) {
                      final glowT = _pulseAnim.value;
                      final glowOpacity =
                          _isDanger ? (0.25 + 0.55 * glowT) : 0.0;
                      final blur = _isDanger ? (8 + 10 * glowT) : 0.0;
                      final spread = _isDanger ? (0.5 + 1.5 * glowT) : 0.0;
                      return Container(
                        key: const ValueKey('box-layout-total'),
                        width: 114,
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 4,
                        ),
                        decoration: BoxDecoration(
                          color: baseColor,
                          borderRadius: BorderRadius.circular(kRadius),
                          border: Border.all(
                            color: const Color(0xFF9E9E9E),
                            width: 1.5,
                          ),
                          boxShadow: _isDanger
                              ? [
                                  BoxShadow(
                                    color: baseColor
                                        .withAlpha((255 * glowOpacity).round()),
                                    blurRadius: blur,
                                    spreadRadius: spread,
                                  ),
                                ]
                              : const [],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              "Total",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '$totalTxt"',
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (isSuccess && _spacingConfirmed && _space.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _customCenters
                                      ? 'Space: custom'
                                      : _centerPitchIn != null
                                          ? 'C-C: ${_formatToSixteenth(_centerPitchIn!)}"'
                                          : 'Space: $_space"',
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ]
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Container(
                    key: const ValueKey('box-layout-legend'),
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(10, isSuccess ? 8 : 6, 10, isSuccess ? 8 : 6),
                    decoration: BoxDecoration(
                      color: isSuccess
                          ? const Color(0xFF3AAE75)
                          : (_showErrorBanner ? baseColor : Colors.black),
                      borderRadius: BorderRadius.circular(kRadius),
                      border: Border.all(
                        color: const Color(0xFF9E9E9E),
                        width: 1.5,
                      ),
                    ),
                    child: isSuccess
                        ? Builder(builder: (context) {
                            Widget buildLegendRow(
                                String label,
                                String startPoint,
                                Widget arrowWidget,
                                String endPoint) {
                              const style = TextStyle(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700);
                              return FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text.rich(
                                      key: ValueKey('box-legend-$label'),
                                      TextSpan(children: [
                                        TextSpan(text: '$label = $startPoint '),
                                        WidgetSpan(
                                            alignment:
                                                PlaceholderAlignment.middle,
                                            child: arrowWidget),
                                        TextSpan(text: ' $endPoint'),
                                      ]),
                                      style: style,
                                      maxLines: 1,
                                      softWrap: false,
                                      textAlign: TextAlign.center));
                            }

                            return Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                buildLegendRow(
                                    "Top row",
                                    "Box edge",
                                    const Text("➜",
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w900)),
                                    "pipe center"),
                                const SizedBox(height: 8),
                                buildLegendRow(
                                    "Bot row",
                                    "Box back",
                                    const RotatedBox(
                                        quarterTurns: -1,
                                        child: Text("➜",
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w900))),
                                    "pipe center"),
                              ],
                            );
                          })
                        : _withMainTips(Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Builder(builder: (_) {
                                final prompt = Text(
                                top,
                                key: const ValueKey('box-entry-prompt'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                ),
                                );
                                return !_showErrorBanner &&
                                    (_step == WorkflowStep.typeSelect || _step == WorkflowStep.spacing || _step == WorkflowStep.boxWidth || _step == WorkflowStep.done)
                                    ? FittedBox(fit: BoxFit.scaleDown, child: prompt)
                                    : prompt;
                              }),
                              if (enteringBoxWidth) ...[
                                const SizedBox(height: 3),
                                SizedBox(
                                  height: 32,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(children: [
                                      const Text('(tap ✓)', style: TextStyle(
                                          color: Colors.white, fontSize: 15.5,
                                          fontWeight: FontWeight.w700)),
                                      if (bottom.isNotEmpty) ...[
                                        const SizedBox(width: 10),
                                        DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF173C2E),
                                            border: Border.all(color: Colors.greenAccent),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 4),
                                            child: Text(bottom,
                                                key: const ValueKey('box-active-input-value'),
                                                style: const TextStyle(color: Colors.greenAccent,
                                                    fontSize: 19, fontWeight: FontWeight.w700)),
                                          ),
                                        ),
                                      ],
                                    ]),
                                  ),
                                ),
                              ] else if (bottom.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Container(
                                  key: const ValueKey('box-active-input'),
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 6, vertical: isEditing ? 5 : 0),
                                  decoration: isEditing
                                      ? BoxDecoration(
                                          color: const Color(0xFF173C2E),
                                          border: Border.all(
                                              color: Colors.greenAccent,
                                              width: 1.5),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        )
                                      : null,
                                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(
                                    bottom,
                                    maxLines: 1,
                                    softWrap: false,
                                    key: const ValueKey(
                                        'box-active-input-value'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: isEditing
                                          ? Colors.greenAccent
                                          : Colors.white,
                                      fontSize: isEditing ? 19 : 15.5,
                                      fontWeight: FontWeight.w700,
                                      height: 1.1,
                                    ),
                                  )),
                                ),
                              ]
                            ],
                          )),
                  ),
                ),
              ],
            )),
            if (isSuccess) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  if (widget.prePopulatedConduits != null) ...[
                    Expanded(
                      child: _BeveledButton(
                        active: false,
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          setState(() {
                            _pipes = _pipes.reversed.toList();
                            if (_importedMarks != null) {
                              // Calculate the gaps between pipes from original marks
                              List<double> gaps = [];
                              for (int i = 1; i < _importedMarks!.length; i++) {
                                gaps.add(_importedMarks![i] -
                                    _importedMarks![i - 1]);
                              }
                              // Reverse the gaps
                              gaps = gaps.reversed.toList();
                              // Re-build marks from reversed gaps
                              _importedMarks = [0.0];
                              for (double gap in gaps) {
                                _importedMarks!.add(_importedMarks!.last + gap);
                              }
                            }
                            _recomputeLayout();
                          });
                        },
                        child: const Text(
                          "REVERSE ORDER",
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _BeveledButton(
                        active: true,
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          Navigator.pop(context);
                        },
                        child: const Text(
                          "BACK TO RACK",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    Expanded(
                      child: _BeveledButton(
                        key: const ValueKey('box-results-done'),
                        active: false,
                        onTap: () => _finishBox(),
                        child: const Text('DONE',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _BeveledButton(
                        active: false,
                        onTap: () {
                          HapticFeedback.heavyImpact();
                          _finishBox(startNew: true);
                        },
                        child: const FittedBox(
                            child: Text(
                          "START NEW BOX",
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        )),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _BeveledButton(
                        active: true,
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChangeNotifierProvider(
                                create: (_) => RackState(),
                                child: RackBuilderScreen(
                                  startFromBoxTransition: true,
                                  boxLayoutPipeSizes: _pipes,
                                  boxLayoutSpacing:
                                      _centerPitchIn ?? _parseInches(_space),
                                  boxLayoutIsCenterToCenter:
                                      _centerPitchIn != null,
                                  boxLayoutConduitType:
                                      _type == BoxLayoutConduitType.emt
                                          ? 'EMT'
                                          : 'RMC',
                                ),
                              ),
                            ),
                          );
                        },
                        child: const FittedBox(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.straighten,
                                  color: Colors.white, size: 18),
                              SizedBox(width: 6),
                              Text(
                                "TO THE RACK",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // =====================================================
  // HELPERS / MATH
  // =====================================================

  double _parseInches(String text) {
    final s = text.trim();
    if (s.isEmpty || s == "--") {
      return 0;
    }
    double whole = 0, frac = 0;
    final parts = s.split(RegExp(r'\s+'));
    for (final p in parts) {
      if (p.contains('/')) {
        final f = p.split('/');
        if (f.length == 2) {
          final num = double.tryParse(f[0]) ?? 0;
          final den = double.tryParse(f[1]) ?? 1;
          if (den != 0) {
            frac += num / den;
          }
        }
      } else {
        whole += double.tryParse(p) ?? 0;
      }
    }
    return whole + frac;
  }

  String _formatToSixteenth(double value) {
    if (value.isNaN || value.isInfinite || value < 0) {
      return "Err";
    }
    final whole = value.floor();
    final dec = value - whole;
    int sixteenths = (dec * 16).round();
    if (sixteenths == 16) {
      return (whole + 1).toString();
    }
    if (sixteenths == 0) {
      return whole.toString();
    }
    int num = sixteenths, den = 16;
    final g = _gcd(num, den);
    num ~/= g;
    den ~/= g;
    if (whole == 0) {
      return "$num/$den";
    }
    return "$whole $num/$den";
  }

  int _gcd(int a, int b) {
    while (b != 0) {
      final t = b;
      b = a % b;
      a = t;
    }
    return a.abs();
  }

  double _outsideDiameterForTradeSize(double trade) {
    final map = _type == BoxLayoutConduitType.emt ? _emtOD : _grcOD;
    return map[trade] ?? trade;
  }

  double _effectiveDiameterForPipe(double trade) {
    final pipeOD = _outsideDiameterForTradeSize(trade);
    Map<double, double> fittingMap;
    switch (_fitting) {
      case FittingType.lock:
        fittingMap = _locknutOD;
        break;
      case FittingType.bush:
        fittingMap = _bushingOD;
        break;
      case FittingType.hub:
        fittingMap = _hubOD;
        break;
    }
    final fittingOD = fittingMap[trade] ?? 0.0;
    return math.max(pipeOD, fittingOD);
  }

  void _recomputeLayout() {
    _centerMarksIn.clear();
    _effectiveODs.clear();
    _pipeODs.clear();
    _boxBackDepthsIn.clear();
    _fitWarning = null;
    _spacingWarning = null;
    _autoSpacingWarning = null;
    _errorAcknowledged = false;

    if (_importedMarks != null && _importedMarks!.length != _pipes.length) {
      _importedMarks = null;
      _customCenters = false;
    }
    _storeActiveRow();
    if (_pipes.isEmpty) return;

    for (final p in _pipes) {
      final trade = _parseInches(p);
      if (trade > 0) {
        final pipeOD = _outsideDiameterForTradeSize(trade);
        _pipeODs.add(pipeOD);
        _effectiveODs.add(_effectiveDiameterForPipe(trade));
      } else {
        _pipeODs.add(0.0);
        _effectiveODs.add(0.0);
      }
    }

    final liveW = _parseInches(_currentInput);
    final savedW = _parseInches(_boxWidth);
    final boxW = (_step == WorkflowStep.boxWidth && liveW > 0) ? liveW : savedW;
    final measured = _measureRow(_rows[_activeRowIndex], boxW);
    _centerMarksIn.addAll(measured.centers);
    final totalPipeWidth = measured.span;
    if (boxW > 0 && totalPipeWidth > boxW) {
      _fitWarning =
          'Layout does not fit in the box. Adjust box, spacing, or remove a pipe.';
    } else if (boxW > 0 && boxW - totalPipeWidth < .499) {
      _fitWarning =
          'Tight clearance (< 1/2 inch). Review remaining box clearance.';
    }

    for (final od in _pipeODs) {
      _boxBackDepthsIn
          .add(od > 0 ? _rowStartIn + _supportProjection + od / 2 : 0);
    }

    // Clear pipe gap is a layout preference, not verified fitting clearance.
    if (_spacingConfirmed &&
        _space.trim().isNotEmpty &&
        _pipes.length > 1 &&
        _parseInches(_space) < 1) {
      _spacingWarning =
          'Clear pipe gap is under 1 inch. Review spacing and actual fittings.';
    }
    if (isSuccess) {
      _saveCurrentToHistory();
    }
    if (_hasCompletedOnce) _saveCurrentToHistory();
  }

  // =====================================================
  // FLOW CONTROL + INPUT
  // =====================================================

  void _beginSpacingEdit() {
    setState(() {
      _step = WorkflowStep.spacing;
      _tipsTopic = null;
      _currentInput = '';
      _spacingEntryCenters = _centerPitchIn != null;
      _spacingEntryCleared = false;
      _spacingEntryError = null;
      _spacingConfirmed = false;
      _fitWarning = _spacingWarning = _autoSpacingWarning = null;
      _errorAcknowledged = true;
    });
  }

  void _goToStep(WorkflowStep s) {
    _tipsTopic = null;
    setState(() {
      _step = s;
      _currentInput = "";

      if (s == WorkflowStep.pipeSizes) {
        if (_pipes.isEmpty) {
          _step = WorkflowStep.pipeCount;
          return;
        }
        _activePipeIndex = _activePipeIndex >= 0 ? _activePipeIndex : 0;
      }

      if (s != WorkflowStep.boxWidth) {
        _boxWidthConfirmed = false;
      }
      if (s == WorkflowStep.spacing) {
        _spacingEntryCenters = _centerPitchIn != null;
        _spacingEntryCleared = false;
        _spacingEntryError = null;
        _spacingConfirmed = false;
        _centerToCenterMode = false;
        _spacingWarning = null;
        _autoSpacingWarning = null;
      }
    });
  }

  void _onKey(String label) {
    if (label == 'MR') {
      _handleMRPress();
      return;
    }

    _mrBadge = null;

    if (label == '←') {
      if (_currentInput.isNotEmpty) {
        setState(() {
          _spacingEntryError = null;
          _currentInput = _currentInput.substring(0, _currentInput.length - 1);
        });
      }
      return;
    }

    if (label == '✓' || label == '=') {
      if (_canConfirm) {
        _commitInput();
      }
      return;
    }

    if (label == '+' || label == '-' || label == '×' || label == '÷') {
      return;
    }

    setState(() {
      _spacingEntryError = null;
      if (_step == WorkflowStep.spacing) _spacingEntryCleared = true;
      if (_showErrorBanner) {
        _errorAcknowledged = true;
      }
      if (_currentInput.isEmpty) {
        _currentInput = label;
      } else {
        if (label.contains('/')) {
          final parts = _currentInput.split(' ');
          if (parts.isNotEmpty && parts.last.contains('/')) {
            parts.removeLast();
          }
          _currentInput = [
            ...parts.where((p) => p.isNotEmpty),
            label,
          ].join(' ');
        } else {
          _currentInput += label;
        }
      }
    });
  }

  void _commitInput() {
    _mainTipsExpanded = false;
    _tipsTopic = null;
    setState(() {
      String takeClean(String oldVal) {
        final trimmed = _currentInput.trim();
        return trimmed.isEmpty ? oldVal : trimmed;
      }

      switch (_step) {
        case WorkflowStep.typeSelect:
          _currentInput = "";
          _step = WorkflowStep.strutSelect;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _showStrutOptions();
          });
          return;

        case WorkflowStep.strutSelect:
          _currentInput = "";
          _step =
              _hasCompletedOnce ? WorkflowStep.done : WorkflowStep.pipeCount;
          _recomputeLayout();
          return;

        case WorkflowStep.pipeCount:
          final clean = takeClean("");
          final count = int.tryParse(clean);
          if (count == null || count <= 0) {
            _currentInput = "";
            return;
          }
          if (_pipes.isNotEmpty && count < _pipes.length) {
            final old = List<String>.from(_pipes);
            final diff = old.length - count;
            final dropLeft = (diff / 2).floor();
            final dropRight = diff - dropLeft;
            _pipes = old.sublist(dropLeft, old.length - dropRight);
          } else {
            final old = List<String>.from(_pipes);
            while (old.length < count) {
              old.add("--");
            }
            _pipes = old;
          }
          _activePipeIndex = _pipes.isEmpty ? -1 : 0;
          _currentInput = "";
          _recomputeLayout();
          if (_hasCompletedOnce) {
            _step = WorkflowStep.done;
          } else {
            _step = WorkflowStep.pipeSizes;
          }
          return;

        case WorkflowStep.pipeSizes:
          if (_pipes.isEmpty) {
            _currentInput = "";
            return;
          }
          if (_activePipeIndex >= 0 && _activePipeIndex < _pipes.length) {
            final String enteredSize = takeClean(_pipes[_activePipeIndex]);
            if (enteredSize.isNotEmpty && enteredSize != "--") {
              _pipes[_activePipeIndex] = enteredSize;
            }
          }
          _currentInput = "";
          _recomputeLayout();

          if (isError) {
            return;
          }

          _activePipeIndex = -1;
          _step = WorkflowStep.spacing;
          _spacingEntryCenters = _centerPitchIn != null;
          _spacingEntryCleared = false;
          _spacingEntryError = null;
          _scrollToPipeOne();
          return;

        case WorkflowStep.spacing:
          if (_currentInput.trim().isEmpty &&
              _hasCompletedOnce &&
              _spacingEntryCenters == (_centerPitchIn != null)) {
            _spacingConfirmed = true;
            _step = WorkflowStep.done;
            _recomputeLayout();
            return;
          }
          final value = _parseInches(_spacingEntryValue);
          if (_spacingEntryCenters) {
            var widestPair = 0.0;
            for (var i = 1; i < _pipes.length; i++) {
              widestPair = math.max(
                  widestPair,
                  (_outsideDiameterForTradeSize(_parseInches(_pipes[i - 1])) +
                          _outsideDiameterForTradeSize(
                              _parseInches(_pipes[i]))) /
                      2);
            }
            if (value < widestPair - 1e-8) {
              _spacingEntryError =
                  'Pipes would overlap. Increase center-to-center spacing to at least '
                  '${_formatToSixteenth((widestPair * 16).ceil() / 16)}".';
              return;
            }
            _centerPitchIn = value;
            _space = _formatToSixteenth(math.max(0, value - widestPair));
          } else {
            _centerPitchIn = null;
            _space = _spacingEntryValue;
          }
          _customCenters = false;
          _centerToCenterMode = _spacingEntryCenters;
          _currentInput = "";
          _spacingConfirmed = true;
          _importedMarks = null; // Manual spacing clear imported rack marks

          _recomputeLayout();

          if (isError) {
            // Spacing is accepted. A box that no longer fits needs a new width,
            // rather than leaving Space confirmed with no next step active.
            _step =
                _hasCompletedOnce ? WorkflowStep.done : WorkflowStep.boxWidth;
            _activePipeIndex = -1;
            return;
          }

          if (_hasCompletedOnce) {
            _step = WorkflowStep.done;
          } else {
            if (_isBoxFirstWorkflow) {
              _step = WorkflowStep.done;
              _hasCompletedOnce = true;
            } else {
              _step = WorkflowStep.boxWidth;
            }
          }
          _activePipeIndex = -1;
          return;

        case WorkflowStep.boxWidth:
          _boxWidth = takeClean(_boxWidth);
          _currentInput = "";

          final boxW = _parseInches(_boxWidth);
          _boxWidthConfirmed = boxW > 0;

          if (!_hasCompletedOnce && _pipes.isEmpty) {
            _isBoxFirstWorkflow = true;
            _step = WorkflowStep.typeSelect;
            _recomputeLayout();
            return;
          }

          if (boxW > 0) {
            _mainTipsExpanded = false;
            _errorAcknowledged = true;
            _spacingConfirmed = true;
            _mrBadge = null;
            _step = WorkflowStep.done;
            _activePipeIndex = -1;
            _hasCompletedOnce = true;
            _recomputeLayout();
            return;
          }
          _recomputeLayout();
          return;

        case WorkflowStep.done:
          _currentInput = "";
          return;
      }
    });
  }

  void clearCurrentField() {
    setState(() {
      _currentInput = "";
      switch (_step) {
        case WorkflowStep.typeSelect:
        case WorkflowStep.strutSelect:
          break;
        case WorkflowStep.pipeCount:
          _pipes.clear();
          _activePipeIndex = -1;
          _recomputeLayout();
          break;
        case WorkflowStep.pipeSizes:
          if (_activePipeIndex >= 0 && _activePipeIndex < _pipes.length) {
            _pipes[_activePipeIndex] = "--";
            _recomputeLayout();
          }
          break;
        case WorkflowStep.spacing:
          _spacingEntryCleared = true;
          _spacingEntryError = null;
          break;
        case WorkflowStep.boxWidth:
          _boxWidth = "";
          _boxWidthConfirmed = false;
          _recomputeLayout();
          break;
        case WorkflowStep.done:
          break;
      }
    });
  }

  void clearAll() {
    setState(() {
      _historyIndex = -1; // The next MR tap opens the newest saved layout.
      _pipes.clear();
      _space = "";
      _boxWidth = "";
      _currentInput = "";
      _activePipeIndex = -1;
      _centerToCenterMode = false;
      _spacingConfirmed = false;
      _boxWidthConfirmed = false;
      _mrBadge = null;
      _fitWarning = null;
      _spacingWarning = null;
      _autoSpacingWarning = null;
      _errorAcknowledged = false;
      _centerMarksIn.clear();
      _effectiveODs.clear();
      _pipeODs.clear();
      _boxBackDepthsIn.clear();
      _step = WorkflowStep.typeSelect;
      _type = BoxLayoutConduitType.emt;
      _fitting = FittingType.lock;
      _strutDepthIn = .875;
      _useOffset = false;
      _centerPitchIn = null;
      _spacingEntryCenters = false;
      _spacingEntryCleared = false;
      _spacingEntryError = null;
      _viewState = {};
      _mainTipsExpanded = false;
      _undoStack.clear();
      _offsetHeightIn = 0;
      _strutCount = 0;
      _boxDepthIn = 0;
      _expandedPipeIndex = 0;
      _depthFromStrut = false;
      _wallToBoxBackIn = 0;
      _rowStartIn = 0;
      _customCenters = false;
      _activeRowIndex = 0;
      _nextRowId = 2;
      _rows
        ..clear()
        ..add(_BoxLayoutRow(id: 1));
      _hasCompletedOnce = false;
      _isBoxFirstWorkflow = false;
    });
  }

  void goBackStep() {
    setState(() {
      switch (_step) {
        case WorkflowStep.typeSelect:
          break;
        case WorkflowStep.strutSelect:
          _step = WorkflowStep.typeSelect;
          break;
        case WorkflowStep.boxWidth:
          _step = _pipes.isNotEmpty
              ? WorkflowStep.spacing
              : WorkflowStep.typeSelect;
          break;
        case WorkflowStep.pipeCount:
          _step = WorkflowStep.typeSelect;
          break;
        case WorkflowStep.pipeSizes:
          _step = WorkflowStep.pipeCount;
          break;
        case WorkflowStep.spacing:
          _step = WorkflowStep.pipeSizes;
          break;
        case WorkflowStep.done:
          _step = WorkflowStep.spacing;
          _hasCompletedOnce = false;
          break;
      }
      _currentInput = "";
    });
  }

  Widget _buildQuickTradeSizeBar() {
    if (_step != WorkflowStep.pipeSizes || _pipes.isEmpty) {
      return const SizedBox.shrink();
    }

    const tradeSizes = [
      '1/2',
      '3/4',
      '1',
      '1 1/4',
      '1 1/2',
      '2',
      '2 1/2',
      '3',
      '3 1/2',
      '4'
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kOuterPad),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final ts in tradeSizes) ...[
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: SizedBox(
                  height: 38,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF333336),
                      foregroundColor: Colors.white,
                      side: const BorderSide(
                          color: Color(0xFF8C8C8C), width: 1.1),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      setState(() {
                        if (_activePipeIndex < 0 ||
                            _activePipeIndex >= _pipes.length) {
                          _activePipeIndex = 0;
                        }
                        _pipes[_activePipeIndex] = ts;
                        _recomputeLayout();
                        if (_activePipeIndex < _pipes.length - 1) {
                          _activePipeIndex++;
                          _scrollToActivePipe();
                        }
                      });
                    },
                    child: Text(
                      '$ts"',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // =====================================================
  // EXPANDED BOX TOP — shares the main layout state; portrait lock unchanged.
  // =====================================================
  Future<double?> _expandedNumber(String title, double value,
      {bool allowZero = false, int quarterTurns = 1}) {
    var input = _formatToSixteenth(value), fresh = true;
    return showGeneralDialog<double>(
        context: context,
        barrierDismissible: false,
        pageBuilder: (dialogContext, _, __) => SafeArea(
            child: RotatedBox(
                quarterTurns: quarterTurns,
                child: Center(
                    child: Material(
                        key: const ValueKey('box-inch-keypad'),
                        color: const Color(0xFF19191D),
                        borderRadius: BorderRadius.circular(10),
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(
                                maxWidth: 590, maxHeight: 370),
                            child: StatefulBuilder(builder: (context, refresh) {
                              void enter(String text) => refresh(() {
                                    if (fresh) {
                                      input = text;
                                      fresh = false;
                                      return;
                                    }
                                    if (text.contains('/')) {
                                      final whole = input
                                          .split(' ')
                                          .where((p) =>
                                              p.isNotEmpty && !p.contains('/'))
                                          .join(' ');
                                      input =
                                          whole.isEmpty ? text : '$whole $text';
                                    } else {
                                      input = input.contains('/')
                                          ? text
                                          : input + text;
                                    }
                                  });
                              Widget key(String label, VoidCallback action,
                                      Key id) =>
                                  OutlinedButton(
                                      key: id,
                                      onPressed: action,
                                      style: OutlinedButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(38, 38),
                                          foregroundColor: Colors.white,
                                          backgroundColor:
                                              const Color(0xFF303136),
                                          side: const BorderSide(
                                              color: Colors.white38),
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(5))),
                                      child: Text(label,
                                          style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.bold)));
                              Widget grid(
                                      List<String> values, bool fractions) =>
                                  LayoutBuilder(
                                      builder: (context, c) => GridView.count(
                                              crossAxisCount:
                                                  c.maxWidth < 220 ? 3 : 5,
                                              shrinkWrap: true,
                                              physics:
                                                  const NeverScrollableScrollPhysics(),
                                              mainAxisSpacing: 4,
                                              crossAxisSpacing: 4,
                                              childAspectRatio: 1.25,
                                              children: [
                                                for (final v in values)
                                                  key(
                                                      v,
                                                      () => enter(v),
                                                      ValueKey(
                                                          'box-${fractions ? 'fraction' : 'inch'}-key-$v'))
                                              ]));
                              final n = _parseInches(input);
                              final valid = input.isNotEmpty &&
                                  n.isFinite &&
                                  (allowZero ? n >= 0 : n >= 1 / 16);
                              return Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(title,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold)),
                                        Text('$input\u2033',
                                            key: const ValueKey(
                                                'box-inch-value'),
                                            style: const TextStyle(
                                                color: Colors.greenAccent,
                                                fontSize: 24,
                                                fontWeight: FontWeight.bold)),
                                        Flexible(
                                            child: SingleChildScrollView(
                                                child: Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                              Expanded(
                                                  child: Column(children: [
                                                const Text('INCHES',
                                                    style: TextStyle(
                                                        color: Colors.white60,
                                                        fontSize: 11)),
                                                grid([
                                                  for (var i = 1; i <= 14; i++)
                                                    '$i',
                                                  '0'
                                                ], false)
                                              ])),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                  child: Column(children: [
                                                const Text('FRACTIONS',
                                                    style: TextStyle(
                                                        color: Colors.white60,
                                                        fontSize: 11)),
                                                grid(_fractions, true)
                                              ])),
                                            ]))),
                                        const SizedBox(height: 5),
                                        Row(children: [
                                          Expanded(
                                              child: key(
                                                  'Cancel',
                                                  () => Navigator.pop(
                                                      dialogContext),
                                                  const ValueKey(
                                                      'box-inch-cancel'))),
                                          const SizedBox(width: 5),
                                          Expanded(
                                              child: key(
                                                  'Clear',
                                                  () => refresh(() {
                                                        input = '';
                                                        fresh = false;
                                                      }),
                                                  const ValueKey(
                                                      'box-inch-clear'))),
                                          const SizedBox(width: 5),
                                          Expanded(
                                              child: OutlinedButton(
                                                  key: const ValueKey(
                                                      'box-inch-done'),
                                                  onPressed: valid
                                                      ? () => Navigator.pop(
                                                          dialogContext, n)
                                                      : null,
                                                  style: OutlinedButton.styleFrom(
                                                      foregroundColor:
                                                          Colors.white,
                                                      backgroundColor:
                                                          const Color(
                                                              0xFF345C48),
                                                      side: const BorderSide(
                                                          color: Colors
                                                              .greenAccent),
                                                      shape: RoundedRectangleBorder(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(5))),
                                                  child: const Text('Done'))),
                                        ]),
                                      ]));
                            })))))));
  }

  Future<void> _expandedFullscreen(bool enabled) async {
    try {
      await const MethodChannel('pipe_and_wire/box_view')
          .invokeMethod<void>('fullscreen', enabled);
    } on MissingPluginException {
      await SystemChrome.setEnabledSystemUIMode(
          enabled ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
    } on PlatformException {
      // The editor remains usable if a platform cannot hide its system bars.
    }
  }

  bool _fileBusy = false;

  Future<void> _layoutFileError(Object error) async {
    if (!mounted) return;
    await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Box Layout file'),
                content: Text(error is FormatException
                    ? error.message.toString()
                    : error is StateError
                        ? error.message.toString()
                        : 'Could not save, open or share the file. Please try again.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('OK'))
                ]));
  }

  Future<void> _shareLayoutFile(BuildContext routeContext,
      {bool expandedView = false}) async {
    if (_fileBusy) return;
    _fileBusy = true;
    try {
      final packet = BoxLayoutFile.create(_captureLayout().toJson());
      await _expandedFullscreen(false);
      try {
        await AppShare.file(
            filename: 'box-layout.pw', contents: packet.encode());
      } finally {
        if (expandedView && mounted && routeContext.mounted)
          await _expandedFullscreen(true);
      }
    } catch (error) {
      await _layoutFileError(error);
    } finally {
      _fileBusy = false;
    }
  }

  Future<void> _openLayoutFile({String? contentsOverride}) async {
    if (_fileBusy) return;
    _fileBusy = true;
    try {
      await _expandedFullscreen(false);
      final contents = contentsOverride ?? await AppShare.openFile();
      if (!mounted || contents == null) return;
      final packet = BoxLayoutFile.decode(contents);
      final item = _BoxLayoutHistoryItem.fromJson(packet.layout);
      final approved = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
                  title: const Text('Open shared box layout?'),
                  content: SizedBox(
                      width: 420,
                      child: SingleChildScrollView(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                            Text(
                                'Width ${item.boxWidth}" • ${item.boxDepthIn == 0 ? 'Auto depth' : 'Depth ${_formatToSixteenth(item.boxDepthIn)}"'}',
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            for (final row in item.rows!)
                              Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                      'Row ${row.id}: ${row.pipes.length} conduits • ${row.type == BoxLayoutConduitType.emt ? 'EMT' : 'RMC'}\n${row.pipes.join(', ')}',
                                      style: const TextStyle(fontSize: 16))),
                            const SizedBox(height: 8),
                            const Text(
                                'Opens an editable copy. Your current completed layout is saved to MR first. Unfinished inputs will be replaced.'),
                          ]))),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(c, false),
                        child: const Text('Cancel')),
                    TextButton(
                        key: const ValueKey('box-file-import-confirm'),
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('Open as new layout'))
                  ]));
      if (approved != true || !mounted) return;
      await _memoryReady;
      if (!mounted) return;
      _saveCurrentToHistory();
      if (_memoryError != null) _persistMemory();
      await _memoryWrites;
      if (_memoryError != null)
        throw StateError(
            'Could not save the current layout. Nothing was imported.');
      if (!mounted) return;
      setState(() {
        _restoreLayout(item);
        _undoStack.clear();
        _historyIndex = -1;
        _mrBadge = null;
        _saveCurrentToHistory();
      });
      await _memoryWrites;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_memoryError == null
              ? 'Shared layout opened and saved to MR 1. Expand Box View to edit.'
              : 'Layout opened, but could not be saved. Keep this file to reopen it.'),
          duration: const Duration(seconds: 8)));
    } catch (error) {
      await _layoutFileError(error);
    } finally {
      _fileBusy = false;
    }
  }

  Future<void> pwAction(PwFileAction action) async {
    switch (action) {
      case PwFileAction.pdf:
        await _printLayout(
            context, (_viewState['showStruts'] as bool?) ?? true);
      case PwFileAction.share:
        await _shareLayoutFile(context);
      case PwFileAction.open:
        await _openLayoutFile();
      case PwFileAction.save:
        await _saveLayoutFile();
      case PwFileAction.recall:
        await _openSavedLayoutFile();
    }
  }

  Future<void> _saveLayoutFile() async {
    if (_fileBusy) return;
    _fileBusy = true;
    try {
      await BoxLayoutStore.save(BoxLayoutFile.create(_captureLayout().toJson()));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Saved in Pipe & Wire. Reopen with PW → Open saved file.')));
    } catch (error) {
      await _layoutFileError(error);
    } finally {
      _fileBusy = false;
    }
  }

  Future<void> _openSavedLayoutFile() async {
    if (_fileBusy) return;
    _fileBusy = true;
    BoxLayoutFile? selected;
    try {
      final files = await BoxLayoutStore.load();
      if (!mounted) return;
      selected = await showDialog<BoxLayoutFile>(
          context: context,
          builder: (dialog) => SimpleDialog(
                title: const Text('Saved Box Layouts'),
                children: [
                  if (files.isEmpty)
                    const Padding(padding: EdgeInsets.all(20), child: Text('No saved layouts yet.')),
                  for (final file in files)
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(dialog, file),
                      child: Text('Box Layout · ${MaterialLocalizations.of(dialog).formatShortDate(file.created.toLocal())} '
                          '${TimeOfDay.fromDateTime(file.created.toLocal()).format(dialog)}'),
                    ),
                ],
              ));
    } catch (error) {
      await _layoutFileError(error);
    } finally {
      _fileBusy = false;
    }
    if (mounted && selected != null) {
      await _openLayoutFile(contentsOverride: selected.encode());
    }
  }

  Future<void> _printLayout(BuildContext routeContext, bool showStruts,
      {bool expandedView = false}) async {
    try {
      _storeActiveRow();
      final measured = _measuredRows;
      final front = measured.map((r) => r.front).reduce(math.max);
      final bytes = await buildBoxLayoutPdf(
          width: _parseInches(_boxWidth),
          depth: _boxDepthIn > 0 ? _boxDepthIn : boxLayoutPreviewDepth(front),
          autoDepth: _boxDepthIn == 0,
          showStruts: showStruts,
          warning: _allRowsWarning(measured, _parseInches(_boxWidth)),
          rows: measured
              .map((r) => BoxPrintRow(
                    id: r.row.id,
                    type:
                        r.row.type == BoxLayoutConduitType.emt ? 'EMT' : 'RMC',
                    sizes: List.of(r.row.pipes),
                    ods: List.of(r.ods),
                    centers: List.of(r.centers),
                    start: r.row.startIn,
                    face: r.face,
                    hasStrut: !r.row.useOffset && r.row.pieces.isNotEmpty,
                    support: r.row.useOffset
                        ? 'Offset height ${_formatToSixteenth(r.row.offsetHeight)}".'
                        : 'Strut: ${_formatToSixteenth(r.face - r.row.startIn)}"${r.row.pieces.length > 1 ? ' total' : ''}.',
                  ))
              .toList());
      if (!mounted || !routeContext.mounted) return;
      await _expandedFullscreen(false);
      if (!mounted || !routeContext.mounted) return;
      try {
        await Navigator.of(routeContext).push(MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => BoxLayoutPrintPreview(bytes: bytes)));
      } finally {
        if (expandedView && mounted && routeContext.mounted)
          await _expandedFullscreen(true);
      }
    } catch (error) {
      if (!routeContext.mounted) return;
      await showDialog<void>(
          context: routeContext,
          builder: (c) => AlertDialog(
                  title: const Text('Could not prepare printout'),
                  content: Text(error is FormatException
                      ? error.message.toString()
                      : 'Please try again.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: const Text('OK'))
                  ]));
    }
  }

  Future<void> _openExpandedBox() async {
    final transform = TransformationController();
    const drawingBottomClearance = 72.0;
    // Enter with a clean width-fitted view; saved layout geometry is unchanged.
    _expandedPipeIndex = 0;
    bool inspect = false, fitWidth = true, focusRow = false;
    bool manualZoom = false;
    bool showCenterline = true, selecting = false;
    final selectedPipes = <int>{};
    var selectionRowId = _rows[_activeRowIndex].id;
    var selectionPipeCount = _pipes.length;
    Set<int> dragSelection = {};
    bool dragStartedInSelection = false;
    double dragDelta = 0;
    bool rowOverview = false;
    bool spacingCenters = (_viewState['spacingCenters'] as bool?) ?? false;
    bool showStruts = (_viewState['showStruts'] as bool?) ?? true;
    int viewportRevision = 0;
    int page = (_activeRowIndex ~/ 2) * 2;
    int viewportTargetRow = _activeRowIndex;
    bool resetViewport = true;
    double? lastCanvasHeight;
    double? workScale = (_viewState['workScale'] as num?)?.toDouble();
    int? dragged;
    int? draggedRow;
    double dragStartY = 0, rowStartBeforeDrag = 0;
    _BoxTopGeometry? dragGeometry;
    List<double>? dragMarks;
    double dragStartX = 0;
    int? pendingRow;
    double? pendingX;
    Size? viewportSize;
    _BoxLayoutHistoryItem? dragBefore;
    void syncView() {
      _viewState = {
        'pipe': _expandedPipeIndex,
        'reference': _depthReference.index,
        'fit': fitWidth,
        'focus': focusRow,
        'inspect': inspect,
        'spacingCenters': spacingCenters,
        'showStruts': showStruts,
        'workScale': workScale,
        'transform': transform.value.storage.toList(),
        'viewport': viewportSize == null
            ? null
            : [viewportSize!.width, viewportSize!.height]
      };
    }

    try {
      await _expandedFullscreen(true);
      if (!mounted) return;
      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: false,
        pageBuilder: (routeContext, _, __) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: const Color(0xFF090A0C),
          ),
          child: ColoredBox(
            color: const Color(0xFF090A0C),
            child: SafeArea(
              child: RotatedBox(
                key: const ValueKey('box-expanded-rotation'),
                quarterTurns: 1,
                child: StatefulBuilder(builder: (context, refresh) {
                  final safeInsets = MediaQuery.paddingOf(routeContext);
                  if (selectionRowId != _rows[_activeRowIndex].id ||
                      selectionPipeCount != _pipes.length) {
                    selecting = false;
                    selectedPipes.clear();
                    selectionRowId = _rows[_activeRowIndex].id;
                    selectionPipeCount = _pipes.length;
                  }
                  void toggleSelection(int index) => refresh(() {
                        selecting = true;
                        inspect = false;
                        if (!selectedPipes.remove(index))
                          selectedPipes.add(index);
                      });
                  String geometryKey(_BoxLayoutHistoryItem item) => jsonEncode([
                        item.boxWidth,
                        item.boxDepthIn,
                        item.wallOffsetIn,
                        item.rows!
                            .map((r) => [
                                  r.id,
                                  r.pipes,
                                  r.space,
                                  r.type.index,
                                  r.startIn,
                                  r.pieces,
                                  r.marks,
                                  r.customCenters,
                                  r.useOffset,
                                  r.offsetHeight,
                                  r.centerPitch
                                ])
                            .toList()
                      ]);
                  void addUndo(_BoxLayoutHistoryItem before) {
                    if (geometryKey(before) == geometryKey(_captureLayout()))
                      return;
                    _undoStack.add(before);
                    if (_undoStack.length > 30) _undoStack.removeAt(0);
                  }

                  void update(VoidCallback action, {bool recordUndo = true}) {
                    final before =
                        recordUndo && !_liveBoxDrag ? _captureLayout() : null;
                    setState(() {
                      action();
                      syncView();
                      _recomputeLayout();
                      if (before != null) addUndo(before);
                    });
                    refresh(() {});
                  }

                  Future<void> distributeBetween() async {
                    if (selectedPipes.length != 2 || dragged != null) return;
                    final endpoints = selectedPipes.toList();
                    final preview = await showBoxDistributionDialog(
                        routeContext,
                        List.of(_centerMarksIn),
                        List.of(_pipeODs),
                        endpoints[0],
                        endpoints[1],
                        _formatToSixteenth);
                    if (preview == null || !mounted || !routeContext.mounted)
                      return;
                    update(() {
                      _importedMarks = List.of(preview.centers);
                      _customCenters = true;
                      _centerPitchIn = null;
                      inspect = false;
                    });
                  }

                  void setCenter(double x) {
                    final index = _expandedPipeIndex,
                        marks = List<double>.of(_centerMarksIn);
                    marks[index] = x;
                    final order = List.generate(_pipes.length, (i) => i)
                      ..sort((a, b) => marks[a].compareTo(marks[b]));
                    final old = List<String>.of(_pipes);
                    _pipes = [for (final i in order) old[i]];
                    _importedMarks = [for (final i in order) marks[i]];
                    _customCenters = true;
                    _centerPitchIn = null;
                    _expandedPipeIndex = order.indexOf(index);
                  }

                  Widget button(String label, VoidCallback? action, {Key? key, IconData? icon, bool active = false, double fontSize = 13, Color? iconColor, double? horizontalPadding}) => Padding(
                      padding: const EdgeInsets.only(right: 5),
                      child: OutlinedButton(
                          key: key,
                          onPressed: action,
                          style: OutlinedButton.styleFrom(
                              minimumSize: Size(
                                  fontSize >= 18 ? 64 : 42,
                                  fontSize >= 18 ? 48 : 36),
                              foregroundColor: Colors.white,
                              backgroundColor: active
                                  ? const Color(0xFF642A2A)
                                  : const Color(0xFF25262A),
                              side: const BorderSide(color: Color(0xFFB53A35)),
                              padding: EdgeInsets.symmetric(
                                  horizontal:
                                      horizontalPadding ?? (fontSize >= 18 ? 10 : 5)),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6))),
                          child: icon == null
                              ? (fontSize >= 18
                                  ? Text(label,
                                      style: TextStyle(
                                          fontSize: fontSize,
                                          fontWeight: FontWeight.bold))
                                  : FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold))))
                              : Icon(icon, size: 20, color: iconColor, semanticLabel: label)));
                  void previewDrag(double localX) {
                    if (dragged == null || dragMarks == null) return;
                    dragDelta = (localX - dragStartX) / dragGeometry!.scale;
                    update(() {
                      _importedMarks = translateBoxConduits(
                          dragMarks!, dragSelection, dragged!, dragDelta);
                      _customCenters = true;
                      _centerPitchIn = null;
                    });
                  }

                  void previewRowDrag(double localY) {
                    if (draggedRow == null) return;
                    final start = rowStartBeforeDrag -
                        (localY - dragStartY) / dragGeometry!.scale;
                    update(() =>
                        _rowStartIn = math.max(0.0, (start * 16).round() / 16));
                  }

                  void finishDrag() {
                    if (draggedRow != null) {
                      _liveBoxDrag = false;
                      update(() {
                        draggedRow = null;
                        resetViewport = true;
                      }, recordUndo: false);
                      if (dragBefore != null) {
                        addUndo(dragBefore!);
                        dragBefore = null;
                      }
                      return;
                    }
                    if (dragged == null) return;
                    final index = dragged!;
                    _liveBoxDrag = false;
                    if (dragDelta.abs() < 1e-9) {
                      refresh(() {
                        selecting = true;
                        selectedPipes
                          ..clear()
                          ..addAll(dragSelection);
                        inspect = false;
                        dragged = null;
                        dragBefore = null;
                      });
                      return;
                    }
                    update(() {
                      final marks = List<double>.of(_centerMarksIn);
                      final order = boxConduitOrder(marks);
                      final old = List<String>.of(_pipes);
                      _pipes = [for (final i in order) old[i]];
                      _importedMarks = [for (final i in order) marks[i]];
                      _customCenters = true;
                      _centerPitchIn = null;
                      _expandedPipeIndex = order.indexOf(index);
                      if (dragStartedInSelection) {
                        selectedPipes
                          ..clear()
                          ..addAll([
                            for (var i = 0; i < order.length; i++)
                              if (dragSelection.contains(order[i])) i,
                          ]);
                      }
                      dragged = null;
                    }, recordUndo: false);
                    if (dragBefore != null) {
                      addUndo(dragBefore!);
                      dragBefore = null;
                    }
                  }

                  Future<void> edit(String field) async {
                    final old = switch (field) {
                      'Width' => _parseInches(_boxWidth),
                      'Depth' => _boxDepthIn,
                      'Centers' => _centerPitchIn ??
                          (_centerMarksIn.length > 1
                              ? _centerMarksIn[1] - _centerMarksIn[0]
                              : _parseInches(_space)),
                      'Support start' => _rowStartIn,
                      'Wall offset' => _wallToBoxBackIn,
                      _ => _parseInches(_space)
                    };
                    final value = await _expandedNumber(
                        field == 'Depth'
                            ? 'Box depth (0 = AUTO preview)'
                            : field == 'Support start'
                                ? 'Row ${_rows[_activeRowIndex].id} start from box back'
                                : '$field (inches)',
                        old,
                        allowZero: field != 'Width' && field != 'Centers');
                    if (value == null || !mounted || !routeContext.mounted)
                      return;
                    update(() {
                      switch (field) {
                        case 'Width':
                          _resizeExpandedBoxWidth(value);
                        case 'Depth':
                          _boxDepthIn = value;
                        case 'Centers':
                          _centerPitchIn = value;
                          _customCenters = false;
                          _importedMarks = null;
                        case 'Support start':
                          _rowStartIn = value;
                        case 'Wall offset':
                          _wallToBoxBackIn = value;
                        default:
                          _space = _formatToSixteenth(value);
                          _importedMarks = null;
                          _customCenters = false;
                          _centerPitchIn = null;
                      }
                    });
                  }

                  Future<void> struts() async {
                    await showGeneralDialog<void>(
                        context: context,
                        pageBuilder: (dialogContext, _, __) => SafeArea(
                            child: RotatedBox(
                                quarterTurns: 1,
                                child: Center(
                                    child: Material(
                                        color: const Color(0xFF19191D),
                                        borderRadius: BorderRadius.circular(10),
                                        child: SizedBox(
                                            width: 440,
                                            child: StatefulBuilder(builder:
                                                (context, dialogRefresh) {
                                              void change(
                                                      VoidCallback action) =>
                                                  dialogRefresh(
                                                      () => update(action));
                                              return Padding(
                                                  padding:
                                                      const EdgeInsets.all(12),
                                                  child: Column(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Row(
                                                            mainAxisAlignment:
                                                                MainAxisAlignment
                                                                    .center,
                                                            children: [
                                                              button(
                                                                  'Strut',
                                                                  () => change(() =>
                                                                      _useOffset =
                                                                          false),
                                                                  active:
                                                                      !_useOffset,
                                                                  key: const ValueKey(
                                                                      'box-expanded-support-strut')),
                                                              button(
                                                                  'Offset',
                                                                  () => change(() =>
                                                                      _useOffset =
                                                                          true),
                                                                  active:
                                                                      _useOffset,
                                                                  key: const ValueKey(
                                                                      'box-expanded-support-offset')),
                                                            ]),
                                                        if (_useOffset) ...[
                                                          button(
                                                              'Offset height ${_formatToSixteenth(_offsetHeightIn)}\u2033',
                                                              () async {
                                                            final n = await _expandedNumber(
                                                                'Offset height above this row start',
                                                                _offsetHeightIn,
                                                                allowZero:
                                                                    true);
                                                            if (n != null &&
                                                                mounted)
                                                              change(() =>
                                                                  _offsetHeightIn =
                                                                      n);
                                                          },
                                                              key: const ValueKey(
                                                                  'box-expanded-offset-height')),
                                                          const Text(
                                                              'Center = row start + offset height + half pipe OD',
                                                              style: TextStyle(
                                                                  color: Colors
                                                                      .white70,
                                                                  fontSize:
                                                                      15)),
                                                        ] else ...[
                                                          const SizedBox(
                                                              height: 8),
                                                          Row(
                                                              mainAxisAlignment:
                                                                  MainAxisAlignment
                                                                      .center,
                                                              children: [
                                                                for (final d in [
                                                                  .875,
                                                                  1.625
                                                                ])
                                                                  button(
                                                                      '${_formatToSixteenth(d)}\u2033',
                                                                      () => change(() =>
                                                                          _strutDepthIn =
                                                                              d),
                                                                      active:
                                                                          _strutDepthIn ==
                                                                              d,
                                                                      key: ValueKey(
                                                                          'box-expanded-strut-depth-$d'))
                                                              ]),
                                                          Row(
                                                              mainAxisAlignment:
                                                                  MainAxisAlignment
                                                                      .center,
                                                              children: [
                                                                button(
                                                                    'Remove selected size',
                                                                    _selectedStrutCount ==
                                                                            0
                                                                        ? null
                                                                        : () => change(
                                                                            _removeSelectedStrut),
                                                                    key: const ValueKey(
                                                                        'box-expanded-strut-minus'),
                                                                    icon: Icons
                                                                        .remove),
                                                                Padding(
                                                                    padding: const EdgeInsets
                                                                        .symmetric(
                                                                        horizontal:
                                                                            16),
                                                                    child: Text(
                                                                        '$_selectedStrutCount',
                                                                        key: const ValueKey(
                                                                            'box-expanded-strut-count'),
                                                                        style: const TextStyle(
                                                                            color: Colors
                                                                                .white,
                                                                            fontSize:
                                                                                23,
                                                                            fontWeight:
                                                                                FontWeight.bold))),
                                                                button(
                                                                    'Add selected size',
                                                                    () => change(() =>
                                                                        _strutPieces.add(
                                                                            _strutDepthIn)),
                                                                    key: const ValueKey(
                                                                        'box-expanded-strut-plus'),
                                                                    icon: Icons
                                                                        .add),
                                                              ]),
                                                          Text(
                                                              _strutPieces
                                                                      .isEmpty
                                                                  ? 'No strut'
                                                                  : _strutPieces
                                                                      .map((d) =>
                                                                          '${_formatToSixteenth(d)}\u2033')
                                                                      .join(
                                                                          ' + '),
                                                              style: const TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize:
                                                                      17)),
                                                          Text(
                                                              'Total ${_formatToSixteenth(_strut.projectionIn)}\u2033',
                                                              key: const ValueKey(
                                                                  'box-expanded-strut-total'),
                                                              style: const TextStyle(
                                                                  color: Colors
                                                                      .greenAccent,
                                                                  fontSize: 20,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold)),
                                                        ],
                                                        button(
                                                            'Row starts ${_formatToSixteenth(_rowStartIn)}\u2033 from box back',
                                                            () async {
                                                          Navigator.pop(
                                                              dialogContext);
                                                          await edit(
                                                              'Support start');
                                                        },
                                                            key: const ValueKey(
                                                                'box-expanded-strut-start')),
                                                        button(
                                                            'Done',
                                                            () => Navigator.pop(
                                                                dialogContext),
                                                            key: const ValueKey(
                                                                'box-expanded-strut-done')),
                                                      ]));
                                            })))))));
                  }

                  Future<String?> choose(
                          List<(String, String, String, bool)> choices) =>
                      showGeneralDialog<String>(
                        context: context,
                        pageBuilder: (menuContext, _, __) => SafeArea(
                          child: RotatedBox(
                            quarterTurns: 1,
                            child: Center(
                                child: Material(
                              color: const Color(0xFF19191D),
                              borderRadius: BorderRadius.circular(8),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                    maxWidth: 400, maxHeight: 320),
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                            child: SingleChildScrollView(
                                          child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                for (final item in choices
                                                    .where((item) => item.$4))
                                                  SizedBox(
                                                      width: double.infinity,
                                                      child: button(
                                                          item.$2,
                                                          () => Navigator.pop(
                                                              menuContext,
                                                              item.$1),
                                                          key:
                                                              ValueKey(item.$3),
                                                          fontSize: 18)),
                                              ]),
                                        )),
                                        SizedBox(
                                            width: double.infinity,
                                            child: button(
                                                'Cancel',
                                                () =>
                                                    Navigator.pop(menuContext),
                                                key: const ValueKey(
                                                    'box-expanded-menu-cancel'),
                                                fontSize: 18)),
                                      ]),
                                ),
                              ),
                            )),
                          ),
                        ),
                      );
                  Future<void> showTips() => showGeneralDialog<void>(
                      context: context,
                      pageBuilder: (tipsContext, _, __) => SafeArea(
                          child: RotatedBox(
                              quarterTurns: 1,
                              child: Center(
                                  child: Material(
                                      key: const ValueKey('box-expanded-tips'),
                                      color: const Color(0xFF19191D),
                                      borderRadius: BorderRadius.circular(10),
                                      child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                              maxWidth: 680,
                                              maxHeight: double.infinity),
                                          child: Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                      14, 4, 8, 10),
                                              child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(children: [
                                                      const Expanded(
                                                          child: Text(
                                                              'Show tips',
                                                              style: TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize: 19,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold))),
                                                      IconButton(
                                                          key: const ValueKey(
                                                              'box-expanded-tips-close'),
                                                          tooltip: 'Hide tips',
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  tipsContext),
                                                          icon: const Icon(
                                                              Icons.close,
                                                              color:
                                                                  Colors.white))
                                                    ]),
                                                    const Flexible(
                                                        child:
                                                            SingleChildScrollView(
                                                                child: Text(
                                                                    "MEASURE\nTop marks measure from the left edge of the box to each pipe's center. Use 'Spacing' to show center-to-center distances instead, or change the gap.\n\nEach green bottom mark measures from the back of the box to the center of the pipe above it, including the strut or offset and half the pipe's outside diameter. If the support is moved away from the box back, that distance is included too.\n\nTap a pipe to see its measurement on the side. 'From' changes the depth reference to box back, strut face or wall.\n\n"
                                                                    "EDIT\nTap a pipe to change its size or remove it using the bottom strip. Hold and drag it sideways to move it; its center measurement updates to the nearest 1/16 inch. Other pipes stay fixed.\n\nTap empty space beside the pipes, then choose a size to add a pipe at the circle-plus marker. 'X' in the strip lets you enter an exact center position. 'Undo' restores changes. 'Change gap' evenly re-spaces the whole selected row, replacing manual positions.\n\n"
                                                                    "GROUP MOVE\nLong-press and release a pipe, or tap 'Select', to show checkboxes. Check the pipes you want, then drag any selected pipe to move the group. Their spacing stays fixed. 'Done selecting' hides the checkboxes without closing the drawing.\n\n"
                                                                    "DISTRIBUTE BETWEEN\nSelect two endpoint pipes and tap 'Distribute Between'. Choose equal clear gaps or equal center-to-center spacing for the pipes between them. The endpoints and pipes outside them stay fixed. 'Apply' keeps the preview; 'Cancel' changes nothing. 'Undo' restores the previous positions. If pipes overlap, spread the endpoints farther apart or try the other spacing option.\n\n"
                                                                    "CENTERLINE\nThe dotted line and C/L symbol mark the middle of the box. Open the Strut menu to show or hide it.\n\n"
                                                                    "STRUT & ROWS\nTap a strut to select its row. Hold and drag the strut up or down to move that row. 'Row start' is the distance from the box back to the back of that row's support.\n\nUse 'Strut' for view and support-size options. Use 'Row' to add or switch rows. 'Match centers to previous row' aligns corresponding pipes; both rows need the same pipe count.\n\n"
                                                                    "VIEW & FIT\nTap the view button to switch between Fit width and Scroll view. Scroll view gives you a larger working view; pinch to zoom. Scroll to reach other rows or the box top. 'Focus selected row' hides other rows; 'Show all rows' brings them back. Tap the measurement icon to cycle the depth reference. AUTO depth grows with the layout; enter an actual depth to check the box size.\n\n"
                                                                    "SAVE / SHARE\n'Done' saves all rows to MR 1 and returns to results. 'Start New Box' saves before clearing. Tap 'MR' to reopen. 'PW' offers a PDF or an editable .pw file. To open a received .pw file, choose Pipe & Wire; if mail shows a preview, use Share → Pipe & Wire. 'Open .pw file' opens a saved copy.\n\n"
                                                                    "WARNINGS\nAmber messages flag overlap, overflow or close spacing. The suggested 1-inch pipe gap is optional. 'Increase gap to 1 inch' adjusts it; 'Undo' restores your spacing.\n\nRMC layouts also check Eaton Myers reference center spacing through 4 inches. 'Increase spacing' applies that allowance. Grounding bushings may need more room for the lug. The Myers allowance is not required for ordinary lockrings and does not verify other fittings or tool access.",
                                                                    style: TextStyle(
                                                                        color: Colors
                                                                            .white,
                                                                        fontSize:
                                                                            17,
                                                                        height:
                                                                            1.35)))),
                                                    HelpVideoActions(
                                                        screen: 'Box Layout',
                                                        onClose: () => Navigator.pop(tipsContext)),
                                                  ]))))))));

                  final rows = _measuredRows;
                  page = page.clamp(0, ((_rows.length - 1) ~/ 2) * 2);
                  // Retain every row in one continuous, pannable canvas.
                  final visible = [
                    for (var r = 0; r < rows.length; r++)
                      if (!focusRow || r == _activeRowIndex) r
                  ];
                  final width = _parseInches(_boxWidth);
                  final depth = _boxDepthIn > 0
                      ? _boxDepthIn
                      : boxLayoutPreviewDepth(
                          rows.map((r) => r.front).reduce(math.max));
                  final centers = <double>[],
                      ods = <double>[],
                      depths = <double>[],
                      labels = <String>[];
                  final rowIndices = <int>[], pipeIndices = <int>[];
                  for (final r in visible) {
                    for (var i = 0; i < rows[r].ods.length; i++) {
                      centers.add(rows[r].centers[i]);
                      ods.add(rows[r].ods[i]);
                      depths.add(rows[r].face + rows[r].ods[i] / 2);
                      labels.add(
                          '${_formatToSixteenth(_parseInches(rows[r].row.pipes[i]))}\u2033');
                      rowIndices.add(r);
                      pipeIndices.add(i);
                    }
                  }
                  final selected = pendingRow != null
                      ? -1
                      : rowIndices.indexWhere((r) => r == _activeRowIndex) +
                          _expandedPipeIndex;
                  final pipeWarning = _allRowsWarning(rows, width);
                  final fittingWarning = _fittingAdvisory(rows);
                  final myersIssue = _myersIssue(rows);
                  final gapIssue = pipeWarning?.contains('suggested 1') == true
                      ? _closeGapIssue(rows)
                      : null;
                  final spacingIssue = myersIssue ?? gapIssue;
                  final warning = pipeWarning == null
                      ? fittingWarning
                      : fittingWarning == null
                          ? pipeWarning
                          : pipeWarning.contains('overlap') ||
                                  pipeWarning.contains('width') ||
                                  pipeWarning.contains('depth')
                              ? pipeWarning
                              : '$pipeWarning. $fittingWarning';
                  final referenceLabel = switch (_depthReference) {
                    _BoxDepthReference.boxBack => 'BOX BACK',
                    _BoxDepthReference.strutFace =>
                      _useOffset ? 'OFFSET FACE' : 'STRUT FACE',
                    _BoxDepthReference.wall => 'WALL'
                  };
                  return Material(
                      key: const ValueKey('box-expanded-view'),
                      color: const Color(0xFF090A0C),
                      child: Column(children: [
                        SizedBox(
                          key: const ValueKey('box-expanded-toolbar'),
                          height: 44,
                          child: OutlinedButtonTheme(
                            data: const OutlinedButtonThemeData(
                              style: ButtonStyle(
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                            child: Row(children: [
                              const SizedBox(width: 8),

                              Expanded(child: button('Strut', () async {
                                    final choice = await choose([
                                      (
                                        'strut',
                                        'Strut View',
                                        'box-strut-view',
                                        true
                                      ),
                                      ('box', 'Box View', 'box-box-view', true),
                                      (
                                        'setup',
                                        'Strut Setup',
                                        'box-strut-menu-setup',
                                        true
                                      ),
                                      (
                                        'centerline',
                                        showCenterline ? 'Hide centerline' : 'Show centerline',
                                        'box-expanded-centerline',
                                        true
                                      ),
                                    ]);
                                    if (choice == null || !mounted) return;
                                    if (choice == 'setup') {
                                      await struts();
                                    } else if (choice == 'centerline') {
                                      refresh(() => showCenterline = !showCenterline);
                                    } else {
                                      refresh(
                                          () => showStruts = choice == 'strut');
                                      syncView();
                                    }
                                  },
                                      active: showStruts,
                                      key: const ValueKey(
                                          'box-struts-visibility'))),
                              Expanded(child: button(
                                  'Width ${_formatToSixteenth(width)}\u2033',
                                  () => edit('Width'),
                                  key: const ValueKey(
                                      'box-expanded-width'))),
                              Expanded(child: button(
                                  'Depth ${_formatToSixteenth(depth)}\u2033',
                                  () => edit('Depth'),
                                  key: const ValueKey(
                                      'box-expanded-depth'))),
                              Expanded(child: GestureDetector(
                                  onLongPress: () => edit('Gap'),
                                  child: button('Spacing \u25be',
                                      () async {
                                    final choice = await choose([
                                      (
                                        'gap',
                                        'Change gap: ${_formatToSixteenth(_parseInches(_space))}\u2033',
                                        'box-spacing-edit-gap',
                                        true
                                      ),
                                      (
                                        'left',
                                        '${!spacingCenters ? '\u2713 ' : ''}Show measurements from left edge',
                                        'box-spacing-left',
                                        true
                                      ),
                                      (
                                        'centers',
                                        '${spacingCenters ? '\u2713 ' : ''}Show center-to-center',
                                        'box-spacing-centers',
                                        true
                                      ),
                                    ]);
                                    if (choice == null || !mounted)
                                      return;
                                    if (choice == 'gap') {
                                      await edit('Gap');
                                    } else {
                                      refresh(() => spacingCenters =
                                          choice == 'centers');
                                    }
                                  },
                                      key: const ValueKey(
                                          'box-expanded-spacing-mode')))),
                              Expanded(child: button(
                                      'Row ${_rows[_activeRowIndex].id} \u25be',
                                      () async {
                                    final choice = await choose([
                                      (
                                        'add',
                                        '+ Add row (copy selected)',
                                        'box-row-add',
                                        true
                                      ),
                                      (
                                        'focus',
                                        focusRow
                                            ? 'Show all rows'
                                            : 'Focus selected row',
                                        'box-expanded-focus',
                                        true
                                      ),
                                      (
                                        'strut',
                                        _useOffset
                                            ? 'Offset setup'
                                            : 'Strut setup',
                                        'box-expanded-strut',
                                        true
                                      ),
                                      (
                                        'start',
                                        'Row start ${_formatToSixteenth(_rowStartIn)}\u2033',
                                        'box-expanded-row-start',
                                        true
                                      ),
                                      (
                                        'match',
                                        'Match centers to previous row',
                                        'box-row-match',
                                        _activeRowIndex > 0 &&
                                            _pipes.length ==
                                                _rows[_activeRowIndex -
                                                        1]
                                                    .pipes
                                                    .length
                                      ),
                                      (
                                        'switch',
                                        'Switch row \u25b8',
                                        'box-row-switch',
                                        _rows.length > 1
                                      ),
                                      (
                                        'remove',
                                        'Remove selected row',
                                        'box-row-remove',
                                        _rows.length > 1
                                      ),
                                      if (_rows.length > 2) ...[
                                        ('previous', 'Previous rows',
                                            'box-rows-previous', page > 0),
                                        ('next', 'Next rows', 'box-rows-next',
                                            page + 2 < _rows.length),
                                      ],

                                    ]);
                                    if (choice == null || !mounted)
                                      return;
                                    if (choice == 'previous' || choice == 'next') {
                                      refresh(() {
                                        page += choice == 'next' ? 2 : -2;
                                        viewportTargetRow = page;
                                        inspect = false;
                                        pendingRow = null;
                                        pendingX = null;
                                        resetViewport = true;
                                      });
                                      return;
                                    }

                                    if (choice == 'switch') {
                                      final selectedRow = await choose([
                                        for (var r = 0;
                                            r < _rows.length;
                                            r++)
                                          (
                                            '$r',
                                            'Row ${_rows[r].id}',
                                            'box-row-${_rows[r].id}',
                                            true
                                          ),
                                      ]);
                                      if (selectedRow == null ||
                                          !mounted) return;
                                      update(() {
                                        _selectRow(
                                            int.parse(selectedRow));
                                        viewportTargetRow =
                                            _activeRowIndex;
                                        page =
                                            (_activeRowIndex ~/ 2) * 2;
                                        inspect = false;
                                        pendingRow = null;
                                        pendingX = null;
                                        resetViewport = true;
                                      });
                                      return;
                                    }
                                    if (choice == 'strut') {
                                      await struts();
                                      return;
                                    }
                                    if (choice == 'start') {
                                      await edit('Support start');
                                      return;
                                    }
                                    if (choice == 'focus') {
                                      refresh(() {
                                        focusRow = !focusRow;
                                        rowOverview = false;
                                        viewportTargetRow =
                                            _activeRowIndex;
                                        inspect = false;
                                        pendingRow = null;
                                        pendingX = null;
                                        resetViewport = true;
                                      });
                                      return;
                                    }
                                    double? newRowStart;
                                    if (choice == 'add') {
                                      final suggested = _measuredRows
                                              .map((r) => r.front)
                                              .reduce(math.max) +
                                          1;
                                      newRowStart = await _expandedNumber(
                                          _useOffset
                                              ? 'New row start from box back'
                                              : 'New strut start from box back',
                                          suggested,
                                          allowZero: true);
                                      if (newRowStart == null ||
                                          !mounted) return;
                                    }
                                    update(() {
                                      if (choice == 'add') {
                                        // Keep horizontal scale stable; reach new rows by vertical pan.
                                        rowOverview = false;
                                        focusRow = false;
                                        _addRow();
                                        _rowStartIn = newRowStart!;
                                      } else if (choice == 'match') {
                                        _importedMarks = List.of(
                                            _measuredRows[
                                                    _activeRowIndex - 1]
                                                .centers);
                                        _customCenters = true;
                                        _centerPitchIn = null;
                                      } else if (choice == 'remove') {
                                        workScale = null;
                                        _rows.removeAt(_activeRowIndex);
                                        _loadRow(math.min(
                                            _activeRowIndex,
                                            _rows.length - 1));
                                      } else {
                                        _selectRow(int.parse(choice));
                                      }
                                      page = (_activeRowIndex ~/ 2) * 2;
                                      viewportTargetRow =
                                          _activeRowIndex;
                                      inspect = false;
                                      pendingRow = null;
                                      pendingX = null;

                                      resetViewport = true;
                                    });
                                  },
                                      key: const ValueKey(
                                          'box-expanded-rows'))),
                              Expanded(
                                child: Tooltip(
                                  message: fitWidth
                                      ? 'Switch to Scroll view'
                                      : 'Switch to Fit width',
                                  child: button(
                                    fitWidth ? 'Fit width' : 'Scroll view',
                                    () => refresh(() {
                                      fitWidth = !fitWidth;
                                      if (fitWidth) {
                                        focusRow = false;
                                      } else {
                                        viewportTargetRow = _activeRowIndex;
                                      }
                                      rowOverview = false;
                                      inspect = false;
                                      pendingRow = null;
                                      pendingX = null;
                                      resetViewport = true;
                                    }),
                                    active: !fitWidth,
                                    key: const ValueKey('box-expanded-view-mode'),
                                  ),
                                ),
                              ),

                              Expanded(child: button(
                                  'Select',
                                  () => refresh(() {
                                        selecting = !selecting;
                                        selectedPipes.clear();
                                        if (selecting &&
                                            _pipes.isNotEmpty) {
                                          selectedPipes.add(
                                              _expandedPipeIndex);
                                        }
                                        inspect = false;
                                      }),
                                  active: selecting,
                                  key: const ValueKey(
                                      'box-expanded-select'))),
                              Tooltip(
                                message: 'Measure from $referenceLabel',
                                child: button(
                                  'Measure from $referenceLabel',
                                  () => refresh(() {
                                    final references = _BoxDepthReference.values;
                                    _depthReference = references[
                                        (_depthReference.index + 1) % references.length];
                                  }),
                                  key: const ValueKey('box-expanded-reference'),
                                  icon: Icons.height,
                                ),
                              ),

                              button('Undo', () {
                                    if (_undoStack.isEmpty) return;
                                    update(() {
                                      _restoreLayout(_undoStack.removeLast());
                                      selecting = false;
                                      selectedPipes.clear();
                                      inspect = false;
                                      pendingRow = null;
                                      pendingX = null;
                                      resetViewport = true;
                                    }, recordUndo: false);
                                  },
                                      key: const ValueKey('box-expanded-undo'),
                                      icon: Icons.undo),
                              Tooltip(
                                message: 'Done',
                                child: button(
                                  'Done',
                                  () => Navigator.pop(routeContext),
                                  key: const ValueKey('box-expanded-close'),
                                  icon: Icons.check,
                                ),
                              ),

                              PwFileButton(
                                    key: const ValueKey('box-expanded-print'),
                                    actions: const {PwFileAction.pdf, PwFileAction.share},
                                    onSelected: (action) async {
                                      if (action == PwFileAction.pdf) {
                                        await _printLayout(routeContext, showStruts,
                                            expandedView: true);
                                      } else {
                                        syncView();
                                        await _shareLayoutFile(routeContext,
                                            expandedView: true);
                                      }
                                    },
                                  ),
                              Padding(
                                  padding: const EdgeInsets.only(right: 5),
                                  child: SwirlingHelpButton(
                                      key:
                                          const ValueKey('box-expanded-help'),
                                      tooltip: 'Box Layout help',
                                      onPressed: showTips,
                                      child: const Icon(Icons.info_outline,
                                          color: Colors.white))),
                              const SizedBox(width: 12),
                            ]),
                          ),
                        ),
                        Expanded(child: LayoutBuilder(builder: (context, c) {
                          viewportSize = Size(c.maxWidth, c.maxHeight);
                          // Width determines drawing scale. Unused box depth must not
                          // shrink the conduit rows; additional rows scroll vertically.
                          var minX = 0.0, maxX = width;
                          for (var i = 0; i < ods.length; i++) {
                            minX = math.min(minX, centers[i] - ods[i] / 2);
                            maxX = math.max(maxX, centers[i] + ods[i] / 2);
                          }
                          final widthScale =
                              math.max(.01, (c.maxWidth - 144) / (maxX - minX));
                          double minGap = double.infinity;
                          for (final r in visible) {
                            final marks = List<double>.of(rows[r].centers)
                              ..sort();
                            for (var i = 1; i < marks.length; i++) {
                              if (marks[i] - marks[i - 1] > 0)
                                minGap =
                                    math.min(minGap, marks[i] - marks[i - 1]);
                            }
                          }
                          final readableScale = minGap.isFinite
                              ? math.min(100.0, 76 / minGap)
                              : 40.0;
                          workScale ??= math.max(
                              widthScale, math.max(32.0, readableScale));
                          final singleRow = visible.length == 1;
                          final targetRow = rows[
                              math.min(viewportTargetRow, rows.length - 1)];
                          final front = visible
                                  .map((r) => rows[r].front)
                                  .reduce(math.max) +
                              .9;
                          final scale = rowOverview
                              ? math.max(
                                  .01,
                                  math.min(
                                      widthScale,
                                      (c.maxHeight - drawingBottomClearance - 52) /
                                          (front + _wallToBoxBackIn)))
                              : fitWidth
                                  ? widthScale
                                  : math.max(widthScale, workScale!);
                          final canvasWidth =
                              dragged != null || draggedRow != null
                                  ? dragGeometry!.size.width
                                  : math.max(
                                      c.maxWidth, (maxX - minX) * scale + 144);
                          // Include the entered box top, not just the conduit assembly.
                          // Otherwise a deep box is painted above the pannable canvas.
                          final drawingDepth = math.max(depth, front);
                          final verticalScroll = !singleRow ||
                              (drawingDepth + _wallToBoxBackIn) * scale + drawingBottomClearance + 72 >
                                  c.maxHeight;
                          final canvasHeight =
                              dragged != null || draggedRow != null
                                  ? dragGeometry!.size.height
                                  : verticalScroll
                                      ? math.max(
                                          c.maxHeight,
                                          (drawingDepth + _wallToBoxBackIn) *
                                                  scale +
                                              drawingBottomClearance + 72)
                                      : c.maxHeight;
                          final base =
                              canvasHeight - drawingBottomClearance - _wallToBoxBackIn * scale;
                          // The dialog rotates clockwise, so the portrait
                          // top and bottom safe insets become left and right.
                          final centerOffset = fitWidth || rowOverview
                              ? ((safeInsets.bottom - safeInsets.top) / 2)
                                  .clamp(-36.0, 36.0)
                                  .toDouble()
                              : 0.0;

                          final geometry = _BoxTopGeometry(
                              Size(canvasWidth, canvasHeight),
                              width,
                              depth,
                              rows[_activeRowIndex].face,
                              centers,
                              ods,
                              depths: depths,
                              wallOffset: _wallToBoxBackIn,
                              lockScale: (dragged != null || draggedRow != null)
                                  ? dragGeometry!.scale
                                  : scale,
                              lockOrigin: dragged != null || draggedRow != null
                                  ? Offset(dragGeometry!.box.left,
                                      dragGeometry!.y(0))
                                  : Offset(
                                      (canvasWidth - (maxX - minX) * scale) /
                                              2 -
                                          minX * scale + centerOffset,
                                      base));
                          final previousHeight = lastCanvasHeight;
                          lastCanvasHeight = canvasHeight;
                          if (resetViewport || previousHeight != canvasHeight) {
                            resetViewport = false;
                            manualZoom = false;
                            final first = geometry
                                .center(rowIndices.indexOf(_activeRowIndex));
                            final leftEdge = first.dx -
                                ods[rowIndices.indexOf(_activeRowIndex)] *
                                    geometry.scale /
                                    2;
                            final shiftX = fitWidth
                                ? 0.0
                                : -(leftEdge - 72)
                                    .clamp(0.0, canvasWidth - c.maxWidth)
                                    .toDouble();
                            final shift = !verticalScroll
                                ? 0.0
                                : (c.maxHeight -
                                        drawingBottomClearance -
                                        geometry.y(math.max(
                                            0, targetRow.row.startIn - .3)))
                                    .clamp(c.maxHeight - canvasHeight, 0.0)
                                    .toDouble();
                            final revision = ++viewportRevision;
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted &&
                                  routeContext.mounted &&
                                  revision == viewportRevision)
                                transform.value =
                                    Matrix4.translationValues(shiftX, shift, 0);
                            });
                          }
                          final painter = _BoxTopPainter(
                              geometry,
                              labels,
                              selected,
                              _strutDepthIn,
                              _strutCount,
                              _boxDepthIn == 0,
                              _depthFromStrut,
                              _formatToSixteenth,
                              Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.fontFamily,
                              overview: fitWidth || rowOverview,
                              visibleBounds: () => Rect.fromPoints(
                                  transform.toScene(Offset.zero),
                                  transform.toScene(
                                      Offset(c.maxWidth, c.maxHeight))),
                              repaint: transform,
                              activeRow: _activeRowIndex,
                              pendingCenter: pendingX == null
                                  ? null
                                  : Offset(
                                      geometry.box.left +
                                          pendingX! * geometry.scale,
                                      geometry.y(
                                          rows[pendingRow!].face + .922 / 2)),
                              pendingRadius: .922 * geometry.scale / 2,
                              centerDistances: spacingCenters,
                              showStruts: showStruts,
                              showCenterline: showCenterline,
                              viewZoom: () =>
                                  transform.value.getMaxScaleOnAxis(),
                              groupSelected: {
                                if (selecting)
                                  for (var i = 0; i < pipeIndices.length; i++)
                                    if (rowIndices[i] == _activeRowIndex &&
                                        selectedPipes.contains(pipeIndices[i]))
                                      i,
                              },
                              selectionMode: selecting,
                              rows: rows,
                              reference: _depthReference,
                              rowIndices: rowIndices,
                              pipeIndices: pipeIndices);
                          return Stack(fit: StackFit.expand, children: [
                            ClipRect(
                              child: InteractiveViewer(
                                  transformationController: transform,
                                  constrained: false,
                                  panAxis: !verticalScroll
                                      ? PanAxis.horizontal
                                      : fitWidth && !manualZoom
                                          ? PanAxis.vertical
                                          : PanAxis.aligned,
                                  onInteractionUpdate: (_) {
                                    final zoomed =
                                        (transform.value.getMaxScaleOnAxis() -
                                                    1)
                                                .abs() >
                                            .001;
                                    if (manualZoom != zoomed)
                                      refresh(() => manualZoom = zoomed);
                                    if (!verticalScroll) {
                                      final z =
                                          transform.value.getMaxScaleOnAxis();
                                      final y = (c.maxHeight - drawingBottomClearance) * (1 - z);
                                      if ((transform.value.entry(1, 3) - y)
                                              .abs() >
                                          .01) {
                                        final fixed = transform.value.clone()
                                          ..setEntry(1, 3, y);
                                        transform.value = fixed;
                                      }
                                    }
                                  },
                                  onInteractionEnd: (_) {
                                    final bottom = transform.toScene(Offset(
                                        c.maxWidth / 2, c.maxHeight - 32));
                                    final depthAtBottom =
                                        (geometry.y(0) - bottom.dy) /
                                            geometry.scale;
                                    var nearest = 0;
                                    for (var r = 1; r < rows.length; r++) {
                                      if ((rows[r].row.startIn - depthAtBottom)
                                              .abs() <
                                          (rows[nearest].row.startIn -
                                                  depthAtBottom)
                                              .abs()) nearest = r;
                                    }
                                    refresh(() => page = (nearest ~/ 2) * 2);
                                    syncView();
                                    _saveCurrentToHistory();
                                  },
                                  alignment: Alignment.topLeft,
                                  minScale: .6,
                                  maxScale: 5,
                                  boundaryMargin: EdgeInsets.zero,
                                  child: SizedBox(
                                      width: canvasWidth,
                                      height: canvasHeight,
                                      child: RawGestureDetector(
                                          gestures: {
                                            if (selecting)
                                              _BoxGroupPanRecognizer:
                                                  GestureRecognizerFactoryWithHandlers<
                                                          _BoxGroupPanRecognizer>(
                                                      () =>
                                                          _BoxGroupPanRecognizer(),
                                                      (recognizer) {
                                                recognizer
                                                  ..gestureSettings =
                                                      const DeviceGestureSettings(
                                                          touchSlop: 2)
                                                  ..dragStartBehavior =
                                                      DragStartBehavior.down
                                                  ..canStart = (position) {
                                                    final hit =
                                                        geometry.hit(position);
                                                    return hit != null &&
                                                        rowIndices[hit] ==
                                                            _activeRowIndex &&
                                                        selectedPipes.contains(
                                                            pipeIndices[hit]);
                                                  }
                                                  ..onStart = (d) {
                                                    final hit = geometry
                                                        .hit(d.localPosition);
                                                    if (hit == null) return;
                                                    dragged = pipeIndices[hit];
                                                    dragStartedInSelection =
                                                        true;
                                                    dragSelection =
                                                        Set.of(selectedPipes);
                                                    dragDelta = 0;
                                                    dragGeometry = geometry;
                                                    dragStartX =
                                                        d.localPosition.dx;
                                                    dragBefore =
                                                        _captureLayout();
                                                    dragMarks =
                                                        List.of(_centerMarksIn);
                                                    _liveBoxDrag = true;
                                                    refresh(() {
                                                      _expandedPipeIndex =
                                                          pipeIndices[hit];
                                                    });
                                                  }
                                                  ..onUpdate = ((d) =>
                                                      previewDrag(
                                                          d.localPosition.dx))
                                                  ..onEnd =
                                                      ((_) => finishDrag())
                                                  ..onCancel = finishDrag;
                                              }),
                                          },
                                          child: GestureDetector(
                                            key: const ValueKey(
                                                'box-expanded-drawing'),
                                            behavior: HitTestBehavior.opaque,
                                            dragStartBehavior:
                                                DragStartBehavior.down,
                                            onTapUp: (d) {
                                              if (rows[_activeRowIndex]
                                                          .row
                                                          .startIn >
                                                      0 &&
                                                  painter
                                                      .rowStartLabelRect(
                                                          _activeRowIndex)
                                                      .contains(
                                                          d.localPosition)) {
                                                edit('Support start');
                                                return;
                                              }

                                              // Support selection is separate from pipe editing.
                                              for (final r in showStruts
                                                  ? visible
                                                  : <int>[]) {
                                                final row = rows[r];
                                                final band = Rect.fromLTRB(
                                                    geometry.box.left,
                                                    geometry.y(row.face) - 3,
                                                    geometry.box.right,
                                                    geometry.y(
                                                            row.row.startIn) +
                                                        3);
                                                if (band.contains(
                                                    d.localPosition)) {
                                                  update(() {
                                                    _selectRow(r);
                                                    viewportTargetRow = r;
                                                    _expandedPipeIndex = 0;
                                                    inspect = false;
                                                    pendingRow = null;
                                                    pendingX = null;
                                                  }, recordUndo: false);
                                                  return;
                                                }
                                              }
                                              final hit =
                                                  geometry.hit(d.localPosition);
                                              if (hit != null &&
                                                  selecting &&
                                                  rowIndices[hit] ==
                                                      _activeRowIndex) {
                                                toggleSelection(
                                                    pipeIndices[hit]);
                                                return;
                                              }
                                              if (hit == null) {
                                                int? row;
                                                final x = (d.localPosition.dx -
                                                        geometry.box.left) /
                                                    geometry.scale;
                                                var distance = double.infinity;
                                                if (x >= 0 && x <= width) {
                                                  for (final r in visible) {
                                                    final radius = rows[r]
                                                            .ods
                                                            .reduce(math.max) /
                                                        2;
                                                    final dy = (d.localPosition
                                                                .dy -
                                                            geometry.y(
                                                                rows[r].face +
                                                                    radius))
                                                        .abs();
                                                    if (d.localPosition.dy <
                                                            geometry.y(
                                                                rows[r].face) &&
                                                        dy <=
                                                            math.max(
                                                                24,
                                                                radius *
                                                                        geometry
                                                                            .scale +
                                                                    6) &&
                                                        dy < distance) {
                                                      row = r;
                                                      distance = dy;
                                                    }
                                                  }
                                                }
                                                refresh(() {
                                                  pendingRow = row;
                                                  pendingX = row == null
                                                      ? null
                                                      : (x * 16).round() / 16;
                                                  inspect = row != null;
                                                });
                                              } else {
                                                update(() {
                                                  _selectRow(rowIndices[hit]);
                                                  viewportTargetRow =
                                                      rowIndices[hit];
                                                  _expandedPipeIndex =
                                                      pipeIndices[hit];
                                                  inspect = true;
                                                  pendingRow = null;
                                                  pendingX = null;
                                                });
                                              }
                                            },
                                            onLongPressStart: (d) {
                                              final hit =
                                                  geometry.hit(d.localPosition);
                                              if (hit == null) {
                                                for (final r in showStruts
                                                    ? visible
                                                    : <int>[]) {
                                                  final row = rows[r];
                                                  final band = Rect.fromLTRB(
                                                      geometry.box.left,
                                                      geometry.y(row.face) - 3,
                                                      geometry.box.right,
                                                      geometry.y(
                                                              row.row.startIn) +
                                                          3);
                                                  if (!band.contains(
                                                      d.localPosition))
                                                    continue;
                                                  dragBefore = _captureLayout();
                                                  dragGeometry = geometry;
                                                  dragStartY =
                                                      d.localPosition.dy;
                                                  rowStartBeforeDrag =
                                                      row.row.startIn;
                                                  draggedRow = r;
                                                  _liveBoxDrag = true;
                                                  update(() {
                                                    _selectRow(r);
                                                    viewportTargetRow = r;
                                                    _expandedPipeIndex = 0;
                                                    inspect = false;
                                                    pendingRow = null;
                                                    pendingX = null;
                                                  }, recordUndo: false);
                                                  HapticFeedback
                                                      .selectionClick();
                                                  return;
                                                }
                                                return;
                                              }
                                              dragged = pipeIndices[hit];
                                              if (rowIndices[hit] !=
                                                  _activeRowIndex) {
                                                selecting = false;
                                                selectedPipes.clear();
                                              }
                                              dragStartedInSelection =
                                                  selecting;
                                              dragSelection = selecting &&
                                                      selectedPipes
                                                          .contains(dragged)
                                                  ? Set.of(selectedPipes)
                                                  : {dragged!};
                                              dragDelta = 0;
                                              dragGeometry = geometry;
                                              dragStartX = d.localPosition.dx;
                                              pendingRow = null;
                                              pendingX = null;
                                              dragBefore = _captureLayout();
                                              _liveBoxDrag = true;
                                              update(() {
                                                _selectRow(rowIndices[hit]);
                                                _expandedPipeIndex =
                                                    pipeIndices[hit];
                                              });
                                              dragMarks =
                                                  List.of(_centerMarksIn);
                                            },
                                            onLongPressMoveUpdate: (d) {
                                              if (draggedRow != null) {
                                                previewRowDrag(
                                                    d.localPosition.dy);
                                              } else {
                                                previewDrag(d.localPosition.dx);
                                              }
                                            },
                                            onLongPressEnd: (_) => finishDrag(),
                                            onLongPressCancel: finishDrag,
                                            child: Stack(children: [
                                              Positioned.fill(
                                                  child: CustomPaint(
                                                      painter: painter)),
                                              if (selecting)
                                                for (var i = 0;
                                                    i < pipeIndices.length;
                                                    i++)
                                                  if (rowIndices[i] ==
                                                      _activeRowIndex)
                                                    Positioned(
                                                      left: (geometry
                                                                  .center(i)
                                                                  .dx +
                                                              ods[i] *
                                                                  geometry
                                                                      .scale /
                                                                  2 -
                                                              12)
                                                          .clamp(
                                                              0.0,
                                                              math.max(
                                                                  0.0,
                                                                  canvasWidth -
                                                                      32)),
                                                      top: (geometry
                                                                  .center(i)
                                                                  .dy -
                                                              ods[i] *
                                                                  geometry
                                                                      .scale /
                                                                  2 -
                                                              22)
                                                          .clamp(
                                                              0.0,
                                                              math.max(
                                                                  0.0,
                                                                  canvasHeight -
                                                                      32)),
                                                      child: Material(
                                                        color: const Color(
                                                            0xFF16191D),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(4),
                                                        child: SizedBox(
                                                          width: 32,
                                                          height: 32,
                                                          child: Semantics(
                                                              label:
                                                                  'Select pipe ${pipeIndices[i] + 1}',
                                                              child: Checkbox(
                                                                key: ValueKey(
                                                                    'box-select-pipe-${pipeIndices[i]}'),
                                                                value: selectedPipes
                                                                    .contains(
                                                                        pipeIndices[
                                                                            i]),
                                                                activeColor: Colors
                                                                    .greenAccent,
                                                                checkColor:
                                                                    Colors
                                                                        .black,
                                                                side: const BorderSide(
                                                                    color: Colors
                                                                        .white70),
                                                                materialTapTargetSize:
                                                                    MaterialTapTargetSize
                                                                        .shrinkWrap,
                                                                onChanged: dragged ==
                                                                        null
                                                                    ? (_) => toggleSelection(
                                                                        pipeIndices[
                                                                            i])
                                                                    : null,
                                                              )),
                                                        ),
                                                      ),
                                                    ),
                                            ]),
                                          ))))),
                            if (inspect)
                              IgnorePointer(
                                child: AnimatedBuilder(
                                  animation: transform,
                                  builder: (context, child) {
                                    final boxBack = MatrixUtils.transformPoint(
                                      transform.value,
                                      geometry.box.bottomRight,
                                    );
                                    return Stack(children: [
                                      Positioned(
                                        left: c.maxWidth / 2 + 12,
                                        right: (c.maxWidth - boxBack.dx)
                                            .clamp(12.0, c.maxWidth * .35),
                                        top: (boxBack.dy + 3).clamp(
                                          0.0, math.max(0.0, c.maxHeight - 23),
                                        ),
                                        height: 20,
                                        child: child!,
                                      ),
                                    ]);
                                  },
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      pendingRow == null
                                          ? 'Row ${_rows[_activeRowIndex].id} · Pipe ${_expandedPipeIndex + 1} · ${labels[selected]}'
                                          : 'New pipe',
                                      key: const ValueKey('box-expanded-selected'),
                                      style: const TextStyle(
                                        backgroundColor: Color(0xFF090A0C),
                                        color: Colors.greenAccent,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ]);


                        })),
                        if (selecting)
                          SizedBox(
                              height: 42,
                              child: Row(children: [
                                const SizedBox(width: 10),
                                Expanded(
                                    child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                            '${selectedPipes.length} selected · drag to move',
                                            key: const ValueKey(
                                                'box-group-selection-status'),
                                            style: const TextStyle(
                                                color: Colors.greenAccent,
                                                fontSize: 14)))),
                                Tooltip(
                                    message:
                                        'Select exactly two endpoints; only the conduits between them move.',
                                    child: TextButton(
                                      key: const ValueKey(
                                          'box-distribute-between'),
                                      onPressed: selectedPipes.length == 2 &&
                                              dragged == null
                                          ? distributeBetween
                                          : null,
                                      style: TextButton.styleFrom(
                                          foregroundColor: Colors.white),
                                      child: const Text('Distribute Between',
                                          style: TextStyle(fontSize: 13)),
                                    )),
                                TextButton.icon(
                                    key: const ValueKey(
                                        'box-group-selection-close'),
                                    onPressed: () => refresh(() {
                                          selecting = false;
                                          selectedPipes.clear();
                                        }),
                                    icon: const Icon(Icons.check,
                                        color: Colors.white, size: 18),
                                    label: const Text('Done selecting',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 13))),
                              ]))
                        else if (inspect)
                          SizedBox(
                              height: 42,
                              child: OutlinedButtonTheme(
                                  data: const OutlinedButtonThemeData(
                                    style: ButtonStyle(
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                  child: Padding(
                                      padding: EdgeInsets.only(
                                        left: 8 + math.max(0.0,
                                            safeInsets.bottom - safeInsets.top),
                                        right: 8 + math.max(0.0,
                                            safeInsets.top - safeInsets.bottom),
                                      ),

                                      child: LayoutBuilder(
                                          builder: (context, bounds) {
                                        final editingPipe = pendingRow == null;
                                        final positionWidth = editingPipe
                                            ? (bounds.maxWidth * .16).clamp(88.0, 116.0)
                                            : 0.0;

                                        const sizes = [
                                          '1/2',
                                          '3/4',
                                          '1',
                                          '1 1/4',
                                          '1 1/2',
                                          '2',
                                          '2 1/2',
                                          '3',
                                          '3 1/2',
                                          '4',
                                        ];
                                        final buttonCount = sizes.length +
                                            (editingPipe ? 2 : 1);
                                        final cellWidth = math.max(
                                          36.0,
                                          (bounds.maxWidth - positionWidth) /
                                              buttonCount,
                                        );
                                        final cellPadding = cellWidth < 46 ? 2.0 : 5.0;
                                        Widget control(Widget child) =>
                                            SizedBox(
                                                width: cellWidth,
                                                child: child);
                                        return Row(
                                            key: const ValueKey(
                                                'box-expanded-pipe-controls'),
                                            children: [
                                              Expanded(
                                                  child:
                                                      SingleChildScrollView(
                                                          scrollDirection:
                                                              Axis
                                                                  .horizontal,
                                                          child: Row(
                                                              children: [
                                                                if (editingPipe)
                                                                  SizedBox(
                                                                    width: positionWidth,
                                                                    child: button(
                                                                      'X ${_formatToSixteenth(_centerMarksIn[_expandedPipeIndex])}\u2033',
                                                                      () async {
                                                                        final n = await _expandedNumber(
                                                                          'Center from left box edge',
                                                                          _centerMarksIn[_expandedPipeIndex],
                                                                          allowZero: true,
                                                                        );
                                                                        if (n != null && mounted) {
                                                                          update(() => setCenter(n));
                                                                        }
                                                                      },
                                                                      key: const ValueKey('box-expanded-center'),
                                                                    ),
                                                                  ),
                                                                for (final size
                                                                    in sizes)
                                                                  control(button(
                                                                      '$size\u2033',
                                                                      () => update(() {
                                                                            if (pendingRow != null) {
                                                                              final row = pendingRow!, x = pendingX!;
                                                                              _selectRow(row);
                                                                              final marks = List<double>.of(_measureRow(_rows[row], _parseInches(_boxWidth)).centers)..add(x);
                                                                              final old = List<String>.of(_pipes)..add(size);
                                                                              final order = List.generate(old.length, (i) => i)..sort((a, b) => marks[a].compareTo(marks[b]));
                                                                              _pipes = [
                                                                                for (final i in order) old[i]
                                                                              ];
                                                                              _importedMarks = [
                                                                                for (final i in order) marks[i]
                                                                              ];
                                                                              _expandedPipeIndex = order.indexOf(old.length - 1);
                                                                              _customCenters = true;
                                                                              _centerPitchIn = null;
                                                                              pendingRow = null;
                                                                              pendingX = null;
                                                                            } else {
                                                                              _pipes[_expandedPipeIndex] = size;
                                                                              if (!_customCenters) _importedMarks = null;
                                                                            }
                                                                          }),
                                                                      key: ValueKey('box-expanded-size-$size'),
                                                                      horizontalPadding: cellPadding)),
                                                              ]))),
                                              if (pendingRow == null)
                                                control(button(
                                                    'Remove',
                                                    _pipes.length <= 1
                                                        ? null
                                                        : () => update(() {
                                                              final marks =
                                                                  List<double>.of(
                                                                      _centerMarksIn);
                                                              marks.removeAt(
                                                                  _expandedPipeIndex);
                                                              _pipes.removeAt(
                                                                  _expandedPipeIndex);
                                                              _importedMarks =
                                                                  marks;
                                                              _customCenters =
                                                                  true;
                                                              _centerPitchIn =
                                                                  null;
                                                              _expandedPipeIndex =
                                                                  math.min(
                                                                      _expandedPipeIndex,
                                                                      _pipes.length -
                                                                          1);
                                                            }),
                                                    key: const ValueKey(
                                                        'box-expanded-remove'),
                                                    active: true,
                                                    horizontalPadding: cellPadding)),
                                              control(Tooltip(
                                                  message:
                                                      'All measurements',
                                                  child: button(
                                                    'All measurements',
                                                    () => refresh(() {
                                                      inspect = false;
                                                      pendingRow = null;
                                                      pendingX = null;
                                                    }),
                                                    key: const ValueKey(
                                                        'box-expanded-overview'),
                                                    icon: Icons.close,
                                                    iconColor:
                                                        Colors.greenAccent,
                                                  ))),
                                            ]);
                                      })))),
                        if (spacingIssue != null)
                          SizedBox(
                              height: 36,
                              child: button(
                                  myersIssue != null
                                      ? 'Increase spacing'
                                      : 'Increase gap to 1″',
                                  () => update(() {
                                        final a = rows[spacingIssue.rowA],
                                            b = rows[spacingIssue.rowB];
                                        if (spacingIssue.rowA ==
                                            spacingIssue.rowB) {
                                          _selectRow(spacingIssue.rowA);
                                          var gap = myersIssue != null
                                              ? _parseInches(_space)
                                              : 1.0;
                                          final order = List.generate(
                                              a.ods.length, (i) => i)
                                            ..sort((i, j) => a.centers[i]
                                                .compareTo(a.centers[j]));
                                          for (var k = 1;
                                              k < order.length;
                                              k++) {
                                            final i = order[k - 1],
                                                j = order[k];
                                            final required = myersIssue != null
                                                ? myersHubSpacingIn(
                                                    _parseInches(
                                                        a.row.pipes[i]),
                                                    _parseInches(
                                                        a.row.pipes[j]))
                                                : (a.ods[i] + a.ods[j]) / 2 + 1;
                                            if (required != null)
                                              gap = math.max(
                                                  gap,
                                                  required -
                                                      (a.ods[i] + a.ods[j]) /
                                                          2);
                                          }
                                          _space = _formatToSixteenth(
                                              (gap * 16 - 1e-8).ceil() / 16);
                                          _customCenters = false;
                                          _importedMarks = null;
                                          _centerPitchIn = null;
                                        } else {
                                          _selectRow(spacingIssue.rowB);
                                          final dx =
                                              a.centers[spacingIssue.pipeA] -
                                                  b.centers[spacingIssue.pipeB];
                                          final dy = math.sqrt(math.max(
                                              0,
                                              spacingIssue.required *
                                                      spacingIssue.required -
                                                  dx * dx));
                                          final start = a.face +
                                              a.ods[spacingIssue.pipeA] / 2 +
                                              dy -
                                              _supportProjection -
                                              b.ods[spacingIssue.pipeB] / 2;
                                          _rowStartIn = math.max(_rowStartIn,
                                              (start * 16 - 1e-8).ceil() / 16);
                                        }
                                        viewportTargetRow = _activeRowIndex;
                                        resetViewport = true;
                                      }),
                                  key: ValueKey(myersIssue != null
                                      ? 'box-increase-fitting-spacing'
                                      : 'box-increase-clear-gap'))),
                        if (warning != null)
                          Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              child: Text(warning,
                                  key: const ValueKey('box-expanded-hint'),
                                  style: const TextStyle(
                                      color: Colors.amber, fontSize: 12))),
                      ]));
                }))),
          ),
        ),
      );
    } finally {
      _liveBoxDrag = false;
      syncView();
      _saveCurrentToHistory();
      transform.dispose();
      await _expandedFullscreen(false);
      await _finishBox();
    }
  }

  bool _mainTipsExpanded = false;
  WorkflowStep? _tipsTopic;
  Color get _calculatorBorderColor => _mrBadge == null
      ? const Color(0x88FF3B30)
      : const Color(0xFF3AAE75);
  String get _mainTipText => switch (_tipsTopic ?? _step) {
        WorkflowStep.typeSelect => _isBoxFirstWorkflow
            ? 'Your box width is set. Choose the conduit type, then set the support, pipe count, trade sizes, and spacing. Dimensions use the actual outside diameter for the selected conduit type.'
            : 'If you know the inside width of your box, tap Box first, enter the width, and tap ✓. Then choose your conduit type and lay out the pipes within that width. If you’re sizing the box around the pipes, start with the conduit type and enter the box width after spacing. Dimensions use the actual outside diameter for the selected conduit type.',
        WorkflowStep.strutSelect => _useOffset
            ? 'Enter the offset height. Measure from the back of the box. The app calculates the pipe centers automatically.'
            : 'Strut: highlight 7/8 or 1 5/8, then press + for each piece. Minus removes only the highlighted size. Done keeps the stack; choose Offset for a measured stand-off without strut.',
        WorkflowStep.pipeCount =>
          'Enter how many conduits are in this row, then tap the check mark. Next choose each conduit size with the Pipe button.',
        WorkflowStep.pipeSizes =>
          'Select a conduit, then tap its trade size from the size strip. Measurements update automatically for the selected trade sizes. Check every pipe before entering Space.',
        WorkflowStep.spacing =>
          'Clear gap is edge-to-edge; Center-to-center is center spacing. Enter a value and tap the check mark. Tap Space again to switch.',
        WorkflowStep.boxWidth =>
          'Total spans the outside edge of the first conduit to the outside edge of the last, including the gaps between them. Choose a box width that leaves clearance at both ends. Next, on results, Expand Box View gives a larger view of all conduits.',
        WorkflowStep.done =>
          'Scroll left to see all pipes. Expand Box View opens the editable drawing. Measure from the left edge of the box to mark the centers.',
      };

  void _toggleMainTips() {
    setState(() => _mainTipsExpanded = !_mainTipsExpanded);
    _saveCurrentToHistory();
  }

  Widget _withMainTips(Widget guidance, {bool opensUp = true}) {
    return Semantics(
      button: true,
      expanded: _mainTipsExpanded,
      child: InkWell(
        key: const ValueKey('box-main-tips-toggle'),
        borderRadius: BorderRadius.circular(kRadius),
        onTap: _toggleMainTips,
        child: Row(children: [
          Expanded(child: guidance),
          const SizedBox(width: 4),
          Icon(
            _mainTipsExpanded == opensUp ? Icons.expand_more : Icons.expand_less,
            size: 20,
            color: Colors.white,
            semanticLabel: _mainTipsExpanded ? 'Hide tips' : 'Show tips',
          ),
        ]),
      ),
    );
  }

  Widget _buildMainTipsDetails() {
    return Material(
      color: const Color(0xFF29292D),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadius),
        side: const BorderSide(color: Color(0xFF9E9E9E), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: _buildTipsText(_mainTipText),
    );
  }

  Widget _buildResultsTips(double maxTextHeight) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(kOuterPad, 4, kOuterPad, 0),
      child: Material(
        color: const Color(0xFF29292D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadius),
          side: const BorderSide(color: Color(0xFF9E9E9E), width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _withMainTips(
              const Padding(
                padding: EdgeInsets.fromLTRB(10, 9, 6, 9),
                child: Text(
                  'How to mark your pipe centers',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
              opensUp: false,
            ),
            if (_mainTipsExpanded)
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxTextHeight),
                child: _buildTipsText(
                  'Top row: Start at the left edge along the top of the box. Pull the tape once across and use the top-row numbers to mark every horizontal pipe center.\n\n'
                  'Bottom row: At each horizontal mark, measure from the back of the box toward the front. Use the bottom-row number for that pipe to mark its vertical center. These numbers include the support or offset height and half the pipe’s outside diameter.\n\n'
                  'Scroll sideways to see all the pipes. Use Expand Box View to add or remove pipes, change pipe sizes, or adjust their positions. Use PW to open, print, or share a layout.',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipsText(String guidance) {
    return SingleChildScrollView(
      key: const ValueKey('box-main-tips-scroll'),
      primary: false,
      padding: const EdgeInsets.all(10),
      child: Text(
        guidance,
        key: const ValueKey('box-main-tips-text'),
        style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.35),
      ),
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  Widget _buildSpacingPrompt() {
    final value = _spacingEntryValue;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFF9E9E9E)),
        borderRadius: BorderRadius.circular(kRadius),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(
          _spacingEntryCenters
              ? 'Enter center-to-center spacing'
              : 'Enter clear space between pipes',
          key: const ValueKey('box-entry-prompt'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        Text(
          value.isEmpty ? 'Tap ✓ to confirm' : '$value"  ·  Tap ✓ to confirm',
          key: const ValueKey('box-active-input-value'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.w700),
        ),
      ]),
    );
  }

  Widget _buildBoxFirstConduitChoices() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kOuterPad),
      child: Row(children: [
        for (final (type, label) in [
          (BoxLayoutConduitType.emt, 'EMT'),
          (BoxLayoutConduitType.grc, 'RMC'),
        ]) ...[
          if (type == BoxLayoutConduitType.grc) const SizedBox(width: 6),
          Expanded(
            child: OutlinedButton(
              key: ValueKey('box-first-conduit-${type.name}'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(kButtonH),
                foregroundColor: Colors.white,
                backgroundColor: const Color(0xFF29292D),
              ),
              onPressed: () {
                _type = type;
                _fitting = type == BoxLayoutConduitType.emt
                    ? FittingType.lock
                    : FittingType.hub;
                _commitInput();
              },
              child: Text(label),
            ),
          ),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enteringSpacing = _step == WorkflowStep.spacing;

    return LayoutBuilder(
      builder: (context, bounds) {
        final controls = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 6),
            _buildModeTopBar(),
            if (_step == WorkflowStep.spacing)
              _buildSpacingEntryOptions(),
            if (_rows.length > 1)
              SizedBox(
                  height: 40,
                  child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (var r = 0; r < _rows.length; r++)
                          Padding(
                              padding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 4),
                              child: ChoiceChip(
                                key: ValueKey(
                                    'box-main-row-${_rows[r].id}'),
                                label: Text(
                                    'Row ${_rows[r].id}'),
                                selected:
                                    r == _activeRowIndex,
                                onSelected: (_) =>
                                    setState(() {
                                  _selectRow(r);
                                  _recomputeLayout();
                                }),
                              )),
                      ])),
            const SizedBox(height: 6),
            if (_choosingBoxFirstConduit)
              _buildBoxFirstConduitChoices()
            else
              _buildFullKeypad(compact: enteringSpacing),
            const SizedBox(height: 6),
            _buildBottomScrollBar(
                showMeasurements: !enteringSpacing),
            if (!enteringSpacing) ...[
              if (_step == WorkflowStep.pipeSizes && _pipes.isNotEmpty) ...[
                const SizedBox(height: 6),
                _buildQuickTradeSizeBar(),
              ],
              if (_showBoxWidthRuler) ...[
                const SizedBox(height: 6),
                _buildMeasurementRuler(),
              ],
            ],
          ],
        );
        final scrollableControls = SingleChildScrollView(
          primary: false,
          child: controls,
        );
        final footer = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 4),
            _buildDisplayBar(),
            if (_hasCompletedOnce &&
                _pipes.isNotEmpty &&
                !_pipes.contains('--') &&
                _parseInches(_boxWidth) > 0)
              Padding(
                  padding:
                      const EdgeInsets.fromLTRB(8, 8, 8, 2),
                  child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                          key: const ValueKey(
                              'box-expand-layout'),
                          style: OutlinedButton.styleFrom(
                              minimumSize:
                                  const Size.fromHeight(48),
                              foregroundColor: Colors.white,
                              backgroundColor:
                                  const Color(0xFF29292D),
                              side: const BorderSide(
                                  color: Colors.redAccent),
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(
                                          6))),
                          onPressed: _openExpandedBox,
                          icon:
                              const Icon(Icons.open_in_full),
                          label: const Text('EXPAND BOX VIEW')))),
            if (isSuccess)
              _buildResultsTips(math.min(150.0, bounds.maxHeight * .22)),
            const SizedBox(height: 6),
          ],
        );
        return Align(
          key: const ValueKey('box-fit-calculator'),
          alignment: Alignment.topCenter,
          child: Container(
            key: const ValueKey('box-calculator-frame'),
            width: bounds.maxWidth,
            margin: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _calculatorBorderColor,
                width: _mrBadge == null ? 2 : 2.5,
              ),
            ),
            clipBehavior: Clip.hardEdge,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Flexible(
                child: Stack(
                  children: [
                    scrollableControls,
                    if (_mainTipsExpanded && !enteringSpacing && !isSuccess)
                      Positioned.fill(
                        left: kOuterPad,
                        right: kOuterPad,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: math.min(180.0, bounds.maxHeight * .28),
                              minWidth: double.infinity,
                            ),
                            child: _buildMainTipsDetails(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (enteringSpacing) ...[
                const SizedBox(height: 6),
                _buildSpacingPrompt(),
              ] else
                footer,
            ]),
          ),
        );
      },
    );
  }
}

// =====================================================
// CUSTOM PAINTER FOR THE RULER
// =====================================================
// Shared geometry for expanded painting and hit-testing, in actual inches.
class _BoxTopGeometry {
  final Size size;
  final double width, depth, projection, wallOffset;
  final List<double> centers, ods;
  final List<double>? depths;
  late final double scale;
  late final Rect box;
  late final double _base;
  // View policy supplies scale/origin, so physical box depth never silently
  // changes horizontal scale. Painting and hit testing share these coordinates.
  _BoxTopGeometry(this.size, this.width, this.depth, this.projection,
      this.centers, this.ods,
      {this.depths,
      this.wallOffset = 0,
      required double lockScale,
      required Offset lockOrigin}) {
    scale = lockScale;
    _base = lockOrigin.dy;
    box = Rect.fromLTRB(
        lockOrigin.dx, y(depth), lockOrigin.dx + width * scale, y(0));
  }
  double y(double inches) => _base - inches * scale;
  Offset center(int i) => Offset(
      box.left + centers[i] * scale, y(depths?[i] ?? projection + ods[i] / 2));
  int? hit(Offset point) {
    int? best;
    var distance = double.infinity;
    for (var i = 0; i < ods.length; i++) {
      final d = (point - center(i)).distance;
      if (d <= math.max(20, ods[i] * scale / 2 + 5) && d < distance) {
        best = i;
        distance = d;
      }
    }
    return best;
  }
}

class _BoxTopPainter extends CustomPainter {
  final _BoxTopGeometry g;
  final List<String> pipes;
  final int selected;
  final double strutDepth;
  final int strutCount;
  final bool autoDepth, fromStrut;
  final bool overview;
  final bool centerDistances;
  final bool showStruts;
  final bool showCenterline, selectionMode;
  final Set<int> groupSelected;
  final double Function()? viewZoom;
  final Rect Function()? visibleBounds;
  final int activeRow;
  final String Function(double) format;
  final String? fontFamily;
  final Offset? pendingCenter;
  final double pendingRadius;
  final List<_MeasuredBoxRow>? rows;
  final _BoxDepthReference reference;
  final List<int>? rowIndices, pipeIndices;
  _BoxTopPainter(
      this.g,
      this.pipes,
      this.selected,
      this.strutDepth,
      this.strutCount,
      this.autoDepth,
      this.fromStrut,
      this.format,
      this.fontFamily,
      {this.overview = false,
      this.centerDistances = false,
      this.showStruts = true,
      this.showCenterline = false,
      this.selectionMode = false,
      this.groupSelected = const {},
      this.viewZoom,
      this.visibleBounds,
      Listenable? repaint,
      this.activeRow = 0,
      this.pendingCenter,
      this.pendingRadius = 0,
      this.rows,
      this.reference = _BoxDepthReference.boxBack,
      this.rowIndices,
      this.pipeIndices})
      : super(repaint: repaint);
  double datumForPipe(int i) => switch (reference) {
        _BoxDepthReference.boxBack => 0.0,
        _BoxDepthReference.strutFace => rows != null && rowIndices != null
            ? rows![rowIndices![i]].face
            : g.projection,
        _BoxDepthReference.wall => -g.wallOffset,
      };
  List<double> get depthMarks => [
        for (var i = 0; i < pipes.length; i++)
          (g.depths?[i] ?? g.projection + g.ods[i] / 2) - datumForPipe(i)
      ];

  ({Offset start, Offset end, String label})? get strutDimension {
    if (!showStruts || rows == null || rowIndices?.contains(activeRow) != true) {
      return null;
    }
    final support = rows![activeRow];
    if (support.row.useOffset || support.row.pieces.isEmpty) return null;
    final x = g.box.right + 28;
    return (
      start: Offset(x, g.y(support.row.startIn)),
      end: Offset(x, g.y(support.face)),
      label: '${format(support.face - support.row.startIn)}″',
    );
  }

  double rulerYForRow(int index) {
    final frontY =
        rowIndices!.toSet().map((r) => g.y(rows![r].front)).reduce(math.min);
    final visibleBoxTop = g.box.top >= 32 && g.box.top < frontY - 6;
    final desired = (visibleBoxTop ? g.box.top : frontY) - 28;
    final bounds = visibleBounds?.call();
    return bounds == null ? desired : math.max(desired, bounds.top + 20);
  }

  Offset get boxBackLabelPosition => Offset(g.box.left + 70, g.y(0) + 13);
  double get widthDimensionY => g.y(-g.wallOffset) + 43;
  Color guideColor(int index) =>
      index == selected ? Colors.white : Colors.greenAccent;
  double get centerlineMidpoint => g.width / 2;
  void _paintCenterline(Canvas canvas) {
    final zoom = viewZoom?.call() ?? 1.0;
    final bounds = visibleBounds?.call() ?? (Offset.zero & g.size);
    final centerX = g.box.left + centerlineMidpoint * g.scale;
    final guide = Paint()
      ..color = const Color(0x607FC9B1)
      ..strokeWidth = 1 / zoom;
    final top = math.max(g.box.top, bounds.top);
    final bottom = math.min(g.box.bottom, bounds.bottom);
    for (var y = top; y < bottom; y += 12 / zoom) {
      canvas.drawLine(Offset(centerX, y),
          Offset(centerX, math.min(y + 6 / zoom, bottom)), guide);
    }
    if (centerX >= bounds.left && centerX <= bounds.right) {
      // Draw the overlapping C/L mark directly so every phone has the symbol.
      final origin = Offset(centerX, g.y(0) + 13 / zoom);
      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      canvas.scale(1 / zoom);
      canvas.drawRect(const Rect.fromLTWH(-9, -9, 18, 18),
          Paint()..color = const Color(0xFF0E1318));
      final ink = Paint()
        ..color = const Color(0xFFA4E4CC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas.drawArc(const Rect.fromLTWH(-6, -5, 10, 11), math.pi / 4,
          math.pi * 1.5, false, ink);
      canvas.drawPath(
          Path()
            ..moveTo(0, -8)
            ..lineTo(0, 3)
            ..lineTo(6, 3),
          ink);
      canvas.restore();
    }
  }

  Rect _labelRect(String text, Offset center, {double size = 14}) {
    final p = TextPainter(
        text: TextSpan(
            text: text,
            style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w600,
                fontFamily: fontFamily)),
        textDirection: TextDirection.ltr)
      ..layout();
    return Rect.fromCenter(
        center: center, width: p.width + 5, height: p.height + 2);
  }

  int? previousPipe(int i) {
    final row = rowIndices![i];
    final position = pipeIndices![i];
    for (var j = 0; j < pipes.length; j++) {
      if (rowIndices![j] == row && pipeIndices![j] == position - 1) return j;
    }
    return null;
  }

  String horizontalText(int i) {
    if (!centerDistances) return '${format(g.centers[i])}\u2033';
    final previous = previousPipe(i);
    return previous == null
        ? '--'
        : '${format(g.centers[i] - g.centers[previous])}\u2033';
  }

  Rect horizontalLabelRect(int i) => _labelRect(
      horizontalText(i), Offset(g.center(i).dx, rulerYForRow(rowIndices![i])));
  Offset upperGuideStart(int i) =>
      Offset(g.center(i).dx, horizontalLabelRect(i).bottom + 4);
  Offset depthLabelPosition(int i) {
    final row = rows![rowIndices![i]];
    return Offset(
        g.center(i).dx,
        row.face > row.row.startIn
            ? g.y((row.face + row.row.startIn) / 2)
            : g.y(row.face) + 14);
  }

  Rect depthLabelRect(int i) =>
      _labelRect('${format(depthMarks[i])}\u2033', depthLabelPosition(i));
  void _verticalWithGap(
      Canvas canvas, Offset a, Offset b, Paint paint, Rect gap) {
    final top = math.min(a.dy, b.dy), bottom = math.max(a.dy, b.dy);
    if (gap.bottom < top || gap.top > bottom) {
      canvas.drawLine(a, b, paint);
      return;
    }
    if (gap.top > top)
      canvas.drawLine(
          Offset(a.dx, top), Offset(a.dx, math.min(bottom, gap.top)), paint);
    if (gap.bottom < bottom)
      canvas.drawLine(
          Offset(a.dx, math.max(top, gap.bottom)), Offset(a.dx, bottom), paint);
  }

  String rowStartText(int row) =>
      'Row ${rows![row].row.id} start   ${format(rows![row].row.startIn)}\u2033';
  Offset rowStartLabelPosition(int row) {
    var y = (g.y(0) + g.y(rows![row].row.startIn)) / 2;
    final label = _labelRect(rowStartText(row), Offset.zero);
    final bounds = visibleBounds?.call();
    if (bounds != null) {
      final lower = bounds.top + label.width / 2 + 12;
      final upper = math.max(lower, bounds.bottom - label.width / 2 - 12);
      y = y.clamp(lower, upper).toDouble();
    }
    return Offset(g.box.right + 20, y);
  }

  Rect rowStartLabelRect(int row) {
    final text = _labelRect(rowStartText(row), Offset.zero);
    return Rect.fromCenter(
        center: rowStartLabelPosition(row), width: 44, height: text.width + 16);
  }

  Set<int> get measurementLabelIndices {
    final kept = <int>{}, occupied = <Rect>[];
    final order = List.generate(pipes.length, (i) => i)
        .where((i) => rowIndices![i] == activeRow)
        .toList()
      ..sort((a, b) {
        if (a == selected) return -1;
        if (b == selected) return 1;
        final row = (rowIndices?[a] ?? 0).compareTo(rowIndices?[b] ?? 0);
        return row != 0 ? row : g.centers[a].compareTo(g.centers[b]);
      });
    for (final i in order) {
      final rects = [
        horizontalLabelRect(i).inflate(3),
        depthLabelRect(i).inflate(3)
      ];
      if (i == selected || !rects.any((r) => occupied.any(r.overlaps))) {
        kept.add(i);
        occupied.addAll(rects);
      }
    }
    if (overview && kept.length < order.length)
      return selected >= 0 ? {selected} : <int>{};
    return kept;
  }

  void _text(Canvas canvas, String text, Offset center,
      {Color color = Colors.white70, double size = 11, bool vertical = false}) {
    final p = TextPainter(
        text: TextSpan(
            text: text,
            style: TextStyle(
                color: color,
                fontSize: size,
                fontWeight: FontWeight.w600,
                fontFamily: fontFamily)),
        textDirection: TextDirection.ltr)
      ..layout();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (vertical) canvas.rotate(-math.pi / 2);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset.zero, width: p.width + 5, height: p.height + 2),
            const Radius.circular(2)),
        Paint()..color = const Color(0xFF0E1216));
    p.paint(canvas, Offset(-p.width / 2, -p.height / 2));
    canvas.restore();
  }

  void _dimension(Canvas canvas, Offset a, Offset b, String label,
      {bool vertical = false,
      bool labelBetweenTicks = false,
      Color color = Colors.white54,
      Rect? labelBounds}) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    final labelSize = _labelRect(label, Offset.zero).size;
    final horizontalGap = !vertical && labelBetweenTicks;
    final midpoint = (a + b) / 2;
    if (horizontalGap) {
      final gap = Offset(labelSize.width / 2 + 3, 0);
      if (midpoint.dx - gap.dx > a.dx) {
        canvas.drawLine(a, midpoint - gap, paint);
        canvas.drawLine(midpoint + gap, b, paint);
      }
    } else {
      canvas.drawLine(a, b, paint);
    }
    final tick = vertical ? const Offset(4, 0) : const Offset(0, 4);
    canvas.drawLine(a - tick, a + tick, paint);
    canvas.drawLine(b - tick, b + tick, paint);
    var labelCenter =
        (a + b) / 2 + (vertical ? const Offset(-10, 0) : const Offset(0, 11));
    if (horizontalGap) labelCenter = midpoint;
    if (vertical && labelBetweenTicks) {
      final fits = (a.dy - b.dy).abs() >= labelSize.width + 12;
      labelCenter = Offset(
          a.dx,
          fits
              ? (a.dy + b.dy) / 2
              : math.min(a.dy, b.dy) - labelSize.width / 2 - 6);
    }
    if (labelBounds != null) {
      final bounds = labelBounds.deflate(6);
      final halfWidth = (vertical ? labelSize.height : labelSize.width) / 2;
      final halfHeight = (vertical ? labelSize.width : labelSize.height) / 2;
      labelCenter = Offset(
          bounds.width <= halfWidth * 2
              ? bounds.center.dx
              : labelCenter.dx
                  .clamp(bounds.left + halfWidth, bounds.right - halfWidth),
          bounds.height <= halfHeight * 2
              ? bounds.center.dy
              : labelCenter.dy
                  .clamp(bounds.top + halfHeight, bounds.bottom - halfHeight));
    }
    _text(canvas, label, labelCenter,
        color: color, vertical: vertical, size: 14);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final box = g.box;
    canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(5)),
        Paint()..color = _boxFillColor);
    final readable = measurementLabelIndices;
    final labelPaints = <VoidCallback>[];
    final visibleRows = rowIndices?.toSet() ?? <int>{};
    canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(5)),
        Paint()
          ..color = const Color(0xFFADB3BA)
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke);
    for (final r in visibleRows) {
      if (!showStruts) continue;
      final support = rows![r];
      var start = support.row.startIn;
      for (final piece
          in support.row.useOffset ? <double>[] : support.row.pieces) {
        final band =
            Rect.fromLTRB(box.left, g.y(start + piece), box.right, g.y(start));
        canvas.drawRect(
            band,
            Paint()
              ..shader = LinearGradient(
                      colors: r == activeRow
                          ? _strutMetalColors
                          : const [
                              Color(0xFF4D555F),
                              Color(0xFF202830),
                              Color(0xFF414C57)
                            ])
                  .createShader(band));
        canvas.drawRect(
            band.deflate(.5),
            Paint()
              ..color = Colors.white38
              ..style = PaintingStyle.stroke);
        start += piece;
      }
      final faceY = g.y(support.face);
      canvas.drawLine(
          Offset(box.left, faceY),
          Offset(box.right, faceY),
          Paint()
            ..color = r == activeRow ? Colors.white : Colors.white54
            ..strokeWidth = r == activeRow ? 2.2 : 1.2);
    }
    _text(canvas, 'BACK OF BOX', boxBackLabelPosition,
        size: 14, color: Colors.white70);
    final backArrow = boxBackLabelPosition + const Offset(64, 0);
    final backArrowPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(backArrow + const Offset(0, 8),
        backArrow - const Offset(0, 9), backArrowPaint);
    canvas.drawLine(backArrow - const Offset(5, 3),
        backArrow - const Offset(0, 9), backArrowPaint);
    canvas.drawLine(backArrow + const Offset(5, -3),
        backArrow - const Offset(0, 9), backArrowPaint);
    _dimension(
      canvas,
      Offset(box.left, widthDimensionY),
      Offset(box.right, widthDimensionY),
      '${format(g.width)}″',
      labelBetweenTicks: true,
    );

    if (g.wallOffset > 0) {
      final wallY = g.y(-g.wallOffset);
      canvas.drawLine(
          Offset(box.left, wallY),
          Offset(box.right, wallY),
          Paint()
            ..color = Colors.orangeAccent
            ..strokeWidth = 2);
      _text(canvas, 'WALL', Offset(box.right - 22, wallY - 8),
          color: Colors.orangeAccent, size: 9);
    }
    _dimension(
        canvas,
        Offset(box.right + 68, box.bottom),
        Offset(box.right + 68, box.top),
        autoDepth
            ? 'AUTO PREVIEW (${format(g.depth)}\u2033)'
            : 'DEPTH ${format(g.depth)}\u2033',
        vertical: true);
    if (showCenterline) _paintCenterline(canvas);
    for (var i = 0; i < pipes.length; i++) {
      final c = g.center(i), r = g.ods[i] * g.scale / 2;
      final highlighted =
          selectionMode ? groupSelected.contains(i) : i == selected;
      final outside = c.dx - r < box.left - .1 ||
          c.dx + r > box.right + .1 ||
          c.dy - r < box.top - .1;
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = const RadialGradient(
                    colors: [Color(0xFF252B34), Color(0xFF050709)])
                .createShader(Rect.fromCircle(center: c, radius: r)));
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..color = outside
                ? Colors.amber
                : highlighted
                    ? Colors.greenAccent
                    : Colors.white70
            ..strokeWidth = highlighted ? 2.5 : 1.5
            ..style = PaintingStyle.stroke);
      if (r >= 10 && (selectionMode || i != selected)) {
        _text(canvas, pipes[i], c,
            color: Colors.white, size: math.min(15, math.max(8, r * .55)));
      }
    }
    // Depth marks stay visible in overview, and each row uses its own strut face.
    final marks = depthMarks;
    for (final r in visibleRows) {
      if (r != activeRow) continue;
      for (var i = 0; i < pipes.length; i++) {
        if (rowIndices![i] != r || !readable.contains(i)) continue;
        labelPaints.add(() => _text(
            canvas, '${format(marks[i])}\u2033', depthLabelPosition(i),
            color: Colors.greenAccent, size: 14));
      }
    }
    for (final r in visibleRows) {
      if (r != activeRow) continue;
      final support = rows![r];
      // Every center mark is visible at once, reading left to right from box edge.
      final rulerY = rulerYForRow(r);
      final marked = [
        for (var i = 0; i < pipes.length; i++)
          if (rowIndices![i] == r && readable.contains(i)) i
      ]..sort((a, b) => g.centers[a].compareTo(g.centers[b]));
      var cursor = box.left;
      for (final i in marked) {
        final label = horizontalLabelRect(i).inflate(4);
        if (label.left > cursor)
          canvas.drawLine(
              Offset(cursor, rulerY),
              Offset(label.left, rulerY),
              Paint()
                ..color = Colors.white54
                ..strokeWidth = 1.4);
        cursor = label.right;
      }
      canvas.drawLine(
          Offset(box.left, rulerY - 11),
          Offset(box.left, rulerY + 11),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 3);
      if (support.row.startIn > 0) {
        final a = Offset(box.right + 42, g.y(0)),
            b = Offset(box.right + 42, g.y(support.row.startIn));
        final paint = Paint()
          ..color = Colors.white70
          ..strokeWidth = 1;
        canvas.drawLine(a, b, paint);
        for (final end in [a, b])
          canvas.drawLine(
              end - const Offset(5, 0), end + const Offset(5, 0), paint);
        final card = RRect.fromRectAndRadius(
            rowStartLabelRect(r).deflate(6), const Radius.circular(4));
        canvas.drawRRect(card, Paint()..color = const Color(0xFF20252B));
        canvas.drawRRect(
            card,
            Paint()
              ..color = const Color(0xFFB53A35)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1);
        _text(canvas, rowStartText(r), rowStartLabelPosition(r),
            vertical: true, color: Colors.white, size: 14);
      }
      final indexes = [
        for (var i = 0; i < pipes.length; i++)
          if (rowIndices![i] == r) i
      ];
      for (var j = 0; j < indexes.length; j++) {
        final i = indexes[j], c = g.center(i);
        if (!readable.contains(i)) continue;
        final labelY = rulerY;
        canvas.drawLine(
            upperGuideStart(i),
            Offset(c.dx, c.dy - g.ods[i] * g.scale / 2 - 2),
            Paint()
              ..color = guideColor(i)
              ..strokeWidth = 1.5);
        labelPaints.add(() => _text(
            canvas, horizontalText(i), Offset(c.dx, labelY),
            color: Colors.greenAccent, size: 14));
      }
    }
    for (final paintLabel in labelPaints) {
      paintLabel();
    }
    final strut = strutDimension;
    if (strut != null) {
      _dimension(canvas, strut.start, strut.end, strut.label,
          vertical: true, labelBetweenTicks: true, color: Colors.white);
    }
    if (pendingCenter != null) {
      // Paint the plus as strokes, not a text label whose background cuts
      // through the circle when the proposed pipe is small.
      canvas.drawCircle(pendingCenter!, pendingRadius,
          Paint()..color = const Color(0xFF0E1318));
      final markerInk = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawCircle(pendingCenter!, pendingRadius, markerInk);
      final arm = pendingRadius * .42;
      canvas.drawLine(pendingCenter! - Offset(arm, 0),
          pendingCenter! + Offset(arm, 0), markerInk);
      canvas.drawLine(pendingCenter! - Offset(0, arm),
          pendingCenter! + Offset(0, arm), markerInk);
    }
    if (selected < 0 || selected >= pipes.length) return;
    final c = g.center(selected);
    final cross = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.5;
    final previous = centerDistances ? previousPipe(selected) : null;
    final horizontalStart = centerDistances
        ? (previous == null ? c.dx : g.center(previous).dx)
        : box.left;
    canvas.drawLine(Offset(horizontalStart, c.dy), c, cross);
    final datumStart = Offset(c.dx, g.y(datumForPipe(selected)));
    canvas.drawLine(upperGuideStart(selected), c, cross);
    _verticalWithGap(
        canvas, datumStart, c, cross, depthLabelRect(selected).inflate(4));
    final datum = datumForPipe(selected);
    final inches = depthMarks[selected];
    _dimension(
        canvas,
        Offset(box.left - 28, g.y(datum)),
        Offset(box.left - 28, c.dy),
        '${format(inches)}″',
        vertical: true,
        labelBetweenTicks: true,
        color: Colors.greenAccent,
        labelBounds: visibleBounds?.call());
    // A distinct end tick makes the selected measurement origin visible.
    canvas.drawLine(
        datumStart - const Offset(11, 0),
        datumStart + const Offset(11, 0),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(covariant _BoxTopPainter oldDelegate) => true;
}

class _RulerPainter extends CustomPainter {
  final String boxWidthText;

  _RulerPainter({required this.boxWidthText});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const tickHeight = 10.0;
    final verticalCenter = size.height / 2;

    canvas.drawLine(
      Offset(0, verticalCenter - tickHeight / 2),
      Offset(0, verticalCenter + tickHeight / 2),
      paint,
    );

    canvas.drawLine(
      Offset(size.width, verticalCenter - tickHeight / 2),
      Offset(size.width, verticalCenter + tickHeight / 2),
      paint,
    );

    final textSpan = TextSpan(
      text: boxWidthText,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
        fontWeight: FontWeight.bold,
      ),
    );
    final textPainter = TextPainter(
      text: textSpan,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();

    final textWidth = textPainter.width;
    const textPadding = 10.0;

    canvas.drawLine(
      Offset(0, verticalCenter),
      Offset(size.width / 2 - textWidth / 2 - textPadding, verticalCenter),
      paint,
    );

    canvas.drawLine(
      Offset(size.width / 2 + textWidth / 2 + textPadding, verticalCenter),
      Offset(size.width, verticalCenter),
      paint,
    );

    textPainter.paint(
      canvas,
      Offset(
        size.width / 2 - textWidth / 2,
        verticalCenter - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _RulerPainter oldDelegate) {
    return oldDelegate.boxWidthText != boxWidthText;
  }
}

class _BeveledButton extends StatelessWidget {
  const _BeveledButton({
    super.key,
    this.active = false,
    required this.onTap,
    required this.child,
  });

  final bool active;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;

    return Container(
      height: 45,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: active
              ? const [
                  Color(0xFF8A1010),
                  Color(0xFFC82828),
                ]
              : enabled
                  ? const [
                      Color(0xFF454548),
                      Color(0xFF2B2D2D),
                    ]
                  : [
                      Colors.grey.shade800,
                      Colors.grey.shade900,
                    ],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF8C8C8C),
          width: 0.9,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Center(child: child),
        ),
      ),
    );
  }
}
