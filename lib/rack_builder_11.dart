import 'help_video_actions.dart';
import 'tablet_tool_body.dart';
import 'package:flutter/material.dart';
import 'package:collection/collection.dart';
import 'package:provider/provider.dart';
import 'rack_state.dart';
import 'bender_fit_notice.dart';
import 'kick_angle_preview.dart';
import 'remembered_bender_setup.dart';
import 'rack_change_editor.dart';
import 'rack_branches.dart';
import 'precise_inches_controller.dart';
import 'kick_rack_handoff.dart';
import 'saved_bend_result.dart';
import 'keypad_5.dart';
import 'keypad_6.dart';
import 'rack_name_dialog.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as bending_data;
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'main_menu_screen.dart';
import 'bender_picker_dialog.dart';
import 'box_layout_mode.dart';
import 'bend_visualization_config.dart';
import 'collapsible_tips_bar.dart';
import 'expanded_rack_view.dart';
import 'app_share.dart';
import 'rack_project_file.dart';
import 'pw_file_button.dart';
import 'pw_pdf_preview.dart';
import 'pw_report.dart';
import 'rack_report.dart';
import 'rigid_conduit_allowances.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  runApp(
    ChangeNotifierProvider(
      create: (_) => RackState(),
      child: const RackBuilder11TestApp(),
    ),
  );
}

class RackBuilder11TestApp extends StatelessWidget {
  const RackBuilder11TestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Rack Builder 11 Test',
      theme: ThemeData.dark(),
      home: const RackBuilderScreen(),
    );
  }
}

const kRed = Color(0xFFE53935);
const kBlack = Colors.black;
const kLight = Colors.white;
const kGreen = Color(0xFF4CAF50); // Added kGreen constant

Future<void> openRackProject(BuildContext context, RackProjectFile file) {
  final workspace = file.restore();
  final expanded = file.expandedStageIds(workspace.branches[workspace.active].rack);
  return Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) =>
    ChangeNotifierProvider(
      create: (_) => workspace.branches.first.rack,
      child: RackBuilderScreen(
        branch: workspace.branches.first,
        restoredWorkspace: workspace,
        restoredProjectName: file.name,
        restoredHubStages: expanded,
      ),
    )));
}

enum _RackFileAction { save, recall, share, open, pdf }

enum _RackResultView { parallel90, offset, rollingOffset, kick90 }

const double _rackPanelWidth = 660;

class RackBuilderScreen extends StatefulWidget {
  final RackBranches? branches;
  final RackBranch? branch;
  final ValueChanged<int>? onBranchSelected;
  final KickRackHandoff? initialKick;
  final SavedBendResult? savedResult;
  final SavedBendResult? editingResult;
  final int? editingStepNumber;
  final List<double> editingRiserCuts;
  final String? savedWallFeedDirection;
  final RackBranches? restoredWorkspace;
  final String? restoredProjectName;
  final Set<Object> restoredHubStages;
  const RackBuilderScreen({
    this.branches,
    this.branch,
    this.onBranchSelected,
    this.initialKick,
    this.savedResult,
    this.editingResult,
    this.editingStepNumber,
    this.editingRiserCuts = const [],
    this.savedWallFeedDirection,
    this.restoredWorkspace,
    this.restoredProjectName,
    this.restoredHubStages = const {},
    super.key,
    this.initialMarkA,
    this.initialMarkB,
    this.initialCut,
    this.initialAngle,
    this.initialGain,
    this.initialTakeup,

    // Offset Starting Point preload
    this.initialDistance,
    this.initialOffsetHeight,
    this.initialHorizontalRoll,
    this.initialOverallLength,
    this.initialSpacing,
    this.initialPipeCount,
    this.initialPipeSizes,
    this.initialFullStick = false,
    this.startInOffsetMode = false,
    this.startInRollingOffsetMode = false,
    this.initialDirection,
    this.initialSpacingIsC2C = true,
    this.initialOffsetLayoutDirection =
        bending_data.OffsetLayoutDirection.towardObstruction,
    this.initialBender,
    this.initialBendingMethod,
    this.initialIsArrowMethod,
    this.initialBenderDirectionReversed,

    // Box Layout Integration
    this.startFromBoxTransition = false,
    this.boxLayoutPipeSizes,
    this.boxLayoutSpacing,
    this.boxLayoutIsCenterToCenter = false,
    this.boxLayoutConduitType,
  });

  final double? initialMarkA;
  final double? initialMarkB;
  final double? initialCut;
  final double? initialAngle;
  final double? initialGain;
  final double? initialTakeup;

  final double? initialDistance;
  final double? initialOffsetHeight;
  final double? initialHorizontalRoll;
  final double? initialOverallLength;
  final double? initialSpacing;
  final int? initialPipeCount;
  final List<String>? initialPipeSizes;
  final bool initialFullStick;
  final bool startInOffsetMode;
  final bool startInRollingOffsetMode;
  final int? initialDirection;
  final bool initialSpacingIsC2C;
  final bending_data.OffsetLayoutDirection initialOffsetLayoutDirection;
  final bending_data.Bender? initialBender;
  final bending_data.BendingMethod? initialBendingMethod;
  final bool? initialIsArrowMethod;
  final bool? initialBenderDirectionReversed;

  final bool startFromBoxTransition;
  final List<String>? boxLayoutPipeSizes;
  final double? boxLayoutSpacing;
  final bool boxLayoutIsCenterToCenter;
  final String? boxLayoutConduitType;

  @override
  State<RackBuilderScreen> createState() => _RackBuilderScreenState();
}

class _RackBuilderScreenState extends State<RackBuilderScreen>
    with TickerProviderStateMixin, RemembersBenderSetup<RackBuilderScreen> {
  late final RackState rack;
  RackBranches? _ownedBranches;
  RackBranches? get _branches => widget.branches ?? _ownedBranches;
  bool _splittingRack = false;
  final ScrollController _scrollCtl = ScrollController();
  final ScrollController _hubScrollCtl = ScrollController();
  final GlobalKey _supportAdderKey = GlobalKey();
  final GlobalKey _nextBendKey = GlobalKey();
  final GlobalKey _benderSectionKey = GlobalKey();
  final GlobalKey _rackSetupContinueKey = GlobalKey();
  final GlobalKey _rackSetupHeightKey = GlobalKey();
  final GlobalKey _numericKeypadKey = GlobalKey();

  late final AnimationController _infoAnimCtrl;
  bool _hasViewedInfo = false;

  int _currentSet = 0;
  bool _isNextRackMode = false;
  bool _isParallel90sMode = false;
  bool _isOffsetMode = false;
  bool _showInfo = false;
  bool _rollingNeedsDirection = false;
  bool _showOffsetInputs = true;
  bool _offsetMeasurementsExpanded = true;
  bool _showRackSetupStart = true;
  bool _showRackSetupOutput = false;
  bool _isRackSetupExpanded = true;
  bool _isRackBenderExpanded = false;
  bool _isRackBendTypeExpanded = false;
  bool _rackSpacingIsCenterToCenter = false;
  bool _spacingReviewExpanded = false;
  String? _acceptedMixedSpacing;
  double? _gapBeforeMixedSizes;
  bool _offsetStartedFromRackSetup = false;
  bool _showRackResults = false;
  _RackResultView? _lastResultView;
  bool _resultCommitted = false;
  Object _resultCommitId = Object();
  SavedBendResult? _resultBeforeRackChange;
  bool _editingContinuingRack = false;
  List<double>? _continuingOffsets;
  String? _continuingLayoutKey;
  String get _rackLayoutKey => '${_rackPipeSizes.join('|')}:${runC2C.text}:$_rackSpacingIsCenterToCenter';
  bool get _lastResultCommitted => _resultCommitted;
  set _lastResultCommitted(bool value) {
    _resultCommitted = value;
    if (value) _resultBeforeRackChange = null;
  }
  void _beginNewBendResult() {
    rack.clearRigidAllowances();
    _maximizedKickStub = null;
    _resultCommitId = Object();
    _lastResultCommitted = false;
    _boxPanelEntryHeight = null;
    _panelBackOf90 = null;
    _panelCutResult = null;
  }
  bool _viewingLatestResult = false;
  int _rackPipeCount = 0;
  int _selectedRackPipe = 0;
  String _rackConduitType = 'EMT';
  String _rackDefaultPipeSize = ''; // Clear default
  String? _selectedRackBenderBrand;
  bool _skipRackBenderForNow = false;
  bool _parallel90ShowResults = false;
  bool _showParallel90Measurements = true;
  String _parallel90Direction = 'right';
  bool _isKick90sMode = false;
  bool _showKickMeasurements = true;
  bool _showKickTypeSelector = false;
  bool _choosingNextBend = false;
  bool _isProjectHubVisible = false;
  bool _showHubGuidance = true;
  Timer? _hubGuidanceTimer;

  String _selectedKickStyle = 'Parallel';
  String _selectedKickType = 'Parallel';

  bool _hubRecentlyUpdated = false;
  Object? _editingSegmentId;
  int? get _editingSegmentIndex => rack.segmentIndex(_editingSegmentId);
  set _editingSegmentIndex(int? index) {
    _editingSegmentId = index == null ? null : rack.runSequence[index].id;
  }
  int? _editingSupportIndex;
  double? _insertSupportAfter;
  final Set<Object> _expandedHubIds = {};
  bool _isAddingStraightSegment = false;
  int _straightSticksCount = 1;
  String? _straightAddedMessage;
  Object? _straightFeedbackId;
  Timer? _straightFeedbackTimer;
  bool _startingPointFullStick = false;
  bool _skipStartingPoint = false;
  bool _reviewingStartingPoint = false;

  RunSegment? get _savedStartingPoint {
    if (rack.runSequence.isEmpty) return null;
    final first = rack.runSequence.first;
    return first.isBoxTransition || first.label == 'Initial Run' ? first : null;
  }
  bool _latestParallel90WasStartingPoint = false;
  String _startingPointMode = 'Straight'; // 'Straight' or '90Up'

  bool _showKickTypeCard = true;
  bool _kickTypeConfirmed = false;
  bool _kickHandoffActive = false;
  bool _kickMeasurementsExpanded = true;
  bool _showKickBendingMethodCard = false;
  bool _showTravelField = false;
  bool _kickBendingMethodConfirmed = false;
  bool _finishingMaxKickStub = false;
  double? _maximizedKickStub;
  bool get _kickMaxStubActive => _maximizedKickStub != null &&
      (kickStubCtl.inches - _maximizedKickStub!).abs() < 1e-8;
  bool _showOffsetBendingMethod = false;
  bool _showOffsetGeometryResults = false;
  bool _spacingInteracted = false;
  bool _spacingErrorGlow = false;
  bool _benderWarningActive = false;
  bool _strutLengthManuallyEdited = false;
  bool _showKickResultAlternative = false;
  Timer? _kickResultTimer;
  Timer? _spacingErrorTimer;
  bool _showSpacingError = false;

  Object? _editingSupportParentSegmentId;
  int? get _editingSupportParentSegmentIndex => rack.segmentIndex(_editingSupportParentSegmentId);
  set _editingSupportParentSegmentIndex(int? index) {
    _editingSupportParentSegmentId = index == null ? null : rack.runSequence[index].id;
  }
  bool _editingSupportIsIncoming = false;

  bool get _isRackBenderSetupComplete => _selectedRackBenderBrand != null;

  String _kickVerticalDirection = 'up';
  String _kickDirection = 'right';
  bool _rackNextBendMode = false;
  bending_data.BendingMethod _kickMarkMethod =
      bending_data.BendingMethod.centerline;
  bending_data.Bender? _selectedRackBender;
  String? _rackBenderMatchError;
  final Map<String, bending_data.Bender> _rackBenderByPipeKey = {};
  final List<String> _rackPipeSizes = [];
  String _rackBenderMemoryKey() {
    return '${_rackConduitType}_${_selectedRackPipeSizeKey()}';
  }

  String get _offsetAssetPath {
    if (rack.offsetDirectionSign == -1) {
      return 'assets/images/rack_builder/parallel_offset_left.png';
    } else if (rack.offsetDirectionSign == 1) {
      return 'assets/images/rack_builder/parallel_offset_right.png';
    }
    // Older rolling results can carry an Up/Down direction. They still need
    // a valid illustrative photo; never pass an empty asset to Image.asset.
    if (rack.isRollingMode) {
      return 'assets/images/rack_builder/parallel_offset_right.png';
    }
    return ''; // Placeholder for Up/Down
  }

  String get _parallel90AssetPath {
    return _parallel90Direction == 'left'
        ? 'assets/images/rack_builder/parallel_90s_left.png'
        : 'assets/images/rack_builder/parallel_90s_right.png';
  }

  bool get _usesTopViewKick =>
      _selectedKickStyle == 'Parallel' || _selectedKickStyle == 'Forward';

  String get _kickPlanDirection =>
      _kickVerticalDirection == 'up' ? 'right' : 'left';

  String get _kickOutletDirection =>
      _kickDirection == 'right' ? 'down' : 'up';

  String get _kickVisualVariant {
    if (_usesTopViewKick && widget.savedResult != null) {
      final asset = widget.savedResult!.settings['asset'];
      final photos = kickPictureAssets[_selectedKickStyle]!;
      final variant = photos.entries.firstWhereOrNull((entry) => entry.value == asset);
      if (variant != null) return variant.key;
    }
    return '$_kickVerticalDirection${_kickDirection == 'left' ? 'Left' : 'Right'}';
  }

  String get _kickVisualVariantLabel =>
      '${_kickVerticalDirection == 'up' ? 'UP' : 'DOWN'} + ${_kickDirection.toUpperCase()}';

  String get _kickInstallationLabel {
    if (_usesTopViewKick) {
      final saved = widget.savedResult?.settings;
      if (saved != null && !saved.containsKey('kickVerticalTurn')) {
        return _kickVisualVariantLabel;
      }
      final direction = saved?['kickDirection'] ?? _kickPlanDirection;
      final turn = saved?['kickVerticalTurn'] ?? _kickOutletDirection;
      return 'Kick $direction · 90° $turn';
    }
    return _kickVisualVariantLabel;
  }

  String? get _kickAssetPath =>
      kickPictureAssets[_selectedKickStyle]?[_kickVisualVariant];

  // --- Custom Bender State ---
  // --- Custom Bender State ---
  bool _isEditMode = false;
  bool _isNewBender = false; // Flag to distinguish between Creating and Editing
  final List<bending_data.Bender> _customBenders = [];
  bool _isNameEntryMode = false;
  String _customBenderName = '';
  final TextEditingController _customNameCtl = TextEditingController();

  final TextEditingController rackPipeCountCtl = TextEditingController();
  final TextEditingController runC2C = TextEditingController();
  final TextEditingController boxC2C = TextEditingController();
  final TextEditingController stubCtl = TextEditingController();
  final kickStubCtl = PreciseInchesController();
  final legCtl = PreciseInchesController();
  final TextEditingController offsetDistanceCtl = TextEditingController();
  final TextEditingController offsetHeightCtl = TextEditingController();
  final TextEditingController offsetOverallCtl = TextEditingController();
  final TextEditingController offsetAngleCtl = TextEditingController();
  final _offsetContinueKey = GlobalKey();
  final TextEditingController kickHeightCtl = TextEditingController();
  final TextEditingController kickAngleCtl = TextEditingController();
  final TextEditingController kickMatchBendCtl = TextEditingController();
  final TextEditingController kickLegCtl = TextEditingController();

  // Custom Bender Controllers
  final TextEditingController takeUpCtl = TextEditingController();
  final TextEditingController gainCtl = TextEditingController();
  final TextEditingController radiusCtl = TextEditingController();
  final TextEditingController setbackCtl = TextEditingController();
  final TextEditingController travelCtl = TextEditingController();
  final TextEditingController nextRackDistanceCtl = TextEditingController();
  final TextEditingController straightRunLengthCtl = TextEditingController();
  final TextEditingController supportPosCtl = TextEditingController();
  final TextEditingController distanceFromBoxCtl = TextEditingController();

  final TextEditingController rollingVerticalCtl = TextEditingController();
  final TextEditingController rollingHorizontalCtl = TextEditingController();
  final TextEditingController rollingDistanceCtl = TextEditingController();
  final TextEditingController rollingOverallCtl = TextEditingController();
  final TextEditingController rollingAngleCtl = TextEditingController();
  final TextEditingController startingPointDistanceCtl =
      TextEditingController();
  final TextEditingController wallToSupportCtl = TextEditingController();
  final TextEditingController firstSupportFromBoxCtl = TextEditingController();
  final TextEditingController rackDefaultPipeSizeCtl = TextEditingController();
  final TextEditingController firstSupportPosCtl = TextEditingController();
  final TextEditingController strutLengthCtl = TextEditingController();
  final TextEditingController _strutFloorHeightCtl = TextEditingController();
  final TextEditingController _boxFloorHeightCtl = TextEditingController();
  final TextEditingController _panelFloorHeightCtl = TextEditingController();
  SavedBendResult? _panelCutResult;
  SavedBendResult? get _resultWithPanelCuts => widget.savedResult ??
      _panelCutResult;
  SavedPipeResult? get _selectedPanelCut {
    final result = _resultWithPanelCuts;
    if (result == null || result.panelStraightCuts.isEmpty ||
        rack.selectedPipeIndex >= result.pipes.length) return null;
    return result.pipes[rack.selectedPipeIndex];
  }
  double? _boxPanelEntryHeight;
  double? _panelBackOf90;
  late _FloorHeightInput _floorHeightInput;
  bool get _editingStrutFloorHeight => _activeController == _strutFloorHeightCtl;
  bool get _editingBoxFloorHeight => _activeController == _boxFloorHeightCtl;
  bool get _editingPanelFloorHeight => _activeController == _panelFloorHeightCtl;
  bool get _editingFloorHeight =>
      _editingStrutFloorHeight || _editingBoxFloorHeight || _editingPanelFloorHeight;

  String get _panelDirection => _isKick90sMode ? _kickOutletDirection : _parallel90Direction;
  String get _panelHeightWarning => 'The box or panel entry must be '
      '${_panelDirection == 'up' ? 'above' : 'below'} the back of the 90.';

  double? _panelDrop(double? back, double? entry) {
    if (back == null || entry == null) return null;
    final drop = (entry - back) * (_panelDirection == 'up' ? 1 : -1);
    return drop.isFinite && drop > 0 ? drop : null;
  }

  bool _isKeypadVisible = false;
  TextEditingController? _activeController;
  bool _clearOnNextInput = false;
  void _sendPipeProgressionOffsetsToRackState() {
    // Sync _rackPipeSizes with _rackPipeCount first to prevent RangeErrors
    while (_rackPipeSizes.length < _rackPipeCount) {
      _rackPipeSizes
          .add(_rackDefaultPipeSize.isEmpty ? '1/2"' : _rackDefaultPipeSize);
    }
    if (_rackPipeSizes.length > _rackPipeCount && _rackPipeCount > 0) {
      _rackPipeSizes.removeRange(_rackPipeCount, _rackPipeSizes.length);
    }

    final diameters = _rackPipeSizes.take(_rackPipeCount).map(_rackPipeOd).toList();
    final offsets = _rackCenterOffsets(diameters);
    rack.setPipeODs(diameters.asMap());
    if (_continuingLayoutKey != _rackLayoutKey ||
        _continuingOffsets?.length != offsets.length) {
      _continuingOffsets = null;
      _continuingLayoutKey = null;
    }
    rack.setPipeProgressionOffsets(offsets, sizes: _rackPipeSizes);

    // Restore every assigned size after edits; a global brand must not replace
    // another size group's chosen bender.
    for (final size in _rackPipeSizes.toSet()) {
      final key = '${_rackConduitType}_${_rackPipeSizeKey(size)}';
      final assigned = _rackBenderByPipeKey[key] ??
          (lastBenderBrand == null ? null : RememberedBenderSetup.resolve(
            brand: lastBenderBrand, size: _rackPipeSizeKey(size),
            type: _rackBendingConduitType(), custom: _customBenders));
      if (assigned != null) {
        _rackBenderByPipeKey[key] = assigned;
        rack.assignBenderToSize(assigned);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    rack = Provider.of<RackState>(context, listen: false);
    _ownedBranches = widget.restoredWorkspace;
    if (widget.savedResult != null) {
      final saved = widget.savedResult!;
      _infoAnimCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 3));
      _isParallel90sMode = saved.settings['view'] == 'parallel90';
      _isOffsetMode = saved.settings['view'] == 'offset';
      _isKick90sMode = saved.settings['view'] == 'kick90';
      _parallel90Direction = saved.settings['direction']!;
      // Older in-session snapshots used the former display name.
      _selectedKickStyle = saved.settings['style'] == 'Across'
          ? 'Parallel' : saved.settings['style']!;
      _kickDirection = saved.settings['kickTurnArrow'] ?? saved.settings['kickDirection']!;
      _kickVerticalDirection = saved.settings['kickVertical']!;
      _rackPipeCount = saved.pipes.length;
      _rackPipeSizes.addAll(saved.pipes.map((p) => p.size));
      _selectedRackPipe = rack.selectedPipeIndex;
      _currentSet = _selectedRackPipe ~/ 3;
      return;
    }
    _loadCustomBenders();

    takeUpCtl.addListener(_updateSetback);
    gainCtl.addListener(_updateSetback);
    gainCtl.addListener(_updateRadiusFromGain);
    radiusCtl.addListener(_updateGainFromRadius);

    // Initial state: Focus on Pipe Count, but hide keypad so user can read info bar
    _activeController = rackPipeCountCtl;
    _isKeypadVisible = false;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.editingResult case final saved?) {
        _restoreBendForEditing(saved);
        return;
      }
      if (widget.branch != null) {
        _loadBranchConfiguration(widget.branch!);
        _goToChooseNextBend();
        if (widget.restoredProjectName != null) {
          _toggleProjectHub();
          final workspace = _branches!;
          if (identical(workspace.branches[workspace.active].rack, rack)) {
            setState(() => _expandedHubIds.addAll(widget.restoredHubStages));
          }
        }
        return;
      }

      if (widget.startFromBoxTransition) {
        setState(() {
          _rackPipeCount = widget.boxLayoutPipeSizes?.length ?? 0;
          _rackPipeSizes.clear();
          if (widget.boxLayoutPipeSizes != null) {
            _rackPipeSizes.addAll(widget.boxLayoutPipeSizes!);
          }
          _rackDefaultPipeSize =
              _rackPipeSizes.isNotEmpty ? _rackPipeSizes.first : '1/2"';

          final double spacing = widget.boxLayoutSpacing ?? 0.0;
          runC2C.text = RackState.inchFmt(spacing);
          _rackSpacingIsCenterToCenter = widget.boxLayoutIsCenterToCenter;
          _spacingInteracted = true; // Explicit choice supplied by the handoff.
          _rackConduitType = widget.boxLayoutConduitType ?? 'EMT';

          rackPipeCountCtl.text = _rackPipeCount.toString();
          rackDefaultPipeSizeCtl.text = _rackDefaultPipeSize;
          distanceFromBoxCtl.text = '0"';

          rack.initializeFromBoxLayout(
            pipeSizes: _rackPipeSizes,
            spacing: spacing,
            isCenterToCenter: _rackSpacingIsCenterToCenter,
            conduitType: _rackConduitType,
          );

          _showRackSetupOutput = true;
          _isRackSetupExpanded = false;
          _isRackBenderExpanded = true;
          _isRackBendTypeExpanded = false;
        });
        _sendPipeProgressionOffsetsToRackState();
      }

      // Offset Starting Point preload path.
      if (widget.startInOffsetMode || widget.startInRollingOffsetMode) {
        _showRackSetupStart = false;

        _isOffsetMode = true;
        _isNextRackMode = true;
        _showRackSetupOutput = true;

        _rackConduitType = widget.boxLayoutConduitType ?? 'EMT';
        if (_rackConduitType == 'Rigid') _rackConduitType = 'RMC';
        rack.setConduitType(_rackConduitType);

        _rackSpacingIsCenterToCenter = widget.initialSpacingIsC2C;
        _spacingInteracted = true;
        if (widget.initialDirection == -1) {
          rack.startOffsetLeft();
        } else if (widget.initialDirection == 1) {
          rack.startOffsetRight();
        } else if (widget.initialDirection == 2) {
          rack.startOffsetDown();
        } else {
          rack.startOffsetUp();
        }
        if (widget.startInRollingOffsetMode) {
          rack.startRollingOffset();
        }

        setState(() {
          _rackPipeCount = widget.initialPipeCount ?? 3;
          _rackPipeSizes.clear();
          _rackPipeSizes.addAll(widget.initialPipeSizes ?? []);

          // Guard: Sync sizes list immediately
          while (_rackPipeSizes.length < _rackPipeCount) {
            _rackPipeSizes.add(
                _rackDefaultPipeSize.isEmpty ? '1/2"' : _rackDefaultPipeSize);
          }

          runC2C.text = RackState.inchFmt(widget.initialSpacing ?? 2.0);

          _showRackResults = true;
          _showOffsetInputs = false;
          _lastResultView = widget.startInRollingOffsetMode
              ? _RackResultView.rollingOffset
              : _RackResultView.offset;
          _lastResultCommitted = false;
        });

        if (widget.startInRollingOffsetMode) {
          _rollingNeedsDirection = widget.initialDirection == null;
          rack.setFullStick(widget.initialFullStick);

          rack.setRollingOffsetInputs(
            distanceToObstruction: widget.initialDistance ?? 0,
            verticalOffset: widget.initialOffsetHeight ?? 0,
            horizontalOffset: widget.initialHorizontalRoll ?? 0,
            overallLengthValue: widget.initialOverallLength ?? 0,
            bendAngleValue: widget.initialAngle ?? 0,
            layoutDirection: widget.initialOffsetLayoutDirection,
          );
        } else {
          rack.setFullStick(widget.initialFullStick);
          rack.setOffsetInputs(
            distanceToObstruction: widget.initialDistance ?? 0,
            offsetHeightValue: widget.initialOffsetHeight ?? 0,
            overallLengthValue: widget.initialOverallLength ?? 0,
            bendAngleValue: widget.initialAngle ?? 0,
            layoutDirection: widget.initialOffsetLayoutDirection,
          );
        }
      }

      if (widget.initialSpacing != null) {
        runC2C.text = RackState.inchFmt(widget.initialSpacing!);
        rack.setSpacing(widget.initialSpacing!);
      }

      if (widget.startInRollingOffsetMode) {
        if (widget.initialDistance != null) {
          rollingDistanceCtl.text = RackState.inchFmt(widget.initialDistance!);
        }
        if (widget.initialOffsetHeight != null) {
          rollingVerticalCtl.text =
              RackState.inchFmt(widget.initialOffsetHeight!);
        }
        if (widget.initialHorizontalRoll != null) {
          rollingHorizontalCtl.text =
              RackState.inchFmt(widget.initialHorizontalRoll!);
        }
        if (widget.initialOverallLength != null) {
          rollingOverallCtl.text =
              RackState.inchFmt(widget.initialOverallLength!);
        }
        if (widget.initialAngle != null && widget.initialAngle! > 0) {
          rollingAngleCtl.text =
              widget.initialAngle!.toString().replaceAll('.0', '');
        }
      } else {
        if (widget.initialDistance != null) {
          offsetDistanceCtl.text = RackState.inchFmt(widget.initialDistance!);
        }
        if (widget.initialOffsetHeight != null) {
          offsetHeightCtl.text = RackState.inchFmt(widget.initialOffsetHeight!);
        }
        if (widget.initialOverallLength != null) {
          offsetOverallCtl.text =
              RackState.inchFmt(widget.initialOverallLength!);
        }
        if (widget.initialAngle != null && widget.initialAngle! > 0) {
          offsetAngleCtl.text =
              widget.initialAngle!.toString().replaceAll('.0', '');
        }
      }

      _updateTextControllers();
      _sendPipeProgressionOffsetsToRackState(); // Force sync of multi-pipe data
      _clearRackBenderIfPipeChanged();
      if (widget.startInOffsetMode || widget.startInRollingOffsetMode) {
        _applyInitialBenderHandoff();
        // Imported offsets open directly on Results: save the fully initialized
        // result now, using the same identity that Next Bend checks.
        _commitVisibleResultIfNeeded();
      }
      if (widget.initialKick != null) _applyInitialKickHandoff();
    });
    _updateTextControllers();
    rack.addListener(_onRackStateChanged);
    stubCtl.addListener(() => setState(() {}));
    legCtl.addListener(() => setState(() {}));
    runC2C.addListener(() => setState(() {}));
    distanceFromBoxCtl.addListener(_syncStartingPointCalculations);
    wallToSupportCtl.addListener(_syncStartingPointCalculations);
    firstSupportPosCtl.addListener(_syncStartingPointCalculations);

    _infoAnimCtrl = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    if (_ownedBranches != null) {
      // Child providers own their branch states; the caller owns the main rack.
      _ownedBranches = null;
    }
    _infoAnimCtrl.dispose();
    _kickResultTimer?.cancel();
    _spacingErrorTimer?.cancel();
    _straightFeedbackTimer?.cancel();
    rack.removeListener(_onRackStateChanged);

    rackPipeCountCtl.dispose();
    runC2C.dispose();
    boxC2C.dispose();
    stubCtl.dispose();
    kickStubCtl.dispose();
    legCtl.dispose();

    kickHeightCtl.dispose();
    kickAngleCtl.dispose();
    kickMatchBendCtl.dispose();
    kickLegCtl.dispose();

    offsetDistanceCtl.dispose();
    offsetHeightCtl.dispose();
    offsetOverallCtl.dispose();
    offsetAngleCtl.dispose();
    rollingVerticalCtl.dispose();
    rollingHorizontalCtl.dispose();
    rollingDistanceCtl.dispose();
    rollingOverallCtl.dispose();
    rollingAngleCtl.dispose();
    rackDefaultPipeSizeCtl.dispose();
    _customNameCtl.dispose();
    takeUpCtl.dispose();
    gainCtl.dispose();
    radiusCtl.dispose();
    setbackCtl.dispose();
    travelCtl.dispose();
    distanceFromBoxCtl.dispose();
    startingPointDistanceCtl.dispose();
    straightRunLengthCtl.dispose();
    supportPosCtl.dispose();
    nextRackDistanceCtl.dispose();
    wallToSupportCtl.dispose();
    firstSupportFromBoxCtl.dispose();
    firstSupportPosCtl.dispose();
    strutLengthCtl.dispose();
    _strutFloorHeightCtl.dispose();
    _boxFloorHeightCtl.dispose();
    _panelFloorHeightCtl.dispose();

    super.dispose();
  }

  bool get _isMixedSizes {
    if (_rackPipeSizes.isEmpty) return false;
    final first = _rackPipeSizes.first;
    return _rackPipeSizes.any((s) => s != first);
  }

  String get _rackSetupInfoText {
    if (_isParallel90sMode && !_parallel90ShowResults) {
      return 'Building from INSIDE 90. Outer pipes grow to maintain spacing. Tap MAX PIPE to calculate the longest possible run for a 120" stick.';
    }
    if (_choosingNextBend ||
        (!_shouldShowStartingPointMenu && _isRackBendTypeExpanded)) {
      final confirmation = rack.runSequence.isNotEmpty &&
              rack.runSequence.last.type == RunSegmentType.straight
          ? 'Your straight pieces have been added to the Hub.\n\n' : '';
      final canRoutePipes =
          rack.runSequence.any((stage) => stage.type == RunSegmentType.bend);
      return '${confirmation}Choose your next bend or add a straight section. '
          'Use 10-foot sticks or enter a custom straight length.'
          '${canRoutePipes ? '\n\nContinue / Branch / End Pipes is optional. Use it to change which pipes continue, branch onto a new rack, or end here.' : ''}';
    }

    if (_isRackBenderExpanded) {
      return 'Assign a bender to each pipe size. Tap a pipe circle to select its size group. '
          'Use the back arrow to change pipe sizes in Rack Setup. You can also create a custom bender.\n'
          '(Hand benders for RMC are one size larger.)';
    }

    if (_isRackBendTypeExpanded) {
      return 'Choose a straight section or a 90° up from the box. If you set a strut height in Rack Setup, '
          'enter the height to the top of the box to calculate the rise. You can also enter the rise manually. '
          'Enter the off-wall distance or choose Full Stick. Straight riser pieces are added when needed.';
    }

    if (_isRackSetupExpanded || !_showRackSetupOutput) {
      return 'Choose your pipe count, type, and size, then enter the spacing. '
          'Tap the keypad checkmark after each entry to confirm it. '
          'Enter the height from the finished floor to the top or bottom of the strut to continue.\n\n'
          'Use Rack Builder to plan the run. Tap H to open the Hub and review bends, supports, and material totals as you add them.';
    }

    if (_rackSpacingIsCenterToCenter && _isMixedSizes) {
      return 'Swipe left or right to see more pipes and sizes. Tap a pipe circle to change its size. '
          'Mixed sizes can have different clear gaps at equal center spacing. Use the Spacing card above the rack dimensions to choose.';
    }

    return 'Review your rack configuration. Swipe left or right to see more pipes and sizes. '
        'Tap a pipe circle to change its size, or press Continue to select your bender and starting point.';
  }

  List<String> _getUnassignedSizes() {
    final allUniqueSizes = _rackPipeSizes.toSet();
    final List<String> unassigned = [];

    for (var size in allUniqueSizes) {
      final key = '${_rackConduitType}_${_rackPipeSizeKey(size)}';
      if (!_rackBenderByPipeKey.containsKey(key)) {
        unassigned.add(size);
      }
    }
    return unassigned;
  }



  void _updateWallFromSupport() {
    final supportVal = RackState.parseInches(firstSupportPosCtl.text);
    if (supportVal > 0) {
      final wallVal = supportVal + rack.supportDepth;
      wallToSupportCtl.text = RackState.inchFmt(wallVal).replaceAll('"', '');
    }
  }

  void _syncStartingPointCalculations() {
    setState(() {});
  }

  void _resetRackSetup() {
    _hideKeypad();
    _spacingReviewExpanded = false;
    _acceptedMixedSpacing = null;
    _gapBeforeMixedSizes = null;

    setState(() {
      rackPipeCountCtl.clear();
      rackDefaultPipeSizeCtl.text = ''; // Fully clear
      runC2C.clear();
      boxC2C.clear();

      stubCtl.clear();
      legCtl.clear();

      offsetHeightCtl.clear();
      offsetAngleCtl.clear();
      offsetDistanceCtl.clear();
      offsetOverallCtl.clear();

      rollingVerticalCtl.clear();
      rollingHorizontalCtl.clear();
      rollingAngleCtl.clear();
      rollingDistanceCtl.clear();
      rollingOverallCtl.clear();

      kickStubCtl.clear();
      kickHeightCtl.clear();
      kickAngleCtl.clear();
      kickMatchBendCtl.clear();
      kickLegCtl.clear();
      _selectedRackPipe = 0;
      _currentSet = 0;
      _rackDefaultPipeSize = '';
      _rackPipeSizes.clear();

      _showRackSetupOutput = false;
      _rackSpacingIsCenterToCenter = false;

      _rackBenderByPipeKey.clear();
      _clearRackBenderSelection();

      _choosingNextBend = false;
      _rackNextBendMode = false;

      _isOffsetMode = false;
      _isParallel90sMode = false;
      _isNextRackMode = false;
      _isKick90sMode = false;

      _parallel90ShowResults = false;
      _showParallel90Measurements = true;

      _showKickMeasurements = true;
      _showKickTypeSelector = false;
      _kickMeasurementsExpanded = true;
      _kickBendingMethodConfirmed = false;

      _showRackResults = false;
      _lastResultView = null;
      _resultBeforeRackChange = null;
      _editingContinuingRack = false;
      _continuingOffsets = null;
      _continuingLayoutKey = null;
      _beginNewBendResult();
      _reviewingStartingPoint = false;
      _latestParallel90WasStartingPoint = false;
      _lastResultCommitted = false;
      _viewingLatestResult = false;
      _rollingNeedsDirection = false;
      _skipStartingPoint = false;

      _showRackSetupStart = true;
      _isRackSetupExpanded = true;
      _isRackBenderExpanded = false;
      _isRackBendTypeExpanded = false;

      firstSupportFromBoxCtl.clear();
      firstSupportPosCtl.clear();
      strutLengthCtl.clear();
      _strutLengthManuallyEdited = false;
      _activeController = rackPipeCountCtl;
      _isKeypadVisible = false;
      _clearOnNextInput = true;
      _spacingInteracted = false;
      _showHubGuidance = true; // Reset guidance for new run
    });

    rack.clearRunSequence();
    rack.setRackBenderBrand(null);
    rack.setFloorReference(null, fromBox: false);
    rack.setFloorReference(null, fromBox: true);
    rack.setSpacing(0);
    rack.setIsFromBox(false);
    rack.setPipeProgressionOffsets(
        []); // This now ensures at least one pipe remains
    rack.setParallel90BenderData(gain: 0, takeup: 0, clr: 0, pipeOD: 0);
    rack.setStubLength(0);
    rack.setLegLength(0);

    rack.setOffsetInputs(
      distanceToObstruction: 0,
      offsetHeightValue: 0,
      overallLengthValue: 0,
      bendAngleValue: 0,
    );

    rack.setRollingOffsetInputs(
      distanceToObstruction: 0,
      verticalOffset: 0,
      horizontalOffset: 0,
      overallLengthValue: 0,
      bendAngleValue: 0,
    );

    rack.setKick90Inputs(
      stub: 0,
      height: 0,
      leg: 0,
      angle: 0,
      matchBendDistance: 0,
      gain: 0,
      takeup: 0,
      pipeOD: 0,
      clr: 0,
      method: _kickMarkMethod,
      style: Kick90RackStyle.parallel,
    );
  }

  void _clearRackBenderSelection() {
    clearActiveBenderSetup();
    _isEditMode = false;
    _isNewBender = false;
    _isNameEntryMode = false;
    _customBenderName = '';
    _rackBenderMatchError = null;
    _selectedRackBender = null;
    _selectedRackBenderBrand = null;
    _skipRackBenderForNow = false;
    _syncControllersToBender(null);
  }

  void _resetRackBender() {
    _hideKeypad();
    setState(() {
      _rackBenderByPipeKey.remove(_rackBenderMemoryKey());
      _clearRackBenderSelection();
    });
    rack.clearBenderForSize(_selectedRackPipeSizeKey(), _rackBendingConduitType());
  }

  void _resetBendType() {
    _hideKeypad();

    setState(() {
      _isOffsetMode = false;
      _isParallel90sMode = false;
      _isNextRackMode = false;
      _isKick90sMode = false;

      _parallel90ShowResults = false;
      _showParallel90Measurements = true;

      _showOffsetInputs = true;
      _showRackResults = false;
      _rollingNeedsDirection = true;
      _skipStartingPoint = false;

      // Clear starting point inputs
      startingPointDistanceCtl.clear();
      distanceFromBoxCtl.clear();
      wallToSupportCtl.clear();
      firstSupportPosCtl.clear();
      _startingPointFullStick = false;
      _startingPointMode = 'Straight';
    });

    // Clear starting point segments from Hub to restore the view
    final toRemove = <int>[];
    for (int i = 0; i < rack.runSequence.length; i++) {
      final seg = rack.runSequence[i];
      if (seg.label.contains('90° Up') || seg.label.contains('Initial Run')) {
        toRemove.add(i);
      }
    }
    for (final i in toRemove.reversed) {
      rack.removeSegment(i);
    }
  }

  void _resetKickInputsOnly() {
    _showKickTypeCard = true;
    _kickTypeConfirmed = false;
    _showKickBendingMethodCard = false;
    kickStubCtl.clear();
    kickHeightCtl.clear();
    kickAngleCtl.clear();
    kickMatchBendCtl.clear();
    kickLegCtl.clear();
    _showKickMeasurements = true;
    _showKickTypeSelector = false;
    _kickMeasurementsExpanded = true;
    _activeController = kickHeightCtl;
    _isKeypadVisible = false;
    _clearOnNextInput = true;
  }

  void _align90Ends() {
    _saveStateFromActiveController();
    _sendPipeProgressionOffsetsToRackState();
    rack.setParallel90Direction(_parallel90Direction);
    rack.setStubLength(RackState.parseInches(stubCtl.text));
    rack.setLegLength(legCtl.inches);
    final maxLeg = rack.parallel90MaxFittingLegLength;
    if (maxLeg == null) {
      _showRack90Warning(
        'This rack 90 needs more room than a 120-inch stick allows. '
        'Adjust the distance to the back of the 90 or reduce rack spacing.',
      );
      return;
    }
    // Preserve the exact full-stick length independently of fractional display.
    final leg = maxLeg;
    setState(() {
      legCtl.setInches(leg);
    });
    rack.setLegLength(leg);
  }

  void _showRack90Warning(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        duration: const Duration(seconds: 8),
        backgroundColor: Colors.orange.shade800,
        content: Text(message,
            style: const TextStyle(
                color: Colors.black, fontWeight: FontWeight.w700)),
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.black,
          onPressed: messenger.hideCurrentSnackBar,
        ),
      ));
  }

  Widget _parallel90Arrow(String direction, int quarterTurns) => Expanded(
    child: Semantics(
      label: '90 $direction',
      button: true,
      selected: _parallel90Direction == direction,
      child: _BeveledButton(
        key: ValueKey('rack-90-$direction'),
        active: _parallel90Direction == direction,
        onTap: () {
          if (_parallel90Direction == direction) return;
          if (_editingPanelFloorHeight) {
            _saveStateFromActiveController();
            _hideKeypad();
          }
          setState(() {
            _parallel90Direction = direction;
            rack.setParallel90Direction(direction);
          });
        },
        child: ExcludeSemantics(
          child: RotatedBox(
            quarterTurns: quarterTurns,
            child: const Text('➜', style: TextStyle(
              color: kLight, fontSize: 24, fontWeight: FontWeight.w900,
            )),
          ),
        ),
      ),
    ),
  );

  Widget _buildParallel90sInputs() {
    final startingPoint = _savedStartingPoint;
    if (_parallel90ShowResults && rack.isFromBox && startingPoint != null) {
      final settings = startingPoint.savedResult?.settings;
      final distance = double.tryParse(settings?['boxToStrut'] ?? settings?['boxToRack'] ?? '');
      final reference = settings?['boxStrutReference'] ?? settings?['boxRackReference'] ?? 'rack';
      final profile = RackBoxStartPainter.fromStage(rack, startingPoint);
      return Container(
        key: const ValueKey('rack-starting-point-measurements'),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFC0C0C0), width: 1.5),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Starting-point measurements',
              style: TextStyle(color: kLight, fontSize: 16, fontWeight: FontWeight.w800)),
          if (distance != null)
            _hubDetailRow('Box top to ${reference.toLowerCase()}', RackState.inchFmt(distance)),
          _hubDetailRow('Rise to back of 90', RackState.inchFmt(profile.rise)),
          _hubDetailRow('Off wall', RackState.inchFmt(profile.run)),
          const SizedBox(height: 8),
          _BeveledButton(
            key: const ValueKey('rack-90-measurement-action'),
            onTap: () => setState(() => _showParallel90Measurements = false),
            child: const Text('Hide Measurements', style: TextStyle(color: kLight)),
          ),
        ]),
      );
    }
    final double stub = RackState.parseInches(stubCtl.text);
    final double tail = legCtl.inches;
    final onWall = rack.parallel90OnWall;
    final backOf90 = _isVertical90 && !rack.isFromBox
        ? (_parallel90Direction == 'up' ? rack.floorElevation?.backOfUp90
            : rack.floorElevation?.backOfDown90) ?? _panelBackOf90
        : null;
    final double lastPipeLength = rack.parallel90LongestCutLength +
        (stub - rack.stubLength) + (tail - rack.legLength);
    final bool exceeds10ft = lastPipeLength > 120.001;
    return Column(
      children: [
        if (_isParallel90sMode &&
            (!_parallel90ShowResults || _showParallel90Measurements)) ...[
          _Parallel90MeasurementsCard(
            stubCtl: stubCtl,
            legCtl: legCtl,
            spacingCtl: runC2C,
            activeController: _activeController,
            isCenterToCenter: _rackSpacingIsCenterToCenter,
            onStubTap: () => _showKeypad(stubCtl),
            onLegTap: () => _showKeypad(legCtl, preserveValue: onWall),
            onSpacingTap: () => _showKeypad(runC2C),
            panelHeightField: _isVertical90 && !rack.isFromBox
                ? _panelHeightRow(backOf90) : null,
            onAlignEnds: _align90Ends,
            showSpacing: !onWall,
            onSpaceBetweenTap: () {
              setState(() {
                _rackSpacingIsCenterToCenter = false;
              });
              _sendPipeProgressionOffsetsToRackState();
            },
            onCenterToCenterTap: () {
              setState(() {
                _rackSpacingIsCenterToCenter = true;
              });
              _sendPipeProgressionOffsetsToRackState();
            },
            isFromBox: rack.isFromBox,
            distanceFromBoxCtl: distanceFromBoxCtl,
            onDistanceFromBoxTap: () => _showKeypad(distanceFromBoxCtl),
            measureToTop: rack.measureToTop,
            onToggleStrut: () =>
                setState(() => rack.setMeasureToTop(!rack.measureToTop)),
            spacingValue: _rackSpacingIsCenterToCenter
                ? RackState.inchFmt(math.max(
                    0,
                    RackState.parseInches(runC2C.text) -
                        _rackPipeOd(_rackDefaultPipeSize)))
                : RackState.inchFmt(RackState.parseInches(runC2C.text)),
            c2cValue: _rackSpacingIsCenterToCenter
                ? RackState.inchFmt(RackState.parseInches(runC2C.text))
                : RackState.inchFmt(
                    _rackPipeOd(_rackPipeSizes.first) / 2 +
                        RackState.parseInches(runC2C.text) +
                        (_rackPipeCount > 1
                            ? _rackPipeOd(_rackPipeSizes[1]) / 2
                            : _rackPipeOd(_rackPipeSizes.first) / 2),
                  ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (!onWall) ...[
                _parallel90Arrow('left', 2),
                const SizedBox(width: 8),
              ],
              _parallel90Arrow('up', -1),
              const SizedBox(width: 8),
              _parallel90Arrow('down', 1),
              if (!onWall) ...[
                const SizedBox(width: 8),
                _parallel90Arrow('right', 0),
              ],
            ],
          ),
          const SizedBox(height: 8),
          _BeveledButton(
            key: const ValueKey('rack-90-measurement-action'),
            active: true,
            onTap: () {
              if (_parallel90ShowResults && widget.editingResult == null) {
                setState(() {
                  _showParallel90Measurements = false;
                  _isKeypadVisible = false;
                  _activeController = null;
                });
                return;
              }
              final panelHeight = backOf90 == null ? null : (_editingPanelFloorHeight
                  ? _floorHeightInput.height : _boxPanelEntryHeight);
              final panelDrop = _panelDrop(backOf90, panelHeight);
              if (panelHeight != null && panelDrop == null) {
                _showRack90Warning(_panelHeightWarning);
                return;
              }
              _saveStateFromActiveController();
              final stubVal = RackState.parseInches(stubCtl.text);
              final requestedLeg = legCtl.inches;
              final legVal = panelDrop ?? requestedLeg;
              final gainVal = _selectedRackBender?.gain ?? rack.benderGain;
              final takeupVal =
                  _selectedRackBender?.deduct ?? rack.benderTakeup;

              if ((!_parallel90ShowResults || widget.editingResult != null) && stubVal > 0 && requestedLeg > 0) {
                rack.setStubLength(stubVal);
                rack.setLegLength(legVal);
                if (rack.parallel90ClearanceWarning case final warning?) {
                  rack.setLegLength(requestedLeg);
                  _showRack90Warning(warning.split('\n').first);
                  return;
                }
                final plan = panelDrop == null ? null : rack.planPanelDrop90(
                    math.min(requestedLeg, math.min(panelDrop, rack.parallel90MaxLegLength)));
                if (panelDrop != null && plan == null) {
                  rack.setLegLength(requestedLeg);
                  _showRack90Warning(
                      'The bent piece must fit one stick with room for the 90. '
                      'Try MAX PIPE or adjust the distance to the back of the 90.');
                  return;
                }

                String label =
                    rack.isFromBox ? '90° Up (Box Transition)' : '90° Rack';

                final saved = _captureHubResult(
                  panelEntryHeight: panelHeight,
                  panelBentDrop: plan?.straightCuts.isNotEmpty == true ? plan!.bentDrop : null,
                  panelStraightCuts: plan?.straightCuts ?? const [],
                );
                // Add to Hub with metadata
                rack.addBendSegment(
                  label,
                  90.0,
                  stubVal + legVal - gainVal,
                  commitId: _resultCommitId,
                  savedResult: saved,
                  multiplier: _rackPipeCount,
                  stub: stubVal,
                  leg: legVal,
                  gain: gainVal,
                  takeup: takeupVal,
                  direction: _parallel90Direction,
                );
                _triggerHubFlash();
                final inside = rack.parallel90InsidePipeIndex;
                rack.select(inside);

                setState(() {
                  _panelBackOf90 = backOf90;
                  if (plan != null) legCtl.setInches(plan.bentDrop);
                  _panelCutResult = panelHeight == null ? null : saved;
                  _selectedRackPipe = inside;
                  _currentSet = inside ~/ 3;
                  _parallel90ShowResults = true;
                  _showParallel90Measurements = false;
                  _lastResultView = _RackResultView.parallel90;
                  _latestParallel90WasStartingPoint = rack.isFromBox;
                  _lastResultCommitted = true;
                  _viewingLatestResult = false;
                  _activeController = null;
                  _isKeypadVisible = false;
                  _clearOnNextInput = false;
                });
              }
            },
            child: Text(
              _parallel90ShowResults && widget.editingResult == null
                  ? 'Hide Measurements' : 'CALCULATE & FINISH',
              style: const TextStyle(
                color: kLight,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (exceeds10ft && stub > 0 && tail > 0 &&
              !(backOf90 != null && _boxPanelEntryHeight != null))
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF3D2E00),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber, width: 1.2),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'The longest pipe exceeds a 10-ft stick at these distances.',
                      style: const TextStyle(
                          color: Colors.amber,
                          fontSize: 13,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (!onWall) _BeveledButton(
                    width: 100,
                    height: 32,
                    active: true,
                    onTap: _align90Ends,
                    child: const Text('ALIGN ENDS',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildRackSetupStartScreen() {
    Widget stepShell({
      required Widget child,
    }) {
      return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFC0C0C0),
            width: 1.5,
          ),
        ),
        child: child,
      );
    }

    return Column(
      children: [
        _buildRackSetupSection(),
        const SizedBox(height: 6),
        KeyedSubtree(key: _benderSectionKey, child: _buildRackBenderSection()),
        const SizedBox(height: 6),

        if (_savedStartingPoint != null) ...[
          _buildRackBendTypeSection(),
          const SizedBox(height: 6),
        ] else if (_reviewingStartingPoint || (rack.runSequence.isEmpty && !_skipStartingPoint)) ...[
          _buildRackBendTypeSection(), // Step 3: Starting Point
        ],

        if (rack.runSequence.isNotEmpty && _lastResultView != null) ...[
          _buildResultsSummarySection(), // Step 4: Previous Results
          const SizedBox(height: 6),
        ],

        if (!_reviewingStartingPoint && (rack.runSequence.isNotEmpty || _skipStartingPoint)) ...[
          // Leave enough room below this heading to scroll it to the top.
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height),
            child: Align(alignment: Alignment.topCenter,
                child: _buildNextBendSection()),
          ),
        ],

        // Provide extra scroll room when keypad is up
        if (_isKeypadVisible) const SizedBox(height: 390),
      ],
    );
  }

  String _addInchIfMissing(String value) {
    if (value.isEmpty) return '';
    if (value.endsWith('"')) {
      return value;
    }
    return '$value"';
  }

  bool get _hasRackSpacing => _spacingInteracted && runC2C.text.trim().isNotEmpty;

  bool _requireRackSetup({bool requireHeight = false}) {
    final needsHeight = (requireHeight ||
        (!widget.startFromBoxTransition && rack.runSequence.isEmpty)) &&
        (rack.startingRackAboveFloor ?? 0) <= 0;
    if (_hasRackSpacing && !needsHeight) return true;
    setState(() {
      _isRackSetupExpanded = true;
      _isRackBenderExpanded = false;
      _isRackBendTypeExpanded = false;
    });
    if (_hasRackSpacing && needsHeight) _openRackHeightEntry();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(_hasRackSpacing
          ? 'Enter Finished floor to strut to continue.'
          : 'Choose Space Between or Center to Center and enter spacing first.'),
    ));
    return false;
  }

  Widget _buildRackSetupSection() {
    final spacingEntered = _hasRackSpacing;
    final height = _editingStrutFloorHeight && _floorHeightInput.hasEdited
        ? _floorHeightInput.height : rack.startingRackAboveFloor;
    final hasHeight = height != null && height.isFinite && height > 0;
    TextEditingController? nextInput;
    if (_activeController == null || !_isKeypadVisible) {
      if (_rackPipeCount <= 0) {
        nextInput = rackPipeCountCtl;
      } else if (_rackDefaultPipeSize.isEmpty) {
        nextInput = rackDefaultPipeSizeCtl;
      } else if (!spacingEntered) {
        nextInput = runC2C;
      } else if (!hasHeight) {
        nextInput = _strutFloorHeightCtl;
      }
    }
    return _buildGroupContainer(
      child: Column(
        children: [
          _SectionTitleButton(
            label: '1. RACK SETUP',
            fontSize: 19,
            height: 60,
            isActive: _isRackSetupExpanded,
            onReset: _branches == null ? _resetRackSetup : null,
            onTap: () {
              setState(() {
                _isRackSetupExpanded = !_isRackSetupExpanded;
                if (_isRackSetupExpanded) {
                  _isRackBenderExpanded = false;
                  _isRackBendTypeExpanded = false;
                }
              });
            },
          ),
          if (_reviewingRackSetup)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 2),
              child: Column(
                children: [
                  _buildRackPreview(showSizeButtons: true),
                  const SizedBox(height: 6),
                  _buildRackSpacingReview(),
                  const SizedBox(height: 6),
                  _buildRackWidthResult(),
                  const SizedBox(height: 6),
                  _BeveledButton(
                    active: true,
                    onTap: () {
                      if (!_requireRackSetup()) return;
                      _saveStateFromActiveController();
                      _hideKeypad();
                      setState(() {
                        _isRackSetupExpanded = false;
                        _isRackBenderExpanded = true;
                        _isRackBendTypeExpanded = false;
                      });
                      rack.forceRefresh();
                    },
                    child: const Text(
                      'CONTINUE',
                      style: TextStyle(
                          color: kLight,
                          fontSize: 16,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          if (_isRackSetupExpanded)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                children: [
                  _rackSetupInfoRow(
                    'Pipe Count',
                    _activeController == rackPipeCountCtl
                        ? rackPipeCountCtl.text
                        : (_rackPipeCount <= 0 ? '' : '$_rackPipeCount'),
                    onTap: () => _showKeypad(rackPipeCountCtl),
                    highlight: nextInput == rackPipeCountCtl,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _BeveledButton(
                          active: _rackConduitType == 'EMT',
                          onTap: () => _changeRackConduitType('EMT'),
                          child: const Text(
                            'EMT',
                            style: TextStyle(
                              color: kLight,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _BeveledButton(
                          active: _rackConduitType == 'RMC',
                          onTap: () => _changeRackConduitType('RMC'),
                          child: const Text(
                            'RMC',
                            style: TextStyle(
                              color: kLight,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildDefaultPipeSizeRow(highlight: nextInput == rackDefaultPipeSizeCtl),
                  if (previousBenderSetup case final previous? when
                      _rackDefaultPipeSize.isEmpty && _rackBenderByPipeKey.isEmpty &&
                      _rackPipeSizes.every((size) => size.isEmpty) &&
                      !_isEditMode && rack.runSequence.isEmpty) ...[
                    const SizedBox(height: 8),
                    _BeveledButton(
                      height: 40,
                      onTap: () => _usePreviousSetup(previous),
                      child: const Text('Use Previous', style: TextStyle(
                          color: kLight, fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ],
                  const SizedBox(height: 8),
                  _buildDualSpacingCard(highlight: nextInput == runC2C),
                  if (runC2C.text.isNotEmpty && _showSpacingError) ...[
                    () {
                      final error = _rackSpacingErrorText();
                      if (error == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 2),
                        child: Text(
                          '⚠️ $error',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      );
                    }(),
                  ],
                  const SizedBox(height: 8),
                  _floorReferenceRow(
                    key: _rackSetupHeightKey,
                    fromBox: false,
                    highlight: nextInput == _strutFloorHeightCtl,
                  ),
                  if (hasHeight || (spacingEntered && _rackPipeCount > 0 &&
                      _rackDefaultPipeSize.isNotEmpty)) ...[
                    const SizedBox(height: 8),
                    Visibility(
                      visible: hasHeight,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: _BeveledButton(
                        key: _rackSetupContinueKey,
                        active: true,
                        onTap: () {
                          _saveStateFromActiveController();
                          _hideKeypad();
                          if (_rackPipeCount <= 0 || _rackDefaultPipeSize.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                              content: Text('Enter the pipe count and choose a default pipe size first.'),
                            ));
                            if (_scrollCtl.hasClients) _scrollCtl.jumpTo(0);
                            return;
                          }
                          if (!_requireRackSetup(requireHeight: true)) return;
                          setState(() {
                            _showRackSetupOutput = true;
                            _isRackSetupExpanded = false;
                            _isRackBenderExpanded = false;
                            _isRackBendTypeExpanded = false;
                            _spacingErrorGlow = false;
                          });
                          rack.forceRefresh();
                          _scrollCtl.animateTo(0,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOut);
                        },
                        child: const Text(
                          'Continue',
                          style: TextStyle(
                            color: kLight,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDefaultPipeSizeRow({required bool highlight}) {
    final bool isActive = _activeController == rackDefaultPipeSizeCtl;
    final String displaySize = _addInchIfMissing(_rackDefaultPipeSize);
    final Map<String, String> sizeOptions = bending_data.pipeSizes;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(180),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFFC0C0C0),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Default Pipe Size (Temporary)',
              style: TextStyle(
                color: Color(0xFFE0E0E0),
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Theme(
            data: Theme.of(context).copyWith(
              hoverColor: Colors.transparent,
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
            ),
            child: PopupMenuButton<String>(
              offset: const Offset(0, 45),
              color: const Color(0xFF151515),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFC8C8C8), width: 1.5),
              ),
              onSelected: (String newValue) {
                if (_activeController != null) {
                  _saveStateFromActiveController();
                }
                setState(() {
                  _rackDefaultPipeSize = newValue;
                  rackDefaultPipeSizeCtl.text = newValue;

                  for (int i = 0; i < _rackPipeSizes.length; i++) {
                    _rackPipeSizes[i] = _rackDefaultPipeSize;
                  }

                  _sendPipeProgressionOffsetsToRackState();
                  _clearRackBenderIfPipeChanged();

                  _activeController = runC2C;
                  _isKeypadVisible = true;
                  _spacingInteracted =
                      false; // Next step: show card border green
                  runC2C.clear();
                });
              },
              itemBuilder: (context) {
                return sizeOptions.values.map((String value) {
                  final bool selected = value == _rackDefaultPipeSize;
                  return PopupMenuItem<String>(
                    value: value,
                    height: 44,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: selected
                              ? [
                                  const Color(0xFF8A1010),
                                  const Color(0xFFD12A2A)
                                ]
                              : [
                                  const Color(0xFF3A3A3A),
                                  const Color(0xFF1E1E1E)
                                ],
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white24, width: 1),
                      ),
                      child: Text(
                        value,
                        style: const TextStyle(
                            color: kLight,
                            fontSize: 17,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                  );
                }).toList();
              },
              child: Container(
                width: 92,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0xFF1A0A0A)
                      : const Color(0xFF111111),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isActive || highlight ? kGreen : Colors.white60,
                    width: isActive || highlight ? 1.5 : 1.0,
                  ),
                ),
                child: Text(
                  displaySize.isEmpty ? '—' : displaySize,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: kLight,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bending_data.ConduitType _rackBendingConduitType() {
    return _rackConduitType == 'RMC' || _rackConduitType == 'Rigid'
        ? bending_data.ConduitType.rigid
        : bending_data.ConduitType.emt;
  }

  void _changeRackConduitType(String type) {
    if (_rackConduitType == type) return;
    setState(() {
      _rackConduitType = type;
      rack.setConduitType(type);
      _sendPipeProgressionOffsetsToRackState();
      _clearRackBenderIfPipeChanged();
    });
  }

  String _selectedRackPipeSizeDisplay() {
    if (_rackPipeSizes.isEmpty ||
        _selectedRackPipe < 0 ||
        _selectedRackPipe >= _rackPipeSizes.length) {
      return '0"';
    }

    return _rackPipeSizes[_selectedRackPipe];
  }

  String _selectedRackPipeSizeKey() {
    return _rackPipeSizeKey(_selectedRackPipeSizeDisplay());
  }

  void _selectRackBender(String? brand) {
    if (brand == null) return;

    final String sizeKey = _selectedRackPipeSizeKey();
    final conduitType = _rackBendingConduitType();

    final found = bending_data.bendersForConduit(
      [...bending_data.benderDatabase, ..._customBenders],
      conduitSize: sizeKey,
      conduitType: conduitType,
    ).firstWhereOrNull((bender) => bender.brand == brand);

    if (found != null) {
      _hideKeypad();
      setState(() {
        _isEditMode = false;
        _isNewBender = false;
        _isNameEntryMode = false;
        _customBenderName = '';
        _rackBenderMatchError = null;
        _skipRackBenderForNow = false;
        _selectedRackBenderBrand = brand;
        _selectedRackBender = found;
        _rackBenderByPipeKey[_rackBenderMemoryKey()] = found;
        _syncControllersToBender(found);
        _showTravelField =
            bending_data.mechanicalElectricBenderBrands.contains(found.brand);
      });

      rack.assignBenderToSize(found);
      if (widget.editingResult == null && widget.savedResult == null) {
        rememberBenderSetup(found);
      }
    } else {
      // No entry found for this size/brand combo
      setState(() {
        _selectedRackBenderBrand = brand;
        _selectedRackBender = null;
        _rackBenderMatchError = 'Bender not found for this size/type';
        _syncControllersToBender(null);
      });
      // Clear mathematical inputs if no bender found
      rack.setParallel90BenderData(gain: 0, takeup: 0, clr: 0, pipeOD: 0);
    }
  }

  void _clearRackBenderIfPipeChanged() {
    final saved = _rackBenderByPipeKey[_rackBenderMemoryKey()] ??
        (lastBenderBrand == null ? null : RememberedBenderSetup.resolve(
          brand: lastBenderBrand, size: _selectedRackPipeSizeKey(),
          type: _rackBendingConduitType(), custom: _customBenders));

    if (saved != null) {
      _rackBenderByPipeKey[_rackBenderMemoryKey()] = saved;
      _selectedRackBender = saved;
      _selectedRackBenderBrand = saved.brand;
      _syncControllersToBender(saved);

      rack.assignBenderToSize(saved);
      return;
    }

    _selectedRackBender = null;
    _selectedRackBenderBrand = null;
    _syncControllersToBender(null);

    // No remembered assignment for this material/size group.
    rack.clearBenderForSize(_selectedRackPipeSizeKey(), _rackBendingConduitType());
  }

  void _applyInitialBenderHandoff() {
    final bender = widget.initialKick?.bender ?? widget.initialBender;
    if (bender != null) {
      _selectedRackBender = bender;
      _selectedRackBenderBrand = bender.brand;
      _rackBenderByPipeKey[_rackBenderMemoryKey()] = bender;
      _syncControllersToBender(bender);

      for (int i = 0; i < rack.allConduits.length; i++) {
        final sizeDisplay = i < _rackPipeSizes.length
            ? _rackPipeSizes[i]
            : _selectedRackPipeSizeDisplay();
        final key = '${_rackConduitType}_${_rackPipeSizeKey(sizeDisplay)}';
        _rackBenderByPipeKey[key] = bender;

        final pipe = rack.allConduits[i];
        pipe.benderBrand = bender.brand;
        pipe.benderGain = bender.gain;
        pipe.benderTakeup = bender.deduct;
        pipe.benderCLR = bender.clr;
        pipe.pipeOD = _rackPipeOd(sizeDisplay);
        pipe.benderOverridden = true;
      }
    }

    rack.setBendingMethod(
      widget.initialKick?.method ?? widget.initialBendingMethod ?? bending_data.BendingMethod.centerline,
      arrow: widget.initialKick != null ? false : (widget.initialIsArrowMethod ?? true),
      reverse: widget.initialKick != null ? false : (widget.initialBenderDirectionReversed ?? false),
    );
  }

  void _syncControllersToBender(bending_data.Bender? bender) {
    if (bender == null) {
      takeUpCtl.text = '';
      gainCtl.text = '';
      radiusCtl.text = '';
      setbackCtl.text = '';
      travelCtl.text = '';
      return;
    }

    takeUpCtl.text = RackState.inchFmt(bender.deduct);
    gainCtl.text = RackState.inchFmt(bender.gain);
    radiusCtl.text = RackState.inchFmt(bender.clr);
    setbackCtl.text = RackState.inchFmt(bender.deduct - bender.gain);
    travelCtl.text =
        RackState.inchFmt(bending_data.calculateTravel90(bender.clr));
  }

  void _updateSetback() {
    final t = RackState.parseInches(takeUpCtl.text);
    final g = RackState.parseInches(gainCtl.text);
    if (t > 0 && g > 0) {
      setbackCtl.text = RackState.inchFmt(t - g);
    }
  }

  void _updateRadiusFromGain() {
    if (!_isEditMode || _activeController != gainCtl) return;

    final gainText = gainCtl.text.trim();
    if (gainText.isEmpty) {
      radiusCtl.text = '';
      return;
    }

    final gain = RackState.parseInches(gainText);
    final pipeOD = _rackPipeOd(_selectedRackPipeSizeDisplay());

    if (pipeOD <= 0 || gain <= pipeOD) {
      radiusCtl.text = '';
      return;
    }

    final clr = bending_data.calculateCLRFromGain(gain, pipeOD);
    radiusCtl.text = RackState.inchFmt(clr);

    // Also update travel
    travelCtl.text = RackState.inchFmt(bending_data.calculateTravel90(clr));
  }

  void _updateGainFromRadius() {
    if (!_isEditMode || _activeController != radiusCtl) return;

    final radiusText = radiusCtl.text.trim();
    if (radiusText.isEmpty) {
      gainCtl.text = '';
      return;
    }

    final radius = RackState.parseInches(radiusText);
    final pipeOD = _rackPipeOd(_selectedRackPipeSizeDisplay());

    if (pipeOD <= 0 || radius <= 0) {
      gainCtl.text = '';
      return;
    }

    final gain = bending_data.calculateGain90(radius, pipeOD);
    gainCtl.text = RackState.inchFmt(gain);

    // Also update travel
    travelCtl.text = RackState.inchFmt(bending_data.calculateTravel90(radius));
  }

  void _toggleEditMode() {
    setState(() {
      _isEditMode = !_isEditMode;
      if (_isEditMode) {
        _isNewBender = true;
        _selectedRackBenderBrand = null;
        _selectedRackBender = null;
        _customBenderName = '';
        _syncControllersToBender(null);

        // Guided Flow: Automatically pop keypad for Take Up
        _showKeypad(takeUpCtl);
      } else {
        _syncControllersToBender(_selectedRackBender);
      }
    });
  }

  void _cancelEditMode() {
    setState(() {
      _isEditMode = false;
      _syncControllersToBender(_selectedRackBender);
    });
  }

  Future<void> _loadCustomBenders() async {
    final benders = await bending_data.BenderStore.load();
    if (!mounted) return;
    setState(() {
      _customBenders.clear();
      _customBenders.addAll(benders);
    });
    // Imports, recalled projects and historical edits always own their setup.
    if (widget.boxLayoutPipeSizes != null || widget.initialKick != null || widget.initialBender != null ||
        widget.branch != null || widget.restoredWorkspace != null ||
        widget.savedResult != null || widget.editingResult != null ||
        widget.startFromBoxTransition || widget.startInOffsetMode ||
        widget.startInRollingOffsetMode || rack.runSequence.isNotEmpty) return;
    await loadPreviousBenderSetup(_customBenders);
  }

  void _usePreviousSetup(bending_data.Bender previous) {
    setState(() {
      lastBenderBrand = previous.brand;
      _rackConduitType = previous.conduitType == bending_data.ConduitType.emt ? 'EMT' : 'RMC';
      _rackDefaultPipeSize = bending_data.pipeSizes[previous.conduitSize] ?? previous.conduitSize;
      rackDefaultPipeSizeCtl.text = _rackDefaultPipeSize;
      rack.setConduitType(_rackConduitType);
      if (_activeController == rackPipeCountCtl) _saveStateFromActiveController();
      _rackPipeSizes.fillRange(0, _rackPipeSizes.length, _rackDefaultPipeSize);
      if (_rackPipeSizes.isNotEmpty) {
        _sendPipeProgressionOffsetsToRackState();
        _clearRackBenderIfPipeChanged();
      }
    });
  }

  Future<void> _saveCustomBendersToDevice() async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      _customBenders.map((b) {
        return {
          'brand': b.brand,
          'model': b.model,
          'conduitSize': b.conduitSize,
          'conduitType':
              b.conduitType == bending_data.ConduitType.rigid ? 'rigid' : 'emt',
          'clr': b.clr,
          'deduct': b.deduct,
          'gain': b.gain,
        };
      }).toList(),
    );

    await prefs.setString('rack_custom_benders', encoded);
  }

  void _saveCustomBender() {
    final name = _customBenderName.trim();
    if (name.isEmpty) return;

    final sizeKey = _selectedRackPipeSizeKey();
    final conduitType = _rackBendingConduitType();

    final newBender = bending_data.Bender(
      brand: name,
      model: name,
      conduitSize: sizeKey,
      conduitType: conduitType,
      clr: RackState.parseInches(radiusCtl.text),
      deduct: RackState.parseInches(takeUpCtl.text),
      gain: RackState.parseInches(gainCtl.text),
    );

    setState(() {
      // OVERWRITE LOGIC: Remove any existing bender with same name/size/type
      _customBenders.removeWhere((b) =>
          b.brand == name &&
          b.conduitSize == sizeKey &&
          b.conduitType == conduitType);

      _customBenders.add(newBender);
      bending_data.BenderStore.save(newBender);

      _selectedRackBenderBrand = name;
      _selectedRackBender = newBender;
      _rackBenderByPipeKey[_rackBenderMemoryKey()] = newBender;

      _isNameEntryMode = false;
      _isEditMode = false;
      _customBenderName = '';
      _syncControllersToBender(newBender);
    });

    rack.assignBenderToSize(newBender);
    if (widget.editingResult == null && widget.savedResult == null) {
      rememberBenderSetup(newBender);
    }

    _hideKeypad();
  }

  void _onNameKeyTap(String value) {
    setState(() {
      if (value == '⌫') {
        if (_customBenderName.isNotEmpty) {
          _customBenderName =
              _customBenderName.substring(0, _customBenderName.length - 1);
        }
        return;
      }
      if (value == '✔') {
        if (_customBenderName.trim().isNotEmpty) {
          _saveCustomBender();
        }
        return;
      }
      _customBenderName += value;
    });
  }

  void _showRackBenderPicker() {
    final size = _selectedRackPipeSizeKey();
    final type = _rackBendingConduitType();
    final custom = bending_data.bendersForConduit(
      _customBenders,
      conduitSize: size,
      conduitType: type,
    ).toList();
    showDialog(
      context: context,
      barrierColor: Colors.black.withAlpha(220),
      builder: (context) => BenderPickerDialog(
        onCreate: _toggleEditMode,
        allBrands: bending_data.getBenderPickerRows(
          conduitSize: size, conduitType: type, customBenders: custom),
        selectedBrand: _selectedRackBenderBrand,
        onSelected: (name) {
          _selectRackBender(name);
        },
        onDelete: (name) {
          setState(() {
            _customBenders.removeWhere((b) => b.brand == name);
            bending_data.BenderStore.delete(name);
            forgetDeletedBender(name);
            if (_selectedRackBenderBrand == name) {
              _selectedRackBenderBrand = null;
              _selectedRackBender = null;
              _rackBenderMatchError = null;
              _syncControllersToBender(null);
            }
          });
        },
        onEdit: (name) {
          final bender =
              custom.firstWhereOrNull((b) => b.brand == name);
          if (bender != null) {
            setState(() {
              _isEditMode = true;
              _isNewBender = false;
              _selectedRackBenderBrand = null;
              _selectedRackBender = null;
              _rackBenderMatchError = null;

              _syncControllersToBender(bender);
              _customBenderName = bender.brand;
            });
            _showKeypad(takeUpCtl);
          }
        },
      ),
    );
  }

  Widget _buildRackBenderSection() {
    final selectedPipeText =
        'P${_selectedRackPipe + 1} — ${_selectedRackPipeSizeDisplay()} $_rackConduitType';

    final bender = _selectedRackBender;
    final gain90 = bender == null ? 0.0 : bender.gain;

    final travel90 =
        bender == null ? 0.0 : bending_data.calculateTravel90(bender.clr);

    return _buildGroupContainer(
      child: Column(
        children: [
          _SectionTitleButton(
            label: '2. BENDER & CONDUIT SIZE',
            fontSize: 19,
            height: 60,
            isActive: _isRackBenderExpanded,
            onReset: _resetRackBender,
            onTap: () {
              if (!_requireRackSetup()) return;
              setState(() {
                _isRackBenderExpanded = !_isRackBenderExpanded;
                if (_isRackBenderExpanded) {
                  _isRackSetupExpanded = false;
                  _isRackBendTypeExpanded = false;
                }
              });
            },
          ),
          if (_isRackBenderExpanded)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Column(
                children: [
                  _buildRackPreview(showSizeButtons: false),
                  const SizedBox(height: 5),
                  if (bender != null && !_isEditMode)
                    CurrentBenderSetup(
                      bender: bender,
                      onChange: _showRackBenderPicker,
                      margin: EdgeInsets.zero,
                    )
                  else GestureDetector(
                    onTap: _showRackBenderPicker,
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF111111),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (bender == null && !_isEditMode)
                              ? kGreen
                              : const Color(0xFFC0C0C0),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _isEditMode
                                  ? (_isNewBender
                                      ? 'Custom'
                                      : 'Editing: $_customBenderName')
                                  : (bender == null
                                      ? 'Select Bender Brand (${_selectedRackPipeSizeDisplay()})'
                                      : bender.displayLabel),
                              style: const TextStyle(
                                color: kLight,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down,
                              color: Colors.white54, size: 28),
                        ],
                      ),
                    ),
                  ),
                  if (previousBenderSetup case final previous? when
                      bender == null && !_isEditMode &&
                      previous.conduitSize == _selectedRackPipeSizeKey() &&
                      previous.conduitType == _rackBendingConduitType()) ...[
                    const SizedBox(height: 8),
                    _BeveledButton(
                      height: 40,
                      onTap: () => _selectRackBender(previous.brand),
                      child: const Text('Use Previous', style: TextStyle(
                          color: kLight, fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ],
                  if (_rackBenderMatchError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _rackBenderMatchError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: kRed,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  if (bender == null && !_isEditMode) ...[
                    const SizedBox(height: 4),
                  ],
                  if (!_isEditMode && !_isRackBenderSetupComplete) ...[
                    const SizedBox(height: 4),
                    _SectionTitleButton(
                      label: 'Create / Edit Custom Bender',
                      onTap: _toggleEditMode,
                    ),
                  ],
                  if (_isRackBenderSetupComplete || _isEditMode) ...[
                    const SizedBox(height: 2.5),
                    if (_showTravelField)
                      _rackBenderResultRow(
                        '90° Travel',
                        RackState.inchFmt(travel90),
                      ),
                    _rackBenderResultRow(
                      'Take Up',
                      _isEditMode
                          ? takeUpCtl.text
                          : (bender == null
                              ? '—'
                              : RackState.inchFmt(bender.deduct)),
                      onTap: _isEditMode ? () => _showKeypad(takeUpCtl) : null,
                    ),
                    _rackBenderResultRow(
                      'Gain90',
                      _isEditMode
                          ? gainCtl.text
                          : (bender == null ? '—' : RackState.inchFmt(gain90)),
                      onTap: _isEditMode ? () => _showKeypad(gainCtl) : null,
                    ),
                    _rackBenderResultRow(
                      'Radius / CLR',
                      _isEditMode
                          ? radiusCtl.text
                          : (bender == null
                              ? '—'
                              : RackState.inchFmt(bender.clr)),
                      onTap: _isEditMode ? () => _showKeypad(radiusCtl) : null,
                    ),
                    if (_isEditMode) ...[
                      const SizedBox(height: 2.5),
                      Row(
                        children: [
                          Expanded(
                            child: _SectionTitleButton(
                              isActive: true,
                              onTap: () {
                                setState(() {
                                  _isNameEntryMode = true;
                                  _customBenderName = '';
                                  _isKeypadVisible = false;
                                  _activeController = null;
                                });
                              },
                              label: 'Save Custom Bender',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _SectionTitleButton(
                              onTap: _cancelEditMode,
                              label: 'Cancel',
                            ),
                          ),
                        ],
                      ),
                    ],
                    SizedBox(height: _isEditMode ? 5 : 2.5),
                    _SectionTitleButton(
                      isActive: true,
                      isCheckmark: true,
                      onTap: bender == null || _isEditMode ? null : () {
                        _hideKeypad();
                        final missing = _getUnassignedSizes();
                        if (missing.isEmpty) {
                          setState(() {
                            _benderWarningActive = false;
                            _isRackBenderExpanded = false;
                            _isRackBendTypeExpanded = true;
                          });
                          return;
                        }
                        final next = _rackPipeSizes.indexOf(missing.first);
                        setState(() {
                          _selectedRackPipe = next;
                          _currentSet = next ~/ 3;
                          _benderWarningActive = false;
                          _skipRackBenderForNow = false;
                        });
                        rack.select(next);
                        _clearRackBenderIfPipeChanged();
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          final target = _benderSectionKey.currentContext;
                          if (mounted && target != null) {
                            Scrollable.ensureVisible(target,
                              duration: const Duration(milliseconds: 250));
                          }
                        });
                      },
                      label: _getUnassignedSizes().isEmpty ? 'Continue'
                          : 'Choose Bender for ${_getUnassignedSizes().first} Pipes',
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _rackBenderResultRow(String label, String value,
      {VoidCallback? onTap}) {
    final bool isActive = _activeController != null &&
        ((_activeController == takeUpCtl && label == 'Take Up') ||
            (_activeController == gainCtl && label == 'Gain90') ||
            (_activeController == radiusCtl && label == 'Radius / CLR'));

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      margin: const EdgeInsets.symmetric(vertical: 2.5),
      decoration: BoxDecoration(
        color: kBlack.withAlpha(160),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: onTap != null ? Colors.white38 : const Color(0xFFC0C0C0),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: 118,
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
              alignment: Alignment.centerRight,
              decoration: BoxDecoration(
                color: kBlack.withAlpha(160),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isActive ? kGreen : Colors.white60,
                  width: isActive ? 1.8 : 1.0,
                ),
              ),
              child: Text(
                value.isEmpty
                    ? '0"'
                    : (value.endsWith('"') ? value : '$value"'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: kLight,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool get _shouldShowStartingPointMenu {
    if (_skipStartingPoint) return false;
    // The menu should only show if the construction hub is empty.
    // Once any segment (Straight or Bend) is added, we move to the "Next Bend" phase.
    return rack.runSequence.isEmpty;
  }

  void _openStartingPointForm() {
    _hideKeypad();
    final stage = _savedStartingPoint;
    if (stage != null && rack.isSharedStage(stage.id)) {
      if (stage.savedResult != null) {
        _openSavedResult(stage.savedResult!);
      } else {
        setState(() => _isProjectHubVisible = true);
      }
      return;
    }
    setState(() {
      if (stage != null) {
        _startingPointMode = stage.type == RunSegmentType.straight ? 'Straight' : '90Up';
        if (stage.type == RunSegmentType.straight && startingPointDistanceCtl.text.isEmpty) {
          startingPointDistanceCtl.text = RackState.inchFmt(stage.length);
        }
      }
      _reviewingStartingPoint = true;
      _isRackBendTypeExpanded = true;
      _isRackSetupExpanded = false;
      _isRackBenderExpanded = false;
    });
  }

  Widget _buildRackBendTypeSection() {
    return _buildGroupContainer(
      child: Column(
        children: [
          _SectionTitleButton(
            label: '3. STARTING POINT (OPTIONAL)',
            fontSize: 19,
            height: 60,
            isActive: _isRackBendTypeExpanded &&
                (_savedStartingPoint == null || _reviewingStartingPoint),
            onReset: _branches == null ? _resetBendType : null,
            onTap: () {
              if (_savedStartingPoint != null) {
                if (_reviewingStartingPoint) {
                  _goToChooseNextBend();
                } else {
                  _openStartingPointForm();
                }
                return;
              }
              if (!_requireRackSetup()) return;
              setState(() {
                _isRackBendTypeExpanded = !_isRackBendTypeExpanded;
                if (_isRackBendTypeExpanded) {
                  _isRackSetupExpanded = false;
                  _isRackBenderExpanded = false;
                }
              });
            },
          ),
          if (_isRackBendTypeExpanded &&
              (_savedStartingPoint == null || _reviewingStartingPoint))
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Column(
                children: [
                  _buildStartingPointSection(),
                  if (_savedStartingPoint == null) ...[
                    const SizedBox(height: 8),
                    _BeveledButton(
                      height: 38,
                      onTap: () {
                        setState(() => _skipStartingPoint = true);
                        _goToChooseNextBend();
                      },
                      child: const Text(
                        'SKIP STARTING POINT ➜',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildResultsSummarySection() {
    // Number visible sections; Starting Point is hidden after it is added.
    final String stepNum = _savedStartingPoint != null || _reviewingStartingPoint ? '4' : '3';

    return _buildGroupContainer(
      child: Column(
        children: [
          _SectionTitleButton(
            label: '$stepNum. LATEST RESULTS',
            fontSize: 19,
            height: 60,
            isActive: false,
            onTap: _lastResultView == null ? null : _openLatestResult,
          ),
        ],
      ),
    );
  }

  RackBranch _branchConfiguration(String name, RackState state) => RackBranch(
    name: name, rack: state, spacing: RackState.parseInches(runC2C.text),
    centerToCenter: _rackSpacingIsCenterToCenter, conduitType: _rackConduitType,
    benders: Map.of(_rackBenderByPipeKey), strutLength: _strutLengthManuallyEdited
        ? RackState.parseInches(strutLengthCtl.text) : 0);

  void _loadBranchConfiguration(RackBranch branch) {
    _rackPipeSizes..clear()..addAll(rack.allConduits.map((p) => _addInchIfMissing(p.size)));
    _rackPipeCount = _rackPipeSizes.length;
    rackPipeCountCtl.text = '$_rackPipeCount';
    _rackDefaultPipeSize = _rackPipeSizes.first;
    rackDefaultPipeSizeCtl.text = _rackDefaultPipeSize;
    _rackConduitType = branch.conduitType;
    _rackSpacingIsCenterToCenter = branch.centerToCenter;
    runC2C.text = RackState.inchFmt(branch.spacing);
    _spacingInteracted = true;
    _continuingOffsets = List.of(rack.pipeProgressionOffsets);
    _continuingLayoutKey = _rackLayoutKey;
    _rackBenderByPipeKey..clear()..addAll(branch.benders);
    _selectedRackPipe = 0;
    _clearRackBenderIfPipeChanged();
    strutLengthCtl.text = RackState.inchFmt(branch.strutLength > 0
        ? branch.strutLength : RackState.suggestedStrutLength(_rackWidthNeeded()));
    _strutLengthManuallyEdited = branch.strutLength > 0;
    _showRackSetupOutput = true;
    _lastResultCommitted = true;
    final saved = rack.runSequence.reversed.firstWhereOrNull((s) => s.savedResult != null)?.savedResult;
    _resultBeforeRackChange = saved;
    if (saved != null) {
      _lastResultView = saved.settings['view'] == 'kick90' ? _RackResultView.kick90 :
          saved.settings['view'] == 'parallel90' ? _RackResultView.parallel90 : _RackResultView.offset;
    }
  }

  void _restoreBendForEditing(SavedBendResult saved) {
    setState(() {
      _rackPipeSizes..clear()..addAll(saved.pipes.map((p) => _addInchIfMissing(p.size)));
      _rackPipeCount = saved.pipes.length;
      _rackDefaultPipeSize = _rackPipeSizes.first;
      _rackConduitType = saved.pipes.first.conduitType == 'grc' ? 'RMC' : 'EMT';
      rackPipeCountCtl.text = '$_rackPipeCount';
      rackDefaultPipeSizeCtl.text = _rackDefaultPipeSize;
      _rackSpacingIsCenterToCenter = saved.settings['spacingMode'] == 'Center to center';
      runC2C.text = saved.settings['enteredSpacing'] ?? RackState.inchFmt(rack.centerToCenterSpacing);
      strutLengthCtl.text = saved.settings['strutLength'] ?? '';
      _spacingInteracted = true;
      _continuingOffsets = List.of(saved.progression);
      _continuingLayoutKey = _rackLayoutKey;
      _rackBenderByPipeKey.clear();
      for (final p in saved.pipes) {
        _rackBenderByPipeKey['${_rackConduitType}_${_rackPipeSizeKey(p.size)}'] = bending_data.Bender(
          brand: p.bender ?? 'Custom', conduitSize: _rackPipeSizeKey(p.size),
          conduitType: p.conduitType == 'grc' ? bending_data.ConduitType.rigid : bending_data.ConduitType.emt,
          deduct: p.takeup, gain: p.gain, clr: p.clr);
      }
      _selectedRackPipe = 0;
      _clearRackBenderIfPipeChanged();
      _showRackSetupStart = false;
      _showRackSetupOutput = true;
      _choosingNextBend = false;
      _isProjectHubVisible = false;
      _isParallel90sMode = saved.settings['view'] == 'parallel90';
      _isKick90sMode = saved.settings['view'] == 'kick90';
      _isOffsetMode = !_isParallel90sMode && !_isKick90sMode;
      _parallel90Direction = saved.settings['direction'] ?? 'left';
      _selectedKickStyle = saved.settings['style'] == 'Across' ? 'Parallel' : (saved.settings['style'] ?? 'Parallel');
      _kickDirection = saved.settings['kickTurnArrow'] ?? saved.settings['kickDirection'] ?? 'right';
      _kickVerticalDirection = saved.settings['kickVertical'] ?? 'up';
      _boxPanelEntryHeight = double.tryParse(saved.settings['panelEntryAboveFloor'] ?? '');
      stubCtl.text = RackState.inchFmt(saved.inputs['Stub'] ?? 0);
      legCtl.setInches((saved.inputs['Leg'] ?? 0) -
        (_isParallel90sMode ? saved.panelStraightCuts.fold(0.0, (sum, n) => sum + n) : 0));
      kickStubCtl.setInches(saved.inputs['Kick stub'] ?? 0);
      _maximizedKickStub = saved.settings['kickMaxStub'] == 'true'
          ? kickStubCtl.inches : null;
      kickLegCtl.text = RackState.inchFmt(saved.inputs['Kick leg'] ?? 0);
      kickHeightCtl.text = RackState.inchFmt(saved.inputs['Kick height'] ?? 0);
      kickAngleCtl.text = '${saved.inputs['Kick angle'] ?? 30}°';
      kickMatchBendCtl.text = RackState.inchFmt(saved.inputs['Match bend distance'] ?? 0);
      offsetDistanceCtl.text = rollingDistanceCtl.text = RackState.inchFmt(rack.offsetDistance);
      offsetHeightCtl.text = rollingVerticalCtl.text = RackState.inchFmt(rack.offsetHeight);
      rollingHorizontalCtl.text = RackState.inchFmt(rack.offsetHorizontal);
      offsetOverallCtl.text = rollingOverallCtl.text = RackState.inchFmt(rack.overallLength);
      offsetAngleCtl.text = rollingAngleCtl.text = '${rack.bendAngle}°';
      _showParallel90Measurements = _isParallel90sMode;
      _parallel90ShowResults = false;
      _showKickMeasurements = _isKick90sMode;
      _kickTypeConfirmed = _isKick90sMode;
      _showKickTypeCard = false;
      _kickMeasurementsExpanded = true;
      _showKickTypeSelector = false;
      _showOffsetInputs = _isOffsetMode;
      _offsetMeasurementsExpanded = true;
      _showRackResults = false;
      _showOffsetGeometryResults = false;
      _lastResultCommitted = false;
      _activeController = null;
      _isKeypadVisible = false;
    });
  }

  Future<void> _editHubBend(RunSegment stage) async {
    final index = rack.segmentIndex(stage.id);
    final draft = rack.draftForBendEdit(stage.id);
    if (index == null || draft == null) return;
    final replacement = await Navigator.of(context).push<RunSegment>(MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider(create: (_) => draft,
        child: RackBuilderScreen(editingResult: stage.savedResult,
          editingRiserCuts: stage.riserCuts, editingStepNumber: index + 1))));
    if (!mounted || replacement == null) return;
    if (!rack.applyBendEdit(stage.id, replacement)) {
      _showRack90Warning('This step changed while editing. Reopen it from the Hub.');
      return;
    }
    setState(() {
      _expandedHubIds.add(stage.id);
      _isProjectHubVisible = true;
      _panelCutResult = null;
      _resultBeforeRackChange = rack.runSequence.reversed
          .firstWhereOrNull((s) => s.savedResult != null)?.savedResult;
    });
  }

  void _saveEditedBend() {
    if (!_canSaveEditedBend) return;
    _commitVisibleResultIfNeeded();
    final edited = rack.runSequence.lastOrNull;
    if (edited?.savedResult == null || rack.runSequence.length < (widget.editingStepNumber ?? 1)) return;
    final saved = edited!.savedResult!;
    final risers = widget.editingRiserCuts;
    final settings = {...saved.settings}..remove('needsReview');
    if (widget.editingResult?.settings['fromBox'] == 'true') {
      for (final entry in widget.editingResult!.settings.entries) {
        if (entry.key.startsWith('box') || entry.key == 'strutAboveFloor') {
          settings.putIfAbsent(entry.key, () => entry.value);
        }
      }
      final delta = (edited.stub ?? 0) - (widget.editingResult!.inputs['Stub'] ?? 0);
      for (final key in ['boxToRack', 'boxToStrut', 'strutAboveFloor']) {
        final original = double.tryParse(widget.editingResult!.settings[key] ?? '');
        if (original != null) settings[key] = '${original + delta}';
      }
    }
    final result = SavedBendResult(mode: saved.mode, pipes: saved.pipes,
      progression: saved.progression, inputs: saved.inputs, settings: settings,
      panelStraightCuts: saved.panelStraightCuts);
    Navigator.of(context).pop(RunSegment(type: edited.type, label: edited.label,
      savedResult: result, length: edited.length + risers.fold(0.0, (sum, n) => sum + n),
      degrees: edited.degrees, stub: edited.stub, leg: edited.leg,
      direction: edited.direction, kick90: edited.isKick90, riserCuts: risers,
      multiplier: edited.multiplier, isBoxTransition: edited.isBoxTransition));
  }

  void _applyRackRoutes(String name, List<int> branch, List<int> ended) {
    final kept = [for (int i = 0; i < _rackPipeSizes.length; i++) if (!ended.contains(i)) i];
    if (kept.isEmpty || kept.length == branch.length) return;
    final remapped = branch.map((i) => kept.indexOf(i)).toList();
    if (ended.isNotEmpty) {
      final sizes = [for (final i in kept) _rackPipeSizes[i]];
      final offsets = continuingOffsets(rack.pipeProgressionOffsets, kept);
      final width = offsets.last + (_rackPipeOd(sizes.first) + _rackPipeOd(sizes.last)) / 2;
      _applyContinuingRack(RackChange(kept, sizes, offsets,
          RackState.parseInches(runC2C.text), _rackSpacingIsCenterToCenter,
          RackState.suggestedStrutLength(width)));
    }
    if (branch.isNotEmpty) {
      _createRackBranch(name, remapped);
    } else {
      setState(() => _splittingRack = false);
    }
  }
  void _createRackBranch(String name, List<int> selected) {
    _hideKeypad();
    _ownedBranches ??= widget.branches == null
        ? RackBranches(_branchConfiguration('Main Rack', rack), projectName: _currentProjectName) : null;
    final workspace = _branches!;
    final from = workspace.branches.indexWhere((b) => identical(b.rack, rack));
    final parentConfig = _branchConfiguration(workspace.branches[from].name, rack);
    workspace.split(from: from, name: name, selected: selected,
      spacing: parentConfig.spacing, centerToCenter: parentConfig.centerToCenter,
      conduitType: parentConfig.conduitType, benders: parentConfig.benders, strutLength: 0);
    _loadBranchConfiguration(parentConfig);
    setState(() { _splittingRack = false; _editingContinuingRack = false; });
    _selectRackBranch(workspace.branches.length - 1);
  }

  void _selectRackBranch(int index) {
    _hideKeypad();
    _syncRackBranchLayout();
    if (widget.onBranchSelected != null) {
      widget.onBranchSelected!(index);
    } else {
      setState(() => _branches!.active = index);
    }
  }

  void _syncRackBranchLayout() {
    final branch = _branches?.branches.firstWhereOrNull((item) => identical(item.rack, rack));
    if (branch != null) branch.updateLayoutFrom(_branchConfiguration(branch.name, rack));
  }

  Widget _activeRackSelector() {
    final workspace = _branches;
    if (workspace == null || workspace.branches.length < 2) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.all(8), child: Column(children: [
      Wrap(spacing: 6, runSpacing: 6, children: [for (int i = 0; i < workspace.branches.length; i++)
        _BeveledButton(width: 140, active: identical(workspace.branches[i].rack, rack),
          onTap: () => _selectRackBranch(i), child: Text(workspace.branches[i].name,
            maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: kLight, fontWeight: FontWeight.bold))),
      ]),
    ]));
  }

  void _applyContinuingRack(RackChange change) {
    if (_resultBeforeRackChange == null && _lastResultView != null) {
      _resultBeforeRackChange = rack.runSequence.reversed
          .firstWhereOrNull((stage) => stage.savedResult != null)?.savedResult;
    }
    rack.changeContinuingPipes(change.sources, change.sizes);
    setState(() {
      _rackPipeSizes..clear()..addAll(change.sizes);
      _rackPipeCount = change.sizes.length;
      rackPipeCountCtl.text = '$_rackPipeCount';
      _rackDefaultPipeSize = change.sizes.first;
      rackDefaultPipeSizeCtl.text = _rackDefaultPipeSize;
      _selectedRackPipe = 0;
      _rackSpacingIsCenterToCenter = change.centerToCenter;
      _spacingInteracted = true;
      runC2C.text = RackState.inchFmt(change.spacing);
      strutLengthCtl.text = RackState.inchFmt(change.strutLength);
      _strutLengthManuallyEdited = true;
      _continuingOffsets = List.of(change.offsets);
      _continuingLayoutKey = _rackLayoutKey;
      _editingContinuingRack = false;
    });
    _sendPipeProgressionOffsetsToRackState();
    _clearRackBenderIfPipeChanged();
    for (int i = 0; i < rack.allConduits.length; i++) {
      final bender = _rackBenderByPipeKey['${_rackConduitType}_${_rackPipeSizeKey(_rackPipeSizes[i])}'];
      if (bender == null) continue;
      final pipe = rack.allConduits[i];
      pipe.benderBrand = bender.brand;
      pipe.benderGain = bender.gain;
      pipe.benderTakeup = bender.deduct;
      pipe.benderCLR = bender.clr;
      pipe.pipeOD = _rackPipeOd(_rackPipeSizes[i]);
      pipe.benderOverridden = true;
    }
    if (_getUnassignedSizes().isNotEmpty) {
      setState(() {
        _isRackBenderExpanded = true;
        _isRackBendTypeExpanded = false;
        _benderWarningActive = false;
      });
    }
    rack.forceRefresh();
  }

  Widget _buildNextBendSection() {
    final canChangeRack = rack.runSequence.any((stage) => stage.type == RunSegmentType.bend);
    final fromBox = rack.runSequence.firstOrNull?.isBoxTransition == true;
    final stepNum = 3 + (_savedStartingPoint != null ? 1 : 0) +
        (rack.runSequence.isNotEmpty && _lastResultView != null ? 1 : 0);

    return _buildGroupContainer(
      child: Column(
        children: [
          KeyedSubtree(
            key: _nextBendKey,
            child: _SectionTitleButton(
            label: '$stepNum. NEXT BEND',
            fontSize: 19,
            height: 60,
            isActive: true, // Keep open by default in Next Bend mode
            onTap: () {},
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Column(
              children: [
                // Offer continuation changes only after the first bend exists.
                _activeRackSelector(),
                if ((fromBox ? rack.startingBoxAboveFloor : rack.startingRackAboveFloor) == null)
                  _floorReferenceRow(fromBox: fromBox),
                if (canChangeRack) ...[
                if (_splittingRack)
                  RackSplitEditor(sizes: List.of(_rackPipeSizes), offsets: List.of(rack.pipeProgressionOffsets),
                    outsideDiameter: _rackPipeOd,
                    existingNames: _branches?.branches.map((b) => b.name).toList() ?? ['Main Rack'],
                    onCreate: _createRackBranch, onApply: _applyRackRoutes, onCancel: () => setState(() => _splittingRack = false))
                else
                  RackPipeStrip(sizes: _rackPipeSizes, offsets: rack.pipeProgressionOffsets,
                    slotSpacing: RackState.parseInches(runC2C.text) +
                        (_rackSpacingIsCenterToCenter || _rackPipeSizes.isEmpty ? 0 : _rackPipeOd(_rackPipeSizes.first))),
                const SizedBox(height: 8),
                ],
                if (!canChangeRack || (!_editingContinuingRack && !_splittingRack)) ...[
                TweenAnimationBuilder<double>(
                  key: ValueKey(_straightFeedbackId),
                  tween: Tween(begin: _straightAddedMessage == null ? 0.0 : 1.0, end: 0.0),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero : const Duration(milliseconds: 700),
                  builder: (context, pulse, child) => Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.blueAccent.withAlpha(30),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Color.lerp(Colors.blueAccent.withAlpha(100),
                            Colors.lightBlueAccent, pulse)!,
                        width: 1.2 + 1.8 * pulse),
                    ),
                    child: child,
                  ),
                  child: Column(
                    children: [
                    Row(children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ADD STRAIGHTS',
                                style: TextStyle(
                                    color: Colors.blueAccent,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.1)),
                            Text('10ft (120") Sticks',
                                style: TextStyle(
                                    color: Colors.white60,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _BeveledButton(
                            width: 40,
                            height: 40,
                            onTap: () => setState(() => _straightSticksCount =
                                math.max(1, _straightSticksCount - 1)),
                            child: const Text('-',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold)),
                          ),
                          Container(
                            width: 45,
                            alignment: Alignment.center,
                            child: Text('$_straightSticksCount',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900)),
                          ),
                          _BeveledButton(
                            width: 40,
                            height: 40,
                            onTap: () => setState(() => _straightSticksCount++),
                            child: const Text('+',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 12),
                          _BeveledButton(
                            width: 80,
                            height: 40,
                            active: true,
                            onTap: () {
                              _recordStraightLength(
                                  _straightSticksCount * RunSegment.stockStickLength);
                              setState(() => _straightSticksCount = 1);
                            },
                            child: const Text('ADD',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13)),
                          ),
                        ],
                      ),
                    ],
                    ),
                    if (_straightAddedMessage case final message?) ...[
                      const SizedBox(height: 6),
                      Semantics(
                        liveRegion: true,
                        child: Text(message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.lightBlueAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                    ],
                  ),
                ),

                const SizedBox(height: 8),
                _BeveledButton(
                  onTap: () {
                    _hideKeypad();
                    setState(() {
                      _isAddingStraightSegment = !_isAddingStraightSegment;
                      _editingSegmentIndex = null;
                      straightRunLengthCtl.clear();
                    });
                  },
                  child: Text(_isAddingStraightSegment
                      ? 'Close Custom Straight Length ▴'
                      : 'Add Custom Straight Length ▾',
                      style: const TextStyle(color: kLight, fontWeight: FontWeight.w700)),
                ),
                if (_isAddingStraightSegment && !_isProjectHubVisible) ...[
                  const SizedBox(height: 8),
                  _buildStraightPipeAdder(),
                ],
                const SizedBox(height: 8),

                Row(
                  children: [
                    Expanded(
                      child: _BeveledButton(
                        onTap: () {
                          rack.resetParallel90sState();
                          rack.beginParallel90Continuation();
                          rack.setCalcMode(RackCalcMode.parallel90);
                          _beginNewBendResult();
                          rack.setIsFromBox(false);
                          if (rack.parallel90OnWall) _parallel90Direction = 'down';
                          rack.setParallel90Direction(_parallel90Direction);
                          rack.select(0);
                          setState(() {
                            _selectedRackPipe = 0;
                            _currentSet = 0;
                            _showRackSetupStart = false;
                            _isParallel90sMode = true;
                            stubCtl.clear();
                            legCtl.clear();
                            _parallel90ShowResults = false;
                            _showParallel90Measurements = true;
                            _activeController = stubCtl;
                            _isKeypadVisible = false;
                            _clearOnNextInput = true;
                          });
                        },
                        child: const Text('90s',
                            style: TextStyle(
                                color: kLight,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _BeveledButton(
                        onTap: _chooseNewOffset,
                        child: const Text('Offsets',
                            style: TextStyle(
                                color: kLight,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _BeveledButton(
                        onTap: () {
                          _resetKickInputsOnly();
                          _beginNewBendResult();
                          setState(() {
                            _showRackSetupStart = false;
                            _isKick90sMode = true;
                            _activeController = kickHeightCtl;
                            _isKeypadVisible = false;
                            _clearOnNextInput = true;
                          });
                          rack.setCalcMode(RackCalcMode.kick90);
                        },
                        child: const Text('Kick 90s',
                            style: TextStyle(
                                color: kLight,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
                if (canChangeRack) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: _BeveledButton(
                      subtle: true,
                      height: 52,
                      onTap: () => setState(() => _splittingRack = true),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('CONTINUE / BRANCH / END PIPES',
                                  style: TextStyle(
                                      color: kLight, fontWeight: FontWeight.w800)),
                            ),
                            Text('Optional',
                                style: TextStyle(color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  double? get _boxToStrutTop {
    final strutTop = rack.startingStrutTopAboveFloor;
    final boxTop = rack.startingBoxAboveFloor;
    return strutTop == null || boxTop == null ? null : strutTop - boxTop;
  }

  double _calculateStartingPointStub() {
    if (_boxToStrutTop case final rise?) {
      if (rise <= 0) return 0;
      // The conduit rests on the support. The bend rise reaches the top
      // of the largest conduit, while the floor measurement is to the strut.
      final pipeOD = _rackPipeSizes.map(_rackPipeOd).fold(0.0, math.max);
      return rise + pipeOD;
    }
    final distBoxRaw = RackState.parseInches(distanceFromBoxCtl.text);
    final od = _rackPipeOd(
        _rackDefaultPipeSize.isEmpty ? '0.5' : _rackDefaultPipeSize);

    // Vertical Rise component (including Top/Bot landing adjustment)
    final verticalRise = rack.measureToTop ? (distBoxRaw + od) : distBoxRaw;

    return verticalRise;
  }

  Widget _buildStartingPointSection() {
    final boxToStrutTop = _boxToStrutTop;
    final hasStrutHeight = rack.startingStrutTopAboveFloor != null;
    final verticalSupport = RackState.parseInches(firstSupportFromBoxCtl.text);
    final firstVertical = verticalSupport > 0 ? verticalSupport : 36.0;
    final rise = hasStrutHeight && boxToStrutTop == null
        ? 0.0 : _calculateStartingPointStub();
    final horizontalSupport = RackState.parseInches(firstSupportPosCtl.text);
    final run = RackState.parseInches(wallToSupportCtl.text) - rack.supportDepth;
    final plan = rack.planBoxStart90(
      rise: rise,
      run: run,
      fullStick: _startingPointFullStick,
      horizontalSupport: horizontalSupport,
    );
    TextEditingController? nextInput;
    final showInputGuide = !_isKeypadVisible && _savedStartingPoint == null;
    if (showInputGuide) {
      if (hasStrutHeight && (boxToStrutTop == null || boxToStrutTop <= 0)) {
        nextInput = _boxFloorHeightCtl;
      } else if (!hasStrutHeight && RackState.parseInches(distanceFromBoxCtl.text) <= 0) {
        nextInput = distanceFromBoxCtl;
      } else if (rise > firstVertical && firstSupportFromBoxCtl.text.isEmpty) {
        nextInput = firstSupportFromBoxCtl;
      } else if (plan == null) {
        nextInput = wallToSupportCtl;
      } else if (firstSupportPosCtl.text.isEmpty) {
        nextInput = firstSupportPosCtl;
      }
    }
    final plannedHorizontalSupport = plan == null || horizontalSupport <= 0
        ? null
        : _startingPointFullStick
            ? math.min(horizontalSupport, plan.leg - 2)
            : horizontalSupport;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Flexible(
              child: Padding(
                padding: EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'STARTING POINT (OPTIONAL)',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2),
                ),
              ),
            ),
            if (rack.runSequence.isEmpty)
              GestureDetector(
                onTap: () {
                  setState(() {
                    _startingPointMode = 'Straight';
                    startingPointDistanceCtl.clear();
                    distanceFromBoxCtl.clear();
                    wallToSupportCtl.clear();
                    stubCtl.clear();
                  });
                },
                child: const Padding(
                  padding: EdgeInsets.only(right: 4, bottom: 8),
                  child: Text('RESET',
                      style: TextStyle(
                          color: kRed,
                          fontSize: 10,
                          fontWeight: FontWeight.w900)),
                ),
              ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: _BeveledButton(
                height: 34,
                active: _startingPointMode == 'Straight',
                onTap: () => setState(() => _startingPointMode = 'Straight'),
                child: const Text('Straight',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _BeveledButton(
                height: 34,
                active: _startingPointMode == '90Up',
                onTap: () => setState(() => _startingPointMode = '90Up'),
                child: const Text('90 Up from Box',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_startingPointMode == 'Straight') ...[
          _rackSetupInfoRow(
            'Distance from Box',
            _addInchIfMissing(startingPointDistanceCtl.text),
            onTap: () => _showKeypad(startingPointDistanceCtl),
          ),
          if (startingPointDistanceCtl.text.isNotEmpty &&
              startingPointDistanceCtl.text != '0"') ...[
            const SizedBox(height: 8),
            _BeveledButton(
              height: 40,
              active: false,
              redOutline: true,
              onTap: () {
                final dist =
                    RackState.parseInches(startingPointDistanceCtl.text);
                if (_savedStartingPoint != null) {
                  _goToChooseNextBend();
                  return;
                }
                if (!dist.isFinite || dist <= 0) return;
                rack.addStraightSegment(dist,
                    multiplier: _rackPipeCount, customLabel: 'Initial Run');
                _triggerHubFlash();
                _hideKeypad();
                _goToChooseNextBend();
              },
              child: Text(
                _savedStartingPoint == null ? 'ADD INITIAL RUN TO HUB' : 'BACK TO NEXT BEND',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12),
              ),
            ),
          ],
        ] else ...[
          // VERTICAL TRANSITION BLOCK
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(180),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFC0C0C0), width: 1.2),
            ),
            child: Column(
              children: [
                if (rack.startingStrutTopAboveFloor != null)
                  _rackSetupInfoRow(
                    'Rack strut above finished floor',
                    RackState.feetInchFmt(rack.startingRackAboveFloor!),
                    leadingInput: _floorStrutEdgeButtons(),
                    noBorder: true,
                  ),
                if (hasStrutHeight)
                  const Divider(color: Colors.white24, height: 1),
                _floorReferenceRow(
                  fromBox: true,
                  noBorder: true,
                  highlight: nextInput == _boxFloorHeightCtl,
                ),
                if (boxToStrutTop != null && boxToStrutTop <= 0)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('The top of the box must be below the top of the strut.',
                        style: TextStyle(color: Colors.amber)),
                  ),
                if (!hasStrutHeight) ...[
                  const Divider(color: Colors.white24, height: 1),
                  _rackSetupInfoRow(
                    'Vertical (Box to Rack)',
                    _addInchIfMissing(distanceFromBoxCtl.text),
                    onTap: () => _showKeypad(distanceFromBoxCtl, preserveValue: true),
                    noBorder: true,
                    highlight: nextInput == distanceFromBoxCtl,
                    leadingInput: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        setState(() => rack.setMeasureToTop(!rack.measureToTop));
                      },
                      child: Container(
                        width: 50,
                        height: 28,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [Color(0xFF8A1010), Color(0xFFD12A2A)]),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.white38),
                        ),
                        child: Center(
                          child: Text(
                            rack.measureToTop ? 'TOP' : 'BOT',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 10),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                const Divider(color: Colors.white24, height: 1),
                _rackSetupInfoRow(
                  _boxVerticalSupportLabel,
                  boxToStrutTop != null && verticalSupport <= 0 && rise > firstVertical
                      ? RackState.inchFmt(firstVertical)
                      : _addInchIfMissing(firstSupportFromBoxCtl.text),
                  onTap: () => _showKeypad(firstSupportFromBoxCtl, preserveValue: true),
                  noBorder: true,
                  highlight: nextInput == firstSupportFromBoxCtl,
                ),
                const Divider(color: Colors.white24, height: 1),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Support Type:',
                          style: TextStyle(
                              color: Color(0xFFE0E0E0),
                              fontSize: 16,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _BeveledButton(
                            width: 70,
                            height: 30,
                            active: rack.supportDepth == 1.625,
                            onTap: () {
                              setState(() {
                                rack.setSupportDepth(1.625);
                                _updateWallFromSupport();
                              });
                            },
                            child: const Text('1-5/8"',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 8),
                          _BeveledButton(
                            width: 70,
                            height: 30,
                            active: rack.supportDepth == 0.875,
                            onTap: () {
                              setState(() {
                                rack.setSupportDepth(0.875);
                                _updateWallFromSupport();
                              });
                            },
                            child: const Text('7/8"',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // HORIZONTAL RUN BLOCK
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(180),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFC0C0C0), width: 1.2),
            ),
            child: Column(
              children: [
                _rackSetupInfoRow(
                  'Horizontal (Off Wall)',
                  _startingPointFullStick
                      ? (plan == null ? '—' : RackState.inchFmt(plan.leg))
                      : _addInchIfMissing(wallToSupportCtl.text),
                  onTap: _startingPointFullStick
                      ? null
                      : () => _showKeypad(wallToSupportCtl, preserveValue: true),
                  noBorder: true,
                  highlight: nextInput == wallToSupportCtl,
                  trailingSide: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'MAX\nPIPE?',
                        style: TextStyle(
                            color: Colors.white60,
                            fontSize: 8,
                            fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(width: 6),
                      _FullStickToggle(
                        useLetters: true,
                        value: _startingPointFullStick,
                        onChanged: (val) {
                          if (_activeController == wallToSupportCtl) {
                            _saveStateFromActiveController();
                            _hideKeypad();
                          }
                          setState(() {
                            _startingPointFullStick = val;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                if (_startingPointFullStick && plan != null &&
                    plan.riserCuts.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: plan.fullRiserClearance == null ? null : BoxDecoration(
                      color: const Color(0xFF2D2618),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amberAccent),
                    ),
                    child: Text(
                      plan.fullRiserClearance != null
                          ? 'Full risers leave only '
                              '${RackState.inchFmt(plan.fullRiserClearance!)} '
                              'of vertical room for the 90. Cut Pipe '
                              '${plan.riserCuts.length} to '
                              '${RackState.inchFmt(plan.riserCuts.last)} for a '
                              '${RackState.feetInchFmt(plan.stub)} stub on Pipe '
                              '${plan.riserCuts.length + 1}. Use the rest of that '
                              'stick off the wall.'
                          : plan.riserCuts.last < RunSegment.stockStickLength
                          ? 'Cut Pipe ${plan.riserCuts.length} to '
                              '${RackState.inchFmt(plan.riserCuts.last)} to leave '
                              'enough vertical length for the 90. Bend the next full '
                              'stick and use its remaining length off the wall.'
                          : 'Use the full straight sticks below the bend. Bend the '
                              'next full stick and use its remaining length off the wall.',
                      style: plan.fullRiserClearance == null
                          ? const TextStyle(color: Colors.white70, fontSize: 12)
                          : const TextStyle(
                              color: Colors.white, fontSize: 15,
                              fontWeight: FontWeight.w600, height: 1.3),
                    ),
                  ),
                if (rise > 0 && plan == null && (_startingPointFullStick || run > 0))
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('The bend needs more room on a 10-foot stick. '
                        'Adjust the off-wall distance or first support.',
                        style: TextStyle(color: Colors.amber)),
                  ),
                const Divider(color: Colors.white24, height: 1),
                _rackSetupInfoRow(
                  'First Support (from Wall)',
                  _addInchIfMissing(firstSupportPosCtl.text),
                  onTap: () {
                    _showKeypad(firstSupportPosCtl, preserveValue: true);
                  },
                  noBorder: true,
                  highlight: nextInput == firstSupportPosCtl,
                ),
                if (plannedHorizontalSupport != null &&
                    plannedHorizontalSupport > 0 &&
                    plannedHorizontalSupport < horizontalSupport)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      'With Full Stick, the support lands at '
                      '${RackState.inchFmt(plannedHorizontalSupport)} from the wall.',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (plan?.riserCuts.isNotEmpty != true) ...[
                Expanded(
                  child: _BeveledButton(
                    height: 40,
                    subtle: true,
                    onTap: () {
                      if (plan == null) return;
                      final distBox =
                          boxToStrutTop ?? RackState.parseInches(distanceFromBoxCtl.text);

                      rack.setStubLength(rise);
                      rack.setDistanceFromBox(distBox);
                      rack.setDistanceFromWall(plan.leg);

                      setState(() {
                        _isKick90sMode = true;
                        _showKickMeasurements = true;
                        _showRackSetupStart = false;
                      });

                      rack.setCalcMode(RackCalcMode.kick90);
                      rack.setKick90RackStyle(Kick90RackStyle.perpendicular);
                    },
                    child: const Text('KICK THIS 90?',
                        style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: _BeveledButton(
                  height: 40,
                  active: true,
                  greenOutline: showInputGuide && nextInput == null && plan != null,
                  onTap: () {
                    if (_savedStartingPoint != null) {
                      _goToChooseNextBend();
                      return;
                    }
                    if (plan != null) {
                      if (_parallel90ShowResults) return;
                      _saveStateFromActiveController();

                      // Clear any existing starting supports to prevent duplicates
                      rack.removeSupportsByLabel('Vertical (from Box)');
                      rack.removeSupportsByLabel('Horizontal (off Wall)');

                      // Transition state to 90s results page
                      rack.setDistanceFromBox(
                          boxToStrutTop ?? RackState.parseInches(distanceFromBoxCtl.text));
                      rack.setIsFromBox(true);
                      rack.setStubLength(plan.stub);
                      rack.setLegLength(plan.leg);
                      rack.setCalcMode(RackCalcMode.parallel90);

                      // Add starting supports
                      // 1. Vertical support (from Box)
                      final distBoxSupport =
                          RackState.parseInches(firstSupportFromBoxCtl.text);
                      final firstVertical = distBoxSupport > 0 ? distBoxSupport : 36.0;
                      for (var station = firstVertical; station < plan.straightRise;
                          station += 120.0) {
                        rack.addSupport(station,
                            label: 'Vertical (from Box) | ${RackState.inchFmt(station)}');
                      }

                      // 2. Horizontal support (the user entered 'First Support (from Wall)')
                      final firstSupFromWall = plannedHorizontalSupport ?? 0;
                      if (firstSupFromWall > 0 && firstSupFromWall <= plan.leg) {
                        // Position is Rise + Support distance off wall
                        rack.addSupport(rise + firstSupFromWall,
                            label:
                                'Horizontal (off Wall) | ${RackState.inchFmt(firstSupFromWall)}');
                      }

                      rack.select(0);
                      setState(() {
                        _selectedRackPipe = 0;
                        _currentSet = 0;
                        _showRackSetupStart = false;

                        _isOffsetMode = false;
                        _isKick90sMode = false;
                        _reviewingStartingPoint = false;
                        _isNextRackMode = true;
                        _isParallel90sMode = true;
                        _parallel90ShowResults = true;
                        _showParallel90Measurements = false;
                        _lastResultView = _RackResultView.parallel90;
                  _latestParallel90WasStartingPoint = rack.isFromBox;
                        _lastResultCommitted = false;
                        _viewingLatestResult = false;

                        _activeController = null;
                        _isKeypadVisible = false;
                        _clearOnNextInput = false;
                      });
                      _commitVisibleResultIfNeeded(riserCuts: plan.riserCuts);
                    }
                  },
                  child: Text(
                    plan?.fullRiserClearance == null
                        ? 'CONTINUE' : 'USE CUT & CONTINUE',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  bool _supportMoveDialogOpen = false;
  bool _stageLayoutDialogOpen = false;

  Future<bool?> _quickSupportDialog(String title, String message,
      {String action = 'ADD SUPPORT', String dismiss = 'NOT NOW'}) {
    return showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF252525),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFC0C0C0), width: 1.5)),
      title: Text(title, style: const TextStyle(color: kLight)),
      content: Text(message, style: const TextStyle(color: Colors.white70)),
      actions: [Padding(padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _BeveledButton(active: true, onTap: () => Navigator.pop(ctx, true),
            child: Text(action, style: const TextStyle(color: kLight, fontWeight: FontWeight.w800))),
          const SizedBox(height: 8),
          _BeveledButton(onTap: () => Navigator.pop(ctx, false),
            child: Text(dismiss, style: const TextStyle(color: kLight, fontWeight: FontWeight.w800))),
        ]))],
    ));
  }

  Map<double, double> _supportGaps() {
    final points = <double>{0, ...rack.supportPositions, rack.supportRunLength}
        .where((p) => p >= 0 && p <= rack.supportRunLength).toList()..sort();
    return {for (var i = 1; i < points.length; i++) points[i - 1]: points[i]};
  }

  Future<void> _checkSupportGaps(Map<double, double> before,
      List<double> previousSupports, double previousEnd) async {
    _hideKeypad();
    // Only flag gaps changed by this edit, not unrelated existing gaps.
    for (final gap in _supportGaps().entries) {
      if (gap.value - gap.key <= 120.001 || before[gap.key] == gap.value) continue;
      if (!mounted) return;
      final add = await _quickSupportDialog('Support gap',
          'Gap is now ${RackState.inchFmt(gap.value - gap.key)} (over 120″). Add a support?');
      if (!mounted) return;
      if (add == true) {
        // Open the existing editor so the user chooses the actual location.
        setState(() {
          _editingSupportIndex = null;
          _editingSupportParentSegmentIndex = null;
          _insertSupportAfter = gap.key;
          supportPosCtl.text = '120';
          _activeController = supportPosCtl;
          _clearOnNextInput = true;
          _isKeypadVisible = true;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = _supportAdderKey.currentContext;
          if (mounted && target != null) Scrollable.ensureVisible(target,
            duration: const Duration(milliseconds: 250));
        });
        return;
      }
    }
    final beyond = rack.supportPositions.where((p) => p > rack.supportRunLength &&
        (!previousSupports.contains(p) || p <= previousEnd)).length;
    if (beyond > 0 && mounted) {
      await _quickSupportDialog('Support beyond pipe',
          '$beyond support(s) are now beyond the pipe end. Keep them for a future extension or edit them in the Hub.',
          action: 'OK', dismiss: 'CLOSE');
    }
  }

  Future<void> _confirmStageLayoutChange(Object id, {double? newLength}) async {
    if (_stageLayoutDialogOpen) return;
    final index = rack.segmentIndex(id);
    if (index == null) return;
    _stageLayoutDialogOpen = true;
    final before = _supportGaps();
    final positions = List<double>.from(rack.supportPositions);
    final end = rack.supportRunLength;
    _hideKeypad();
    try {
      final original = rack.runSequence[index];
      final delta = (newLength ?? 0) - original.length;
      Object? compensateId;
      double? compensateLength;
      if (original.type == RunSegmentType.straight && delta.abs() > 0.000001) {
        for (final neighbor in [index - 1, index + 1]) {
          if (neighbor < 0 || neighbor >= rack.runSequence.length) continue;
          final adjacent = rack.runSequence[neighbor];
          if (adjacent.type == RunSegmentType.straight &&
              !rack.isSharedStage(adjacent.id) && adjacent.length - delta > 0) {
            compensateId = adjacent.id;
            compensateLength = adjacent.length - delta;
            break;
          }
        }
        final choice = await showDialog<String>(context: context,
          builder: (dialog) => AlertDialog(
            backgroundColor: const Color(0xFF252525),
            surfaceTintColor: Colors.transparent,
            title: const Text('Change section or whole run?', style: TextStyle(color: Colors.white)),
            content: Text(
              'This section changes by ${RackState.inchFmt(delta.abs())} '
              '(${delta < 0 ? 'shorter' : 'longer'}). Changing the run length moves '
              'all later bends and the ending box in the drawing. Walls follow the layout; '
              'they are not fixed job-site positions. Existing supports keep their locations. '
              '${compensateId == null ? 'To keep the end at a fixed wall, cancel and plan a compensating straight section.' : 'Keep end position adjusts the adjoining straight to ${RackState.inchFmt(compensateLength!)} so the downstream layout stays in place.'}',
              style: const TextStyle(color: Colors.white70)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialog),
                child: const Text('Cancel', style: TextStyle(color: Colors.white))),
              if (compensateId != null) TextButton(
                key: const ValueKey('rack-keep-end-position'),
                onPressed: () => Navigator.pop(dialog, 'keep'),
                child: const Text('Keep end position', style: TextStyle(color: Colors.white))),
              TextButton(key: const ValueKey('rack-change-run-length'),
                onPressed: () => Navigator.pop(dialog, 'move'),
                child: const Text('Change run length', style: TextStyle(color: Colors.white))),
            ],
          ));
        if (!mounted || choice == null) return;
        if (choice == 'keep') {
          final adjacentIndex = rack.segmentIndex(compensateId!);
          if (adjacentIndex == null) return;
          rack.updateSegment(adjacentIndex, length: compensateLength!);
        }
      }
      if (newLength == null && original.type != RunSegmentType.straight) {
        final remove = await _quickSupportDialog('Remove stage?',
            'Removing this stage reconnects the remaining run and can move later bends '
            'and the ending box. Walls follow the layout, not fixed site coordinates. '
            'Existing supports will stay in place.', action: 'REMOVE', dismiss: 'CANCEL');
        if (!mounted || remove != true) return;
      }
      final current = rack.segmentIndex(id);
      if (current == null) return;
      if (newLength == null) {
        rack.removeSegment(current);
      } else {
        rack.updateSegment(current, length: newLength);
      }
      setState(() { _editingSegmentIndex = null; _editingSupportIndex = null; });
      await _checkSupportGaps(before, positions, end);
    } finally {
      _stageLayoutDialogOpen = false;
    }
  }

  Future<void> _confirmSupportInsert(double distance) async {
    final anchor = _insertSupportAfter;
    if (anchor == null || _supportMoveDialogOpen || !distance.isFinite || distance <= 0) return;
    final fromStart = anchor == 0 && !rack.supportPositions.contains(0);
    final inserted = fromStart
        ? (rack.supportPositions.isEmpty || distance < rack.supportPositions.first) &&
            !rack.isSharedSupport(distance)
        : rack.insertSupportAfter(anchor, distance, moveDownstream: false);
    if (fromStart && inserted) rack.addPlannedSupport(distance);
    if (!inserted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:
        Text('Enter a distance smaller than the gap to the next support.')));
    }
    setState(() => _insertSupportAfter = null);
  }
  Future<void> _confirmSupportMove(double measurement) async {
    if (_supportMoveDialogOpen) return;
    final index = _editingSupportIndex;
    if (index == null || index >= rack.supportPositions.length) return;
    final original = rack.supportPositions[index];
    final parent = _editingSupportParentSegmentIndex;
    final label = rack.getSupportLabel(original);
    double position;
    if (parent != null && label?.startsWith('Support (Panel) | ') == true) {
      final end = rack.runSequence.take(parent + 1)
          .fold<double>(0, (sum, segment) => sum + segment.supportLength);
      position = end - measurement;
    } else if (parent != null && label != null && label.contains('Turn') &&
        rack.runSequence[parent].distanceBefore90 != null) {
      final start = rack.runSequence.take(parent).fold<double>(0, (sum, s) => sum + s.supportLength);
      final corner = start + rack.runSequence[parent].distanceBefore90!;
      position = corner + (_editingSupportIsIncoming ? -measurement : measurement);
    } else if (label == 'Support (from Run Start)' ||
        (!rack.hubStartsAtBox &&
          (label == 'Vertical (from Box)' || label == 'Support (from Box)'))) {
      position = measurement;
    } else if (label != null && label.contains(' | ') &&
        (label.contains('from Box') || label.contains('off Wall'))) {
      position = original + measurement - RackState.parseInches(label.split(' | ')[1]);
    } else {
      position = (index == 0 ? 0 : rack.supportPositions[index - 1]) + measurement;
    }
    final delta = position - original;
    if (delta.abs() < 0.000001) {
      setState(() {
        _editingSupportIndex = null;
        _editingSupportParentSegmentIndex = null;
      });
      return;
    }
    _supportMoveDialogOpen = true;
    final before = _supportGaps();
    final positions = List<double>.from(rack.supportPositions);
    final end = rack.supportRunLength;
    try {
      if (!rack.moveSupport(index, position)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Keep the support between its neighboring supports.')));
        return;
      }
      setState(() {
        _editingSupportIndex = null;
        _editingSupportParentSegmentIndex = null;
      });
      await _checkSupportGaps(before, positions, end);
    } finally {
      _supportMoveDialogOpen = false;
    }
  }
  void _applyInitialKickHandoff() {
    final source = widget.initialKick!;
    _kickHandoffActive = true;
    _rackPipeCount = widget.initialPipeCount ?? 3;
    _rackPipeSizes.clear();
    _rackPipeSizes.addAll(widget.initialPipeSizes ??
        List.filled(_rackPipeCount, source.bender.conduitSize));
    _rackDefaultPipeSize = _rackPipeSizes.first;
    _rackConduitType = widget.boxLayoutConduitType ?? 'EMT';
    _rackSpacingIsCenterToCenter = widget.initialSpacingIsC2C;
    _spacingInteracted = true;
    rackPipeCountCtl.text = '$_rackPipeCount';
    rackDefaultPipeSizeCtl.text = _rackDefaultPipeSize;
    runC2C.text = RackState.inchFmt(widget.initialSpacing ?? 2);
    rack.setConduitType(_rackConduitType);
    rack.setIsFromBox(false);
    rack.setCalcMode(RackCalcMode.kick90);
    _isKick90sMode = true;
    _isParallel90sMode = false;
    _isOffsetMode = false;
    _showRackSetupStart = false;
    _showRackSetupOutput = true;
    _skipStartingPoint = true;
    _showKickMeasurements = true;
    _showRackResults = false;
    _showKickTypeSelector = false;
    _showKickTypeCard = true;
    _kickTypeConfirmed = false;
    _kickMeasurementsExpanded = true;
    _showKickBendingMethodCard = false;
    _selectedKickStyle = 'Parallel';
    _selectedKickType = 'Parallel';
    _activeController = null;
    _isKeypadVisible = false;
    _sendPipeProgressionOffsetsToRackState();
    _applyInitialBenderHandoff(); // Common bender/method restore with per-pipe overrides.
    kickStubCtl.setInches(source.stub);
    kickHeightCtl.text = RackState.inchFmt(source.height);
    kickAngleCtl.text = '${source.angle}°';
    kickLegCtl.text = RackState.inchFmt(source.leg);
    kickMatchBendCtl.clear();
    _applyKickRackInputsToState();
  }

  Widget _buildGroupContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(6),
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC0C0C0), width: 1.5),
      ),
      child: child,
    );
  }

  Widget _floorReferenceRow({
    Key? key,
    required bool fromBox,
    bool noBorder = false,
    bool highlight = false,
  }) {
    final label = fromBox ? 'Finished floor to top of box' :
        'Finished floor to strut';
    final current = fromBox ? rack.startingBoxAboveFloor : rack.startingRackAboveFloor;
    final controller = fromBox ? _boxFloorHeightCtl : _strutFloorHeightCtl;
    return Builder(key: key, builder: (rowContext) => _rackSetupInfoRow(
      label,
      _activeController == controller ? controller.text
          : current == null ? 'Set' : RackState.feetInchFmt(current),
      leadingInput: fromBox ? null : _floorStrutEdgeButtons(),
      noBorder: noBorder,
      highlight: highlight,
      onTap: () {
        if (_activeController == controller) return;
        if (key == _rackSetupHeightKey) {
          _openRackHeightEntry();
          return;
        }
        _showFloorHeightKeypad(fromBox: fromBox);
        if (!fromBox) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (rowContext.mounted && _activeController == controller) {
            Scrollable.ensureVisible(rowContext, alignment: .2);
          }
        });
      },
    ));
  }

  Widget _floorStrutEdgeButtons() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final top in [true, false])
        Padding(
          padding: EdgeInsets.only(left: top ? 0 : 4),
          child: Semantics(
            selected: top == rack.floorStrutToTop,
            label: top ? 'Top of strut' : 'Bottom of strut',
            button: true,
            child: _BeveledButton(
              width: 39,
              height: 32,
              active: top == rack.floorStrutToTop,
              onTap: () {
                if (top == rack.floorStrutToTop) return;
                if (_editingStrutFloorHeight) _saveStateFromActiveController();
                rack.setFloorStrutEdge(top);
                if (_editingStrutFloorHeight) _showFloorHeightKeypad(fromBox: false);
              },
              child: Text(top ? 'TOP' : 'BOT',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
            ),
          ),
        ),
    ],
  );

  static const _panelHeightLabel = 'Box / Panel Entry Height (Optional)';

  Widget _panelHeightRow(double? backOf90) {
    final height = _boxPanelEntryHeight;
    return Column(children: [Builder(builder: (rowContext) => _rackSetupInfoRow(
      _panelHeightLabel,
      _editingPanelFloorHeight ? _panelFloorHeightCtl.text
          : backOf90 == null ? 'Set rack height first'
          : height == null ? 'Set' : RackState.feetInchFmt(height),
      noBorder: true,
      trailingSide: !_editingPanelFloorHeight && height == null ? null :
          IconButton(
            tooltip: _editingPanelFloorHeight ? 'Cancel panel height edit' : 'Clear panel height',
            icon: const Icon(Icons.close, color: kLight, size: 20),
            onPressed: () {
              if (!_editingPanelFloorHeight) _boxPanelEntryHeight = null;
              _hideKeypad();
            },
          ),
      onTap: () {
        if (_editingPanelFloorHeight) return;
        if (backOf90 == null) {
          _showFloorHeightKeypad(fromBox: false);
          return;
        }
        _panelBackOf90 = backOf90;
        _showHeightKeypad(_panelFloorHeightCtl, height);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (rowContext.mounted && _editingPanelFloorHeight) {
            Scrollable.ensureVisible(rowContext, alignment: .2);
          }
        });
      },
    )),
      Align(alignment: Alignment.centerRight, child: TextButton(
        key: const ValueKey('rack-panel-skip'),
        onPressed: () {
          _hideKeypad();
          setState(() {
            _boxPanelEntryHeight = null;
            _panelFloorHeightCtl.clear();
          });
        },
        child: const Text('Skip', style: TextStyle(color: kLight)),
      )),
    ]);
  }

  Widget _rackSetupInfoRow(String label, String value,
      {VoidCallback? onTap,
      Widget? leadingInput,
      Widget? trailingBottom,
      Widget? trailingSide,
      bool noBorder = false,
      bool highlight = false}) {
    final bool isActive =
        (label == 'Pipe Count' && _isKeypadVisible &&
            _activeController == rackPipeCountCtl) ||
            (label == 'Finished floor to strut' && _editingStrutFloorHeight) ||
            (label == 'Finished floor to top of box' && _editingBoxFloorHeight) ||
            (label == _panelHeightLabel && _editingPanelFloorHeight) ||
            (label == 'Default Pipe Size (Temporary)' &&
                _activeController == rackDefaultPipeSizeCtl) ||
            (label == 'Spacing' && _activeController == runC2C) ||
            (label == 'Vertical (Box to Rack)' &&
                _activeController == distanceFromBoxCtl) ||
            (label == _boxVerticalSupportLabel &&
                _activeController == firstSupportFromBoxCtl) ||
            (label == 'Horizontal (Off Wall)' &&
                _activeController == wallToSupportCtl) ||
            (label == 'First Support (from Wall)' &&
                _activeController == firstSupportPosCtl);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: noBorder ? Colors.transparent : Colors.black.withAlpha(180),
          borderRadius: BorderRadius.circular(8),
          border: noBorder
              ? null
              : Border.all(
                  color: const Color(0xFFC0C0C0),
                  width: 1.2,
                ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFFE0E0E0),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (leadingInput != null) ...[
              leadingInput,
              const SizedBox(width: 8),
            ],
            if (trailingSide != null) ...[
              trailingSide,
              const SizedBox(width: 8),
            ],
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  width: 92,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isActive
                        ? const Color(0xFF1A0A0A)
                        : const Color(0xFF111111),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isActive || highlight ? kGreen : Colors.white60,
                      width: isActive || highlight ? 1.5 : 1.0,
                    ),
                  ),
                  child: Text(
                    value.isEmpty ? '' : value,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: kLight,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (trailingBottom != null) ...[
                  const SizedBox(height: 6),
                  SizedBox(width: 92, child: trailingBottom),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _rackPipeSizeKey(String displaySize) {
    final s = displaySize.replaceAll('"', '').trim();

    switch (s) {
      case '1/2':
        return '0.5';
      case '3/4':
        return '0.75';
      case '1':
        return '1.0';
      case '1 1/4':
        return '1.25';
      case '1 1/2':
        return '1.5';
      case '2':
        return '2.0';
      case '2 1/2':
        return '2.5';
      case '3':
        return '3.0';
      case '3 1/2':
        return '3.5';
      case '4':
        return '4.0';
      default:
        final d = double.tryParse(s);
        if (d != null) {
          return d.toString().contains('.')
              ? d.toString()
              : '${d.toString()}.0';
        }
        return '0.5';
    }
  }

  double _rackPipeOd(String displaySize) {
    final key = _rackPipeSizeKey(displaySize);

    if (_rackConduitType == 'RMC' || _rackConduitType == 'Rigid') {
      return bending_data.grcOD[key] ?? 0.0;
    }

    return bending_data.emtOD[key] ?? 0.0;
  }

  String? _rackSpacingErrorText() {
    final int count = _rackPipeCount;
    if (count <= 1) return null;

    while (_rackPipeSizes.length < count) {
      _rackPipeSizes.add(_rackDefaultPipeSize);
    }

    final spacing = RackState.parseInches(runC2C.text);
    if (spacing <= 0) return null;

    for (int i = 1; i < count; i++) {
      final previousOd = _rackPipeOd(_rackPipeSizes[i - 1]);
      final currentOd = _rackPipeOd(_rackPipeSizes[i]);

      final clearSpace = _rackSpacingIsCenterToCenter
          ? spacing - (previousOd / 2) - (currentOd / 2)
          : spacing;

      if (clearSpace < 0) {
        return 'Spacing is smaller than pipe OD.';
      }

      if (clearSpace < 1.0) {
        return 'Less than 1" clear — fittings may interfere.';
      }
    }

    return null;
  }

  double _rackWidthNeeded() {
    final int count = _rackPipeCount;
    if (count <= 0) return 0.0;
    if (_continuingLayoutKey == _rackLayoutKey && _continuingOffsets?.length == count) {
      return _continuingOffsets!.last + _rackPipeOd(_rackPipeSizes.first) / 2 +
          _rackPipeOd(_rackPipeSizes.last) / 2;
    }

    while (_rackPipeSizes.length < count) {
      _rackPipeSizes.add(_rackDefaultPipeSize);
    }

    final spacing = RackState.parseInches(runC2C.text);

    if (count == 1) {
      return _rackPipeOd(_rackPipeSizes.first);
    }

    if (_rackSpacingIsCenterToCenter) {
      final firstOd = _rackPipeOd(_rackPipeSizes.first);
      final lastOd = _rackPipeOd(_rackPipeSizes[count - 1]);
      return (firstOd / 2) + (spacing * (count - 1)) + (lastOd / 2);
    }

    double total = 0.0;
    for (int i = 0; i < count; i++) {
      total += _rackPipeOd(_rackPipeSizes[i]);
    }

    total += spacing * (count - 1);
    return total;
  }

  List<double> _rackCenterOffsets(List<double> diameters) {
    if (_continuingLayoutKey == _rackLayoutKey &&
        _continuingOffsets?.length == diameters.length) {
      return List.of(_continuingOffsets!);
    }

    final spacing = RackState.parseInches(runC2C.text);
    final offsets = List<double>.filled(diameters.length, 0);
    for (var i = 1; i < diameters.length; i++) {
      final radii = (diameters[i - 1] + diameters[i]) / 2;
      offsets[i] = offsets[i - 1] +
          (_rackSpacingIsCenterToCenter ? spacing : spacing + radii);
    }
    return offsets;
  }

  Widget _buildRackPreview({
    bool showSizeButtons = true,
    bool fitToWidth = false,
    bool showSideLabels = false,
  }) {
    final int pipeCount = _rackPipeCount;
    if (pipeCount <= 0) return const SizedBox.shrink();

    // Guard: Ensure sizes list matches count before building UI
    while (_rackPipeSizes.length < pipeCount) {
      _rackPipeSizes
          .add(_rackDefaultPipeSize.isEmpty ? '1/2"' : _rackDefaultPipeSize);
    }
    if (_rackPipeSizes.length > pipeCount) {
      _rackPipeSizes.removeRange(pipeCount, _rackPipeSizes.length);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(180),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFC8C8C8), width: 1.2),
      ),
      child: Column(
        children: [
          LayoutBuilder(builder: (context, constraints) {
            final diameters = _rackPipeSizes.map(_rackPipeOd).toList();
            final centers = _rackCenterOffsets(diameters);
            final leftEdge = List.generate(pipeCount,
                (i) => centers[i] - diameters[i] / 2).reduce(math.min);
            final rightEdge = List.generate(pipeCount,
                (i) => centers[i] + diameters[i] / 2).reduce(math.max);
            final pipeWidth = rightEdge - leftEdge;
            final strutLength = _strutLengthManuallyEdited ||
                    _activeController == strutLengthCtl
                ? math.max(0.0, RackState.parseInches(strutLengthCtl.text))
                : RackState.suggestedStrutLength(_rackWidthNeeded());
            final span = math.max(pipeWidth, strutLength);
            final fitScale = math.max(0.0, constraints.maxWidth - 16) /
                math.max(span, 1);
            final scale = fitToWidth
                ? math.min(fitScale, 30.0)
                : fitScale.clamp(20.0, 30.0);
            final drawingWidth = math.max(44.0, span * scale + 16);
            final pipeHeight = diameters.reduce(math.max) * scale;
            final strutWidth = strutLength * scale;
            final strutLeft = (drawingWidth - strutWidth) / 2;
            // Keep Pipe 1 on the turn side of the approach strip.
            // The photo's pipe order is specific to the photographed view.
            final kickStripDirection = _usesTopViewKick
                ? _kickPlanDirection : _kickDirection;
            final flipRight = (_isKick90sMode && kickStripDirection == 'right') ||
                // Offsets are viewed from the approaching end, looking forward.
                // For Left, P1 is on the right and matches the top photo pipe.
                (_isOffsetMode && (rack.isRollingMode || rack.offsetDirectionSign == -1)) ||
                (_isParallel90sMode && _parallel90Direction == 'right');
            final x = [
              for (final center in centers)
                drawingWidth / 2 +
                    (center - (leftEdge + rightEdge) / 2) * scale *
                        (flipRight ? -1 : 1),
            ];
            final visualOrder = List.generate(pipeCount, (i) => i)
              ..sort((a, b) => x[a].compareTo(x[b]));
            final tapEdges = [
              0.0,
              for (var i = 1; i < pipeCount; i++)
                (x[visualOrder[i - 1]] + x[visualOrder[i]]) / 2,
              drawingWidth,
            ];

            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: drawingWidth,
                height: math.max(36.0, pipeHeight) + 44,
                child: Stack(
                  children: [
                    if (showSideLabels) ...const [
                      Positioned(
                        left: 0,
                        top: 0,
                        child: Text('L', style: TextStyle(
                          color: Colors.white70, fontSize: 11,
                          fontWeight: FontWeight.w700,
                        )),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Text('R', style: TextStyle(
                          color: Colors.white70, fontSize: 11,
                          fontWeight: FontWeight.w700,
                        )),
                      ),
                    ],
                    for (var i = 0; i < pipeCount; i++)
                      Positioned(
                        left: x[i] - diameters[i] * scale / 2,
                        bottom: 34,
                        child: Container(
                          key: ValueKey('rack-preview-pipe-$i'),
                          width: diameters[i] * scale,
                          height: diameters[i] * scale,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black,
                            border: Border.all(
                              color: i == _selectedRackPipe ? kRed : kLight,
                              width: i == _selectedRackPipe ? 2.5 : 1.5,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(3),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _addInchIfMissing(_rackPipeSizes[i]),
                                style: const TextStyle(
                                  color: kLight,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (strutLength > 0) ...[
                      Positioned(
                        left: strutLeft,
                        bottom: 25,
                        width: strutWidth,
                        height: 9,
                        child: DecoratedBox(
                          key: const ValueKey('rack-preview-strut'),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFFE0E0E0), Color(0xFF4E4E4E)],
                            ),
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(color: Colors.white60),
                          ),
                        ),
                      ),
                      Positioned(
                        left: strutLeft,
                        bottom: 16,
                        width: strutWidth,
                        height: 7,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(
                              left: BorderSide(color: Colors.white60),
                              right: BorderSide(color: Colors.white60),
                              bottom: BorderSide(color: Colors.white60),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Text('Strut ${RackState.inchFmt(strutLength)}'
                            '${_isOffsetMode ? ' · Looking forward' : ''}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ),
                    ],
                    for (var slot = 0; slot < pipeCount; slot++)
                      Positioned(
                        left: tapEdges[slot],
                        bottom: 34,
                        width: tapEdges[slot + 1] - tapEdges[slot],
                        height: math.max(
                          36.0, diameters[visualOrder[slot]] * scale),
                        child: Semantics(
                          button: true,
                          selected: visualOrder[slot] == _selectedRackPipe,
                          label: 'Pipe ${visualOrder[slot] + 1}, '
                              '${_rackPipeSizes[visualOrder[slot]]}',
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              final i = visualOrder[slot];
                              setState(() {
                                _selectedRackPipe = i;
                                _currentSet = i ~/ 3;
                                _benderWarningActive = false;
                              });
                              rack.select(i);
                              _clearRackBenderIfPipeChanged();
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
          if (showSizeButtons) ...[
            if (showSizeButtons) ...[
              const SizedBox(height: 10),
              SingleChildScrollView(
                key: const ValueKey('rack-pipe-size-options'),
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _rackSizeButtonFixed('1/2"'),
                    const SizedBox(width: 3),
                    _rackSizeButtonFixed('3/4"'),
                    const SizedBox(width: 3),
                    _rackSizeButtonFixed('1"'),
                    const SizedBox(width: 3),
                    _rackSizeButtonFixed('1 1/4"'),
                    const SizedBox(width: 3),
                    _rackSizeButtonFixed('1 1/2"'),
                    const SizedBox(width: 3),
                    _rackSizeButtonFixed('2"'),
                    const SizedBox(width: 3),
                    _rackSizeButtonFixed('2 1/2"'),
                    const SizedBox(width: 3),
                    _rackSizeButtonFixed('3"'),
                    const SizedBox(width: 3),
                    _rackSizeButtonFixed('3 1/2"'),
                    const SizedBox(width: 3),
                    _rackSizeButtonFixed('4"'),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildRackSpacingReview() {
    final choiceKey = _rackPipeSizes.join('|');
    final ask = _isMixedSizes && _rackSpacingIsCenterToCenter &&
        _acceptedMixedSpacing != choiceKey;
    return Container(padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: Colors.black,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ask ? kGreen : Colors.white54, width: ask ? 1.8 : 1.2)),
      child: Column(children: [
        _BeveledButton(onTap: () => setState(() => _spacingReviewExpanded = !_spacingReviewExpanded),
          child: Text('Spacing: ${_rackSpacingIsCenterToCenter ? "Center to Center" : "Space Between"} '
              '${runC2C.text} ${_spacingReviewExpanded ? "▴" : "▾"}',
            textAlign: TextAlign.center, style: const TextStyle(color: kLight, fontWeight: FontWeight.bold))),
        if (ask) ...[
          const Padding(padding: EdgeInsets.symmetric(vertical: 10),
            child: Text('Mixed pipe sizes will have different clear gaps. Keep center spacing or use equal gaps?',
              textAlign: TextAlign.center, style: TextStyle(color: kLight))),
          Row(children: [
            Expanded(child: _BeveledButton(height: 54,
              onTap: () => setState(() { _acceptedMixedSpacing = choiceKey; _spacingReviewExpanded = false; }),
              child: const Text('Keep Center\nto Center', textAlign: TextAlign.center,
                style: TextStyle(color: kLight, fontWeight: FontWeight.bold)))),
            const SizedBox(width: 8),
            Expanded(child: _BeveledButton(height: 54, onTap: () {
              if (_activeController != null) _saveStateFromActiveController();
              setState(() {
                _rackSpacingIsCenterToCenter = false;
                _spacingInteracted = true;
                _spacingReviewExpanded = true;
                _activeController = runC2C;
                _isKeypadVisible = true;
                _clearOnNextInput = true;
                final gap = _gapBeforeMixedSizes;
                runC2C.text = gap != null && gap > 0 ? RackState.inchFmt(gap) : '';
                rack.setSpacing(gap != null && gap > 0 ? gap : 0);
                _sendPipeProgressionOffsetsToRackState();
              });
            }, child: const Text('Use Equal Gaps', textAlign: TextAlign.center,
              style: TextStyle(color: kLight, fontWeight: FontWeight.bold)))),
          ]),
        ],
        if (_spacingReviewExpanded) ...[
          const SizedBox(height: 8),
          _buildDualSpacingCard(),
        ],
      ]));
  }

  Widget _buildDualSpacingCard({bool highlight = false}) {
    final bool hasInput = runC2C.text.trim().isNotEmpty;
    final double spacingVal =
        hasInput ? RackState.parseInches(runC2C.text) : 0.0;

    // Only use OD if default pipe size has been set to something other than 0/empty
    final bool hasPipeSize =
        _rackDefaultPipeSize.isNotEmpty && _rackDefaultPipeSize != '0"';
    final double od = hasPipeSize ? _rackPipeOd(_rackDefaultPipeSize) : 0.0;

    String spaceBetweenDisp = "—";
    String centerToCenterDisp = "—";

    if (hasInput && spacingVal > 0) {
      if (_rackSpacingIsCenterToCenter) {
        centerToCenterDisp = RackState.inchFmt(spacingVal);
        spaceBetweenDisp =
            hasPipeSize ? RackState.inchFmt(math.max(0, spacingVal - od)) : "—";
      } else {
        spaceBetweenDisp = RackState.inchFmt(spacingVal);
        centerToCenterDisp =
            hasPipeSize ? RackState.inchFmt(spacingVal + od) : "—";
      }
    } else if (hasInput) {
      // User has focused/started but hasn't entered a real number yet
      if (_rackSpacingIsCenterToCenter) {
        centerToCenterDisp = runC2C.text;
        spaceBetweenDisp = "—";
      } else {
        spaceBetweenDisp = runC2C.text;
        centerToCenterDisp = "—";
      }
    } else {
      // If we are actively editing spacing, show a 0 in the targeted row
      if (_activeController == runC2C) {
        if (_rackSpacingIsCenterToCenter) {
          centerToCenterDisp = "0\"";
          spaceBetweenDisp = "0\"";
        } else {
          spaceBetweenDisp = "0\"";
          centerToCenterDisp = "0\"";
        }
      }
    }

    final bool isMixedWarning = _rackSpacingIsCenterToCenter && _isMixedSizes;
    if (_isMixedSizes && hasInput && spacingVal > 0 && _rackPipeSizes.length > 1) {
      final converted = <double>[];
      for (int i = 1; i < _rackPipeSizes.length; i++) {
        final radii = (_rackPipeOd(_rackPipeSizes[i - 1]) + _rackPipeOd(_rackPipeSizes[i])) / 2;
        converted.add(_rackSpacingIsCenterToCenter ? spacingVal - radii : spacingVal + radii);
      }
      final low = converted.reduce(math.min), high = converted.reduce(math.max);
      final display = low < 0 ? 'Overlap' :
          (high - low).abs() < 0.000001 ? RackState.inchFmt(low) :
          '${RackState.inchFmt(low)}–${RackState.inchFmt(high)}';
      if (_rackSpacingIsCenterToCenter) { spaceBetweenDisp = display; }
      else { centerToCenterDisp = display; }
    }
    final bool cardGlowGreen =
        highlight || (_activeController == runC2C && !_spacingInteracted) ||
        _spacingErrorGlow;
    final bool spacingIsActiveInput =
        (_activeController == runC2C && _spacingInteracted);

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(150),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          // Border is green ONLY when waiting for user to click a row (Next Step)
          color: cardGlowGreen
              ? kGreen
              : (isMixedWarning ? kRed : const Color(0xFFC0C0C0)),
          width: (cardGlowGreen || isMixedWarning) ? 2.0 : 1.2,
        ),
      ),
      child: Column(
        children: [
          _dualSpacingRow(
            label: 'Space Between',
            value: spaceBetweenDisp,
            isActive: _spacingInteracted && !_rackSpacingIsCenterToCenter,
            // Individual button glows green ONLY when it is actively being edited
            isGlow: (spacingIsActiveInput && !_rackSpacingIsCenterToCenter),
            onTap: () {
              setState(() {
                _spacingInteracted =
                    true; // Turn off card border, turn on button border
                if (_rackSpacingIsCenterToCenter) {
                  _rackSpacingIsCenterToCenter = false;
                  runC2C.clear();
                  rack.setSpacing(0);
                  _sendPipeProgressionOffsetsToRackState();
                }
                _showKeypad(runC2C);
              });
            },
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text(
              "— OR —",
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.0,
              ),
            ),
          ),
          _dualSpacingRow(
            label: 'Center to Center',
            value: centerToCenterDisp,
            isActive: _spacingInteracted && _rackSpacingIsCenterToCenter,
            // Individual row button glows green ONLY when it is actively being edited
            isGlow: (spacingIsActiveInput && _rackSpacingIsCenterToCenter),
            onTap: () {
              setState(() {
                _spacingInteracted =
                    true; // Turn off card border, turn on button border
                if (!_rackSpacingIsCenterToCenter) {
                  _acceptedMixedSpacing = null;
                  _rackSpacingIsCenterToCenter = true;
                  runC2C.clear();
                  rack.setSpacing(0);
                  _sendPipeProgressionOffsetsToRackState();
                }
                _showKeypad(runC2C);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _dualSpacingRow({
    required String label,
    required String value,
    required bool isActive,
    required bool isGlow,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? kBlack : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            // Row border is green ONLY when actively editing that specific row
            color: isGlow ? kGreen : Colors.white38,
            width: isGlow ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRackWidthResult() {
    final widthNeeded = _rackWidthNeeded();

    final suggestedStrut = RackState.suggestedStrutLength(widthNeeded);

    // Auto-calculate suggested strut ONLY if it hasn't been manually edited and isn't currently being edited
    if (!_strutLengthManuallyEdited &&
        widthNeeded > 0 &&
        _activeController != strutLengthCtl) {
      strutLengthCtl.text =
          RackState.inchFmt(suggestedStrut).replaceAll('"', '');
    }

    Widget row(String label, String value,
        {VoidCallback? onTap, bool highlight = false, bool isGlow = false}) {
      final bool isInteractive = onTap != null;

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(
            10, 6, 6, 6), // Nudged right side padding to 6px
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(180),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isGlow ? kGreen : const Color(0xFFC8C8C8),
            width: isGlow || isInteractive ? 1.8 : 1.2,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFFE0E0E0),
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            GestureDetector(
              onTap: onTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: highlight
                        ? const [Color(0xFF8A1010), Color(0xFFD12A2A)]
                        : const [Color(0xFF5A5A5F), Color(0xFF2C3030)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isGlow || isInteractive
                        ? kGreen
                        : const Color(0xFFD0D0D0),
                    width: isGlow || isInteractive ? 1.8 : 1.1,
                  ),
                ),
                child: Text(
                  value,
                  style: const TextStyle(
                    color: kLight,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        row(
          'Edge to Edge Distance of Pipes',
          RackState.inchFmt(widthNeeded),
          highlight: true,
        ),
        if (widthNeeded > 0) ...[
          const SizedBox(height: 6),
          row(
            'Suggested Strut Length',
            strutLengthCtl.text.isEmpty ? '0"' : strutLengthCtl.text,
            onTap: () => _showKeypad(strutLengthCtl),
            isGlow: _activeController == strutLengthCtl,
          ),
        ],
      ],
    );
  }

  void _onRackStateChanged() {
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _updateTextControllers();
          setState(() {});
        }
      });
    }
  }

  Widget _rackSizeButtonFixed(String size) {
    if (_rackPipeSizes.isEmpty ||
        _selectedRackPipe < 0 ||
        _selectedRackPipe >= _rackPipeSizes.length) {
      return const SizedBox.shrink();
    }
    final bool active = _rackPipeSizes[_selectedRackPipe] == size;

    return SizedBox(
      width: 61,
      height: 36,
      child: _BeveledButton(
        active: active,
        onTap: () {
          setState(() {
            if (_selectedRackPipe >= 0 &&
                _selectedRackPipe < _rackPipeSizes.length) {
              if (size != _rackPipeSizes[_selectedRackPipe] && !_isMixedSizes) {
                final spacing = RackState.parseInches(runC2C.text);
                _gapBeforeMixedSizes = _rackSpacingIsCenterToCenter
                    ? spacing - _rackPipeOd(_rackPipeSizes.first) : spacing;
              }
              _rackPipeSizes[_selectedRackPipe] = size;
            }
          });

          _sendPipeProgressionOffsetsToRackState();
          _clearRackBenderIfPipeChanged();
        },
        child: Text(
          size,
          style: const TextStyle(
            color: kLight,
            fontSize: 11, // ⬅️ smaller text
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  void _updateTextControllers() {
    final formattedRun = RackState.inchFmt(rack.c2cSpacing);
    if (_activeController != runC2C && runC2C.text != formattedRun) {
      runC2C.text = formattedRun;
    }

    final formattedBox = RackState.inchFmt(rack.boxSpacingDisplayValue);
    if (_activeController != boxC2C && boxC2C.text != formattedBox) {
      boxC2C.text = formattedBox;
    }

    final formattedStub = RackState.inchFmt(rack.stubLength);
    if (_activeController != stubCtl && stubCtl.text != formattedStub) {
      stubCtl.text = formattedStub;
    }

    final formattedLeg = RackState.inchFmt(rack.legLength);
    if (_activeController != legCtl && legCtl.text != formattedLeg) {
      legCtl.setInches(rack.legLength);
    }
  }

  Widget _buildDefaultPipeSizeStrip() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _defaultPipeSizeButton('1/2"'),
          const SizedBox(width: 2),
          _defaultPipeSizeButton('3/4"'),
          const SizedBox(width: 2),
          _defaultPipeSizeButton('1"'),
          const SizedBox(width: 2),
          _defaultPipeSizeButton('1 1/4"'),
          const SizedBox(width: 2),
          _defaultPipeSizeButton('1 1/2"'),
          const SizedBox(width: 2),
          _defaultPipeSizeButton('2"'),
        ],
      ),
    );
  }

  Widget _defaultPipeSizeButton(String size) {
    final bool active = _rackDefaultPipeSize == size;

    return SizedBox(
      width: 58,
      height: 36,
      child: _BeveledButton(
        active: active,
        onTap: () {
          setState(() {
            _rackDefaultPipeSize = size;

            for (int i = 0; i < _rackPipeSizes.length; i++) {
              _rackPipeSizes[i] = size;
            }
          });
        },
        child: Text(
          size,
          style: const TextStyle(
            color: kLight,
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Future<void> _chooseNewOffset() async {
    final rolling = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('Offset Type', style: TextStyle(color: kLight)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BeveledButton(
              redOutline: true,
              onTap: () => Navigator.pop(dialogContext, false),
              child: const Text('Standard Offset', style: TextStyle(color: kLight)),
            ),
            const SizedBox(height: 12),
            _BeveledButton(
              redOutline: true,
              onTap: () => Navigator.pop(dialogContext, true),
              child: const Text('Rolling Offset', style: TextStyle(color: kLight)),
            ),
          ],
        ),
        actions: [TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancel', style: TextStyle(color: kLight)),
        )],
      ),
    );
    if (!mounted || rolling == null) return;
    _beginNewBendResult();
    for (final controller in [offsetDistanceCtl, offsetHeightCtl,
      offsetOverallCtl, offsetAngleCtl, rollingDistanceCtl, rollingVerticalCtl,
      rollingHorizontalCtl, rollingOverallCtl, rollingAngleCtl]) {
      controller.clear();
    }
    rack.setOffsetInputs(distanceToObstruction: 0, offsetHeightValue: 0,
        overallLengthValue: 0, bendAngleValue: 0);
    rack.setRollingOffsetInputs(distanceToObstruction: 0, verticalOffset: 0,
        horizontalOffset: 0, overallLengthValue: 0, bendAngleValue: 0);
    rack.startOffsetUp();
    if (rolling) rack.startRollingOffset();
    rack.setFullStick(false);
    setState(() {
      _showRackSetupStart = false;
      _isOffsetMode = true;
      _isParallel90sMode = false;
      _isKick90sMode = false;
      _showOffsetInputs = true;
      _offsetMeasurementsExpanded = true;
      _showOffsetBendingMethod = false;
      _showOffsetGeometryResults = false;
      _showRackResults = false;
      _viewingLatestResult = false;
      _activeController = rolling ? rollingDistanceCtl : offsetDistanceCtl;
      _isKeypadVisible = false;
      _clearOnNextInput = true;
    });
    if (_scrollCtl.hasClients) _scrollCtl.jumpTo(0);
  }

  void _onOffsetInputSubmitted() {
    setState(() {
      final int? newCount = int.tryParse(rackPipeCountCtl.text);
      if (newCount != null) {
        _rackPipeCount = newCount;
      }
    });

    _sendPipeProgressionOffsetsToRackState();

    rack.setOffsetInputs(
      distanceToObstruction: RackState.parseInches(offsetDistanceCtl.text),
      offsetHeightValue: RackState.parseInches(offsetHeightCtl.text),
      overallLengthValue: RackState.parseInches(offsetOverallCtl.text),
      bendAngleValue: RackState.parseInches(offsetAngleCtl.text),
    );
  }

  void _onRollingInputSubmitted() {
    setState(() {
      final int? newCount = int.tryParse(rackPipeCountCtl.text);
      if (newCount != null) {
        _rackPipeCount = newCount;
      }
    });

    _sendPipeProgressionOffsetsToRackState();

    rack.setRollingOffsetInputs(
      distanceToObstruction: RackState.parseInches(rollingDistanceCtl.text),
      verticalOffset: RackState.parseInches(rollingVerticalCtl.text),
      horizontalOffset: RackState.parseInches(rollingHorizontalCtl.text),
      overallLengthValue: RackState.parseInches(rollingOverallCtl.text),
      bendAngleValue: RackState.parseInches(rollingAngleCtl.text),
    );
  }

  List<TextEditingController> get _pendingOffsetMeasurements {
    final rolling = rack.isRollingMode;
    final distance = rolling ? rollingDistanceCtl : offsetDistanceCtl;
    final height = rolling ? rollingVerticalCtl : offsetHeightCtl;
    final angle = rolling ? rollingAngleCtl : offsetAngleCtl;
    final overall = rolling ? rollingOverallCtl : offsetOverallCtl;
    bool valid(TextEditingController field, {bool positive = false}) {
      if (field.text.trim().isEmpty) return false;
      final value = RackState.parseInches(field.text);
      return value.isFinite && (positive ? value > 0 : value >= 0);
    }
    return [
      if (!valid(distance)) distance,
      if (!valid(height, positive: !rolling)) height,
      if (rolling && !valid(rollingHorizontalCtl)) rollingHorizontalCtl,
      if (rolling && valid(height) && valid(rollingHorizontalCtl) &&
          RackState.parseInches(height.text) == 0 &&
          RackState.parseInches(rollingHorizontalCtl.text) == 0) height,
      if (!valid(angle, positive: true) || RackState.parseInches(angle.text) >= 90) angle,
      if (!rack.isFullStick && !valid(overall, positive: true)) overall,
    ];
  }

  void _revealOffsetContinue() {
    _hideKeypad();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final button = _offsetContinueKey.currentContext;
      if (button != null && button.mounted) {
        Scrollable.ensureVisible(button,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      }
    });
  }

  void _setOffsetFullStick(bool value) {
    if (_isKeypadVisible) _saveStateFromActiveController();
    rack.setFullStick(value);
    if (_pendingOffsetMeasurements.isEmpty) _revealOffsetContinue();
  }

  void _onRunSpacingSubmitted(String value) {
    if (value.trim().isEmpty) return;
    final double spacingValue = RackState.parseInches(value);
    rack.setSpacing(spacingValue);
  }

  void _onBoxSpacingSubmitted(String value) {
    if (value.trim().isEmpty) return;
    final double spacingValue = RackState.parseInches(value);
    rack.setBoxSpacing(spacingValue);
  }

  void _onStubSubmitted(String value) {
    if (value.trim().isEmpty) return;
    final double parsedValue = RackState.parseInches(value);
    rack.setStubLength(parsedValue);
  }

  void _onLegSubmitted(String value) {
    if (value.trim().isEmpty) return;
    final double parsedValue = RackState.parseInches(value);
    rack.setLegLength(parsedValue);
  }

  void _select(int i) {
    if (widget.savedResult != null) {
      final index = _currentSet * 3 + i;
      if (index < rack.allConduits.length) setState(() => rack.select(index));
      return;
    }
    final trueIndex = (_currentSet * 3) + i;

    if (trueIndex < 0 || trueIndex >= _rackPipeCount) {
      return;
    }

    setState(() {
      _selectedRackPipe = trueIndex;
    });

    rack.select(trueIndex);
    _clearRackBenderIfPipeChanged();
  }

  void _saveStateFromActiveController() {
    if (_activeController == null) return;
    if (_editingFloorHeight) {
      if (_floorHeightInput.hasEdited) {
        if (_editingPanelFloorHeight) {
          final height = _floorHeightInput.height;
          if (height == null || _panelDrop(_panelBackOf90, height) != null) {
            _boxPanelEntryHeight = height;
          } else {
            _showRack90Warning(_panelHeightWarning);
          }
        } else {
          rack.setFloorReference(_floorHeightInput.height,
              fromBox: _editingBoxFloorHeight, strutToTop: rack.floorStrutToTop);
        }
      }
      return;
    }
    final controller = _activeController!;
    final String value = controller.text.trim();

    if (controller == firstSupportFromBoxCtl || controller == firstSupportPosCtl) {
      final inches = value.isEmpty && controller == firstSupportFromBoxCtl
          ? 36.0 : RackState.parseInches(value);
      controller.text = RackState.inchFmt(inches);
      return;
    }
    if (value.isEmpty) return;

    final parsed = controller is PreciseInchesController
        ? controller.inches : RackState.parseInches(value);
    final formatted = RackState.inchFmt(parsed);

    if (controller == rackPipeCountCtl) {
      final count = int.tryParse(value) ?? 0;
      _rackPipeCount = count.clamp(1, 24);
      rackPipeCountCtl.text = _rackPipeCount.toString();

      // Update sizes list to match count
      while (_rackPipeSizes.length < _rackPipeCount) {
        _rackPipeSizes.add(_rackDefaultPipeSize);
      }
      if (_rackPipeSizes.length > _rackPipeCount) {
        _rackPipeSizes.removeRange(_rackPipeCount, _rackPipeSizes.length);
      }
      _selectedRackPipe = 0;
    } else if (controller == rackDefaultPipeSizeCtl) {
      _rackDefaultPipeSize = formatted;
      rackDefaultPipeSizeCtl.text = formatted;
      for (int i = 0; i < _rackPipeSizes.length; i++) {
        _rackPipeSizes[i] = formatted;
      }
    } else if (controller == runC2C) {
      runC2C.text = formatted;
      rack.setSpacing(parsed);
      _sendPipeProgressionOffsetsToRackState();
      _showRackSetupOutput =
          _rackPipeCount > 0 && runC2C.text.trim().isNotEmpty;
      setState(() => _showSpacingError = true);
    } else if (controller == stubCtl) {
      stubCtl.text = formatted;
      rack.setStubLength(parsed);
    } else if (controller == legCtl) {
      legCtl.setInches(parsed);
      rack.setLegLength(parsed);
    } else if (controller == kickStubCtl) {
      _maximizedKickStub = null;
      kickStubCtl.setInches(parsed);
      _applyKickRackInputsToState();
    } else if (controller == kickLegCtl) {
      kickLegCtl.text = formatted;
      _applyKickRackInputsToState();
    } else if (controller == kickHeightCtl) {
      kickHeightCtl.text = formatted;
      _applyKickRackInputsToState();
    } else if (controller == kickMatchBendCtl) {
      kickMatchBendCtl.text = formatted;
      _applyKickRackInputsToState();
    } else if (controller == kickAngleCtl) {
      final angle = double.tryParse(value.replaceAll('°', '').trim()) ?? 0.0;
      kickAngleCtl.text = '${angle.toStringAsFixed(angle % 1 == 0 ? 0 : 1)}°';
      _applyKickRackInputsToState();
    } else if (controller == takeUpCtl) {
      takeUpCtl.text = formatted;
      _updateSetback();
    } else if (controller == gainCtl) {
      gainCtl.text = formatted;
      _updateSetback();
    } else if (controller == radiusCtl) {
      radiusCtl.text = formatted;
      final r = RackState.parseInches(radiusCtl.text);
      travelCtl.text = RackState.inchFmt(bending_data.calculateTravel90(r));
    } else if (controller == startingPointDistanceCtl) {
      startingPointDistanceCtl.text = formatted;
    } else if (controller == distanceFromBoxCtl) {
      distanceFromBoxCtl.text = formatted;
      rack.setDistanceFromBox(parsed);
    } else if (controller == wallToSupportCtl) {
      wallToSupportCtl.text = formatted;
    } else if (controller == supportPosCtl) {
      supportPosCtl.text = formatted;
      if (_insertSupportAfter != null) {
        _confirmSupportInsert(parsed);
      } else if (_editingSupportIndex != null) {
        _confirmSupportMove(parsed);
      } else {
        // A new support is measured from the last committed support.
        if (!parsed.isFinite || parsed <= 0) return;
        double prevPos =
            rack.supportPositions.isEmpty ? 0.0 : rack.supportPositions.last;
        rack.addPlannedSupport(prevPos + parsed,
            label: rack.supportPositions.isEmpty
                ? (rack.hubStartsAtBox
                    ? 'Vertical (from Box)'
                    : 'Support (from Run Start)')
                : null);
      }
    } else if (controller == strutLengthCtl) {
      strutLengthCtl.text = formatted;
      _strutLengthManuallyEdited = true;
    } else if (controller == straightRunLengthCtl) {
      if (!parsed.isFinite || parsed <= 0) return;
      straightRunLengthCtl.text = formatted;
      if (_editingSegmentId != null) {
        final index = _editingSegmentIndex;
        if (index != null) _confirmStageLayoutChange(rack.runSequence[index].id, newLength: parsed);
        _editingSegmentIndex = null;
      }
      _triggerHubFlash();
    } else if (controller == offsetHeightCtl ||
        controller == offsetAngleCtl ||
        controller == offsetDistanceCtl ||
        controller == offsetOverallCtl) {
      if (controller == offsetAngleCtl) {
        controller.text = value.endsWith('°') ? value : '$value°';
      } else {
        controller.text = formatted;
      }
      _onOffsetInputSubmitted();
    } else if (controller == rollingVerticalCtl ||
        controller == rollingHorizontalCtl ||
        controller == rollingAngleCtl ||
        controller == rollingDistanceCtl ||
        controller == rollingOverallCtl) {
      if (controller == rollingAngleCtl) {
        controller.text = value.endsWith('°') ? value : '$value°';
      } else {
        controller.text = formatted;
      }
      _onRollingInputSubmitted();
    }
  }

  void _showFloorHeightKeypad({required bool fromBox}) {
    final controller = fromBox ? _boxFloorHeightCtl : _strutFloorHeightCtl;
    _showHeightKeypad(controller,
        fromBox ? rack.startingBoxAboveFloor : rack.startingRackAboveFloor);
  }

  void _openRackHeightEntry() {
    if (!_editingStrutFloorHeight) _showFloorHeightKeypad(fromBox: false);
    _keepRackHeightControlsAboveKeypad();
  }

  void _keepRackHeightControlsAboveKeypad() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_editingStrutFloorHeight || !_isRackSetupExpanded ||
          !_scrollCtl.hasClients) return;
      final height = _floorHeightInput.height;
      final target = height != null && height.isFinite && height > 0
          ? _rackSetupContinueKey.currentContext : _rackSetupHeightKey.currentContext;
      final control = target?.findRenderObject() as RenderBox?;
      final keypad = _numericKeypadKey.currentContext?.findRenderObject() as RenderBox?;
      if (control == null || keypad == null) return;
      final overlap = control.localToGlobal(Offset(0, control.size.height)).dy + 8 -
          keypad.localToGlobal(Offset.zero).dy;
      if (overlap > 0) {
        _scrollCtl.jumpTo(math.min(_scrollCtl.offset + overlap,
            _scrollCtl.position.maxScrollExtent));
      }
    });
  }

  void _showHeightKeypad(TextEditingController controller, double? current) {
    if (_activeController != controller) _showKeypad(controller);
    setState(() {
      _floorHeightInput = _FloorHeightInput(current,
          startInFeet: controller == _strutFloorHeightCtl ||
              controller == _boxFloorHeightCtl);
      controller.text = _floorHeightInput.display;
    });
  }

  void _showKeypad(TextEditingController controller, {bool preserveValue = false}) {
    if (_activeController != null && _activeController != controller) {
      _saveStateFromActiveController();
    }

    setState(() {
      _activeController = controller;
      _isKeypadVisible = true;
      _clearOnNextInput = preserveValue;

      if (!preserveValue && (controller == offsetAngleCtl ||
          controller == rollingAngleCtl ||
          controller == kickAngleCtl)) {
        controller.text = '0°';
      } else if (!preserveValue && controller == rackPipeCountCtl) {
        controller.text = '';
      } else if (!preserveValue) {
        controller.text = '0"';
      }

      if (controller == runC2C) {
        _spacingErrorGlow = false;
        setState(() => _showSpacingError = false);
      }

      // Immediate visual feedback: Clear and flag manual mode for these fields
      if (controller == supportPosCtl ||
          controller == nextRackDistanceCtl ||
          controller == strutLengthCtl) {
        controller.text = '0"';
        if (controller == strutLengthCtl) {
          _strutLengthManuallyEdited =
              true; // Stop auto-overwriting immediately
        }
      }

      if (controller == rackPipeCountCtl ||
          controller == rackDefaultPipeSizeCtl ||
          controller == runC2C) {
        _showRackSetupOutput = false;
      }
    });
  }

  void _hideKeypad() {
    setState(() {
      _activeController = null;
      _isKeypadVisible = false;
      _insertSupportAfter = null;
      _finishingMaxKickStub = false;
    });
  }

  void _onKeypadTap(String value) {
    final controller = _activeController;
    if (controller == null) {
      if (value == '✔') _hideKeypad();
      return;
    }
    if (_editingFloorHeight) {
      if (value == '✔') {
        final confirmingRackHeight = _editingStrutFloorHeight &&
            _showRackSetupStart && _isRackSetupExpanded;
        if (confirmingRackHeight) {
          final height = _floorHeightInput.height;
          if (height == null || !height.isFinite || height <= 0) return;
        }
        _saveStateFromActiveController();
        _hideKeypad();
        if (confirmingRackHeight) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final button = _rackSetupContinueKey.currentContext;
            if (button == null || !button.mounted) return;
            Scrollable.ensureVisible(button,
                alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
          });
        }
      } else {
        setState(() {
          _floorHeightInput.press(value);
          controller.text = _floorHeightInput.display;
        });
        if (_editingStrutFloorHeight && _showRackSetupStart && _isRackSetupExpanded) {
          _keepRackHeightControlsAboveKeypad();
        }
      }
      return;
    }
    if (value != '✔' && controller is PreciseInchesController) {
      controller.beginManualEdit();
    }

    if (value == '⌫') {
      setState(() {
        final bool needsInch = (controller == stubCtl ||
            controller == legCtl ||
            controller == runC2C ||
            controller == boxC2C ||
            controller == distanceFromBoxCtl ||
            controller == firstSupportFromBoxCtl ||
            controller == wallToSupportCtl ||
            controller == firstSupportPosCtl ||
            controller == startingPointDistanceCtl ||
            controller == supportPosCtl ||
            controller == nextRackDistanceCtl ||
            controller == strutLengthCtl ||
            controller == offsetHeightCtl ||
            controller == offsetDistanceCtl ||
            controller == offsetOverallCtl ||
            controller == rollingVerticalCtl ||
            controller == rollingHorizontalCtl ||
            controller == rollingDistanceCtl ||
            controller == rollingOverallCtl ||
            controller == kickStubCtl ||
            controller == kickHeightCtl ||
            controller == kickMatchBendCtl ||
            controller == kickLegCtl);

        final bool needsDegree = (controller == offsetAngleCtl ||
            controller == rollingAngleCtl ||
            controller == kickAngleCtl);

        if (controller.text.isNotEmpty) {
          String t = controller.text;
          if (needsInch && t.endsWith('"')) t = t.substring(0, t.length - 1);
          if (needsDegree && t.endsWith('°')) t = t.substring(0, t.length - 1);

          if (t.isNotEmpty) {
            t = t.substring(0, t.length - 1);
            if (needsInch)
              controller.text = '$t"';
            else if (needsDegree)
              controller.text = '$t°';
            else
              controller.text = t;

            if (controller.text == '"' || controller.text == '°') {
              controller.text = (controller.text == '"') ? '0"' : '0°';
            }
          }
        }
      });
      return;
    }

    if (value == '✔' && controller == supportPosCtl) {
      _saveStateFromActiveController();
      _hideKeypad();
      return;
    }

    if (value == '✔' && controller == straightRunLengthCtl &&
        _isAddingStraightSegment && _editingSegmentId == null) {
      _addStraightLength(RackState.parseInches(controller.text));
      return;
    }

    if (value == '✔' && controller == runC2C && _showRackSetupStart && _isRackSetupExpanded) {
      if (_hasRackSpacing) {
        _openRackHeightEntry();
      } else {
        _hideKeypad();
      }
      return;
    }

    if (value == '✔') {
      _saveStateFromActiveController();
      if (_finishingMaxKickStub &&
          (controller == kickLegCtl || controller == kickHeightCtl ||
              controller == kickAngleCtl || controller == kickMatchBendCtl)) {
        _useMaximumKickStub();
        return;
      }

      // Sequential advance for Setup
      if (controller == rackPipeCountCtl) {
        _hideKeypad();
        // REMOVED: _showRackBenderPicker(); (No longer jumps prematurely)
        return;
      }
      // Sequential advance for 90s
      if (controller == stubCtl) {
        _showKeypad(legCtl, preserveValue: rack.parallel90OnWall);
        return;
      }

      if ([offsetDistanceCtl, offsetHeightCtl, offsetAngleCtl, offsetOverallCtl,
          rollingDistanceCtl, rollingVerticalCtl, rollingHorizontalCtl,
          rollingAngleCtl, rollingOverallCtl].contains(controller)) {
        final missing = _pendingOffsetMeasurements;
        if (missing.isEmpty) {
          _revealOffsetContinue();
        } else {
          _showKeypad(missing.first);
        }
        return;
      }

      // Sequential advance for Kick 90s
      if (controller == kickStubCtl) {
        _hideKeypad();
        return;
      }
      if (controller == kickLegCtl) {
        _showKeypad(kickStubCtl);
        return;
      }
      if (controller == kickHeightCtl) {
        if (_kickUsesMatchBendInput) {
          _showKeypad(kickMatchBendCtl);
        } else {
          _showKeypad(kickAngleCtl);
        }
        return;
      }
      if (controller == kickAngleCtl || controller == kickMatchBendCtl) {
        _showKeypad(rack.isFromBox ? kickStubCtl : kickLegCtl);
        return;
      }

      _hideKeypad();
      return;
    }

    setState(() {
      // Logic for Start Point and 90s: automatic inches
      final bool needsInch = (controller == stubCtl ||
          controller == legCtl ||
          controller == runC2C ||
          controller == boxC2C ||
          controller == distanceFromBoxCtl ||
          controller == firstSupportFromBoxCtl ||
          controller == wallToSupportCtl ||
          controller == firstSupportPosCtl ||
          controller == startingPointDistanceCtl ||
          controller == supportPosCtl ||
          controller == nextRackDistanceCtl ||
          controller == strutLengthCtl ||
          controller == offsetHeightCtl ||
          controller == offsetDistanceCtl ||
          controller == offsetOverallCtl ||
          controller == rollingVerticalCtl ||
          controller == rollingHorizontalCtl ||
          controller == rollingDistanceCtl ||
          controller == rollingOverallCtl ||
          controller == kickStubCtl ||
          controller == kickHeightCtl ||
          controller == kickMatchBendCtl ||
          controller == kickLegCtl);

      final bool needsDegree = (controller == offsetAngleCtl ||
          controller == rollingAngleCtl ||
          controller == kickAngleCtl);

      if (controller == runC2C) {
        if (_showRackSetupStart && _isRackSetupExpanded) {
          _spacingInteracted = true;
        }
        _showSpacingError = false;
        _spacingErrorTimer?.cancel();
        _spacingErrorTimer = Timer(const Duration(milliseconds: 1500), () {
          if (mounted) setState(() => _showSpacingError = true);
        });
      }

      // Clear if it's a fresh focus, zero, or flagged
      if (_clearOnNextInput ||
          controller.text == '0"' ||
          controller.text == '0°' ||
          controller.text == '0') {
        if (needsInch)
          controller.text = '"';
        else if (needsDegree)
          controller.text = '°';
        else
          controller.text = '';
        _clearOnNextInput = false;
      }

      String valToAppend = value.replaceAll('°', '').replaceAll('"', '');
      if (value.contains('/')) {
        String currentClean =
            controller.text.replaceAll('"', '').replaceAll('°', '').trim();
        if (currentClean.isNotEmpty && !currentClean.endsWith(' ')) {
          valToAppend = ' ' + valToAppend;
        }
      }

      // Append text while preserving the mark at the end
      if (needsInch) {
        String current = controller.text.replaceAll('"', '');
        String next = current + valToAppend;
        controller.text = '$next"';
      } else if (needsDegree) {
        String current = controller.text.replaceAll('°', '');
        String next = current + valToAppend;
        controller.text = '$next°';
      } else {
        controller.text = controller.text + valToAppend;
      }
    });
  }

  void _triggerHubFlash() {
    setState(() {
      _hubRecentlyUpdated = true;
    });
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() {
          _hubRecentlyUpdated = false;
        });
      }
    });
  }

  void _startKickResultCycle() {
    _kickResultTimer?.cancel();
    _showKickResultAlternative = false;
    _kickResultTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted) {
        setState(() {
          _showKickResultAlternative = !_showKickResultAlternative;
        });
      }
    });
  }

  void _applyKickRackInputsToState() {
    final stub = kickStubCtl.inches;
    final kickHeight = RackState.parseInches(kickHeightCtl.text);
    final leg = RackState.parseInches(kickLegCtl.text);
    final angle = double.tryParse(
          kickAngleCtl.text.replaceAll('°', '').trim(),
        ) ??
        30.0;
    final matchBendDistance = RackState.parseInches(kickMatchBendCtl.text);

    final bender = _selectedRackBender;
    final gain = bender?.gain ?? rack.benderGain;
    final takeup = bender?.deduct ?? rack.benderTakeup;
    final clr = bender?.clr ?? 0.0;
    final pipeOD = _rackPipeOd(_selectedRackPipeSizeDisplay());

    rack.setKick90Inputs(
      stub: stub,
      height: kickHeight,
      leg: leg,
      angle: angle,
      matchBendDistance: matchBendDistance,
      gain: gain,
      takeup: takeup,
      pipeOD: pipeOD,
      clr: clr,
      size: _selectedRackPipeSizeDisplay(),
      method: rack.bendingMethod,
      style: _selectedKickStyle == 'Parallel'
          ? Kick90RackStyle.parallel
          : _selectedKickStyle == 'Forward'
              ? Kick90RackStyle.perpendicular
              : _selectedKickStyle == 'Same Angle'
                  ? Kick90RackStyle.sameAngle
                  : _selectedKickStyle == '90 → Match Bend'
                      ? Kick90RackStyle.sameStart
                      : _selectedKickStyle == 'Same Angle 2'
                          ? Kick90RackStyle.sameAngleSamePlane
                          : _selectedKickStyle == '90 → Match Bend 2'
                              ? Kick90RackStyle.sameStartSamePlane
                              : Kick90RackStyle.perpendicular,
    );
  }

  Widget _buildRackKickAnglePreview() {
    if (!_isKick90sMode || _viewingLatestResult) return const SizedBox.shrink();
    if (!rack.canPreviewKickAngles) {
      return const Text('This layout calculates angles from the match-bend distance. '
        'Review that distance to change bend clearance.',
        style: TextStyle(color: Colors.white70, fontSize: 13));
    }
    final snapshot = jsonEncode(rack.captureResult({}).toJson());
    final maximizeStub = _kickMaxStubActive;
    final minimumStub = _selectedRackBender?.deduct ?? rack.benderTakeup;
    final options = rack.previewKickAngles(maximizeStub: maximizeStub,
        fallbackMinimum: minimumStub);
    return KickAnglePreview(
      key: ValueKey('rack-kick-angles:$snapshot:${rack.distanceFromBox}:$maximizeStub'),
      options: options, currentAngle: rack.kickAngle,
      formatLength: RackState.inchFmt,
      scopeLabel: 'Green angles pass the layout checks for every pipe. '
          'Amber angles also pass the layout checks and need a bender clearance check.'
          '${maximizeStub ? ' MAX STUB stays active when you change angles.' : ''}',
      previewText: (option) {
        final candidate = option as RackKickAngleOption;
        final index = rack.selectedPipeIndex;
        final pipe = candidate.pipes[index];
        return '${maximizeStub ? 'MAX STUB: ${RackState.inchFmt(candidate.stubLength)} · longest cut 120\"\n' : ''}'
          'Smallest end-of-90 to start-of-kick gap: ${RackState.inchFmt(candidate.curveGap)}\n'
          'Shortest leg length after kick: ${RackState.inchFmt(candidate.straightAfterKick)}\n'
          'P${index + 1} preview · all ${candidate.pipes.length} pipes will update\n'
          'A · Stub ${RackState.inchFmt(pipe.markA)}\n'
          'B · Kick ${RackState.inchFmt(pipe.markB)}\n'
          'C · Cut ${RackState.inchFmt(pipe.markC)}';
      },
      onApply: (option) {
        // Recheck at Apply, in case any rack input changed since previewing.
        if (jsonEncode(rack.captureResult({}).toJson()) != snapshot) return;
        if (_kickMaxStubActive != maximizeStub) return;
        final candidates = rack.previewKickAngles(maximizeStub: maximizeStub,
            fallbackMinimum: minimumStub)
            .where((o) => o.angle == option.angle && o.enabled);
        if (candidates.isEmpty) return;
        final candidate = candidates.first;
        setState(() {
          kickAngleCtl.text = '${option.angle}°';
          if (maximizeStub) {
            kickStubCtl.setInches(candidate.stubLength);
            _maximizedKickStub = candidate.stubLength;
          }
          _applyKickRackInputsToState();
          _lastResultCommitted = false;
        });
        // Same commit ID replaces this bend; it must not append a second stage.
        _commitVisibleResultIfNeeded();
      },
    );
  }

  double get _kickLongestCutLength {
    if (rack.allConduits.isEmpty) return 0.0;
    double longestLength = 0.0;
    for (final pipe in rack.allConduits) {
      if (pipe.ol.isFinite && pipe.ol > longestLength) {
        longestLength = pipe.ol;
      }
    }
    return longestLength;
  }

  int get _kickLongestPipeNumber {
    if (rack.allConduits.isEmpty) return 0;
    int longestIndex = 0;
    double longestLength = double.negativeInfinity;
    for (int i = 0; i < rack.allConduits.length; i++) {
      final length = rack.allConduits[i].ol;
      if (length.isFinite && length > longestLength) {
        longestLength = length;
        longestIndex = i;
      }
    }
    return longestIndex + 1;
  }

  TextEditingController? get _missingMaxStubInput {
    if (RackState.parseInches(kickHeightCtl.text) <= 0) return kickHeightCtl;
    if (_kickUsesMatchBendInput) {
      if (RackState.parseInches(kickMatchBendCtl.text) <= 0) return kickMatchBendCtl;
    } else {
      final angle = double.tryParse(kickAngleCtl.text.replaceAll('°', '').trim());
      if (angle == null || !angle.isFinite || angle <= 0 || angle >= 90) {
        return kickAngleCtl;
      }
    }
    return RackState.parseInches(kickLegCtl.text) > 0 ? null : kickLegCtl;
  }

  bool get _kickGeometryReady => _missingMaxStubInput == null;

  bool get _kickInputsReadyForLengthCheck =>
      kickStubCtl.inches > 0 && _kickGeometryReady;

  double? get _maximumKickStub {
    if (!_kickGeometryReady) return null;
    return rack.maximumKickStub(
      fallbackMinimum: _selectedRackBender?.deduct ?? rack.benderTakeup);
  }

  void _useMaximumKickStub() {
    if (_missingMaxStubInput case final input?) {
      _finishingMaxKickStub = true;
      _showKeypad(input);
      return;
    }
    _hideKeypad();
    _applyKickRackInputsToState();
    final fittingStub = _maximumKickStub;
    if (fittingStub == null) {
      _showRack90Warning('MAX STUB cannot fit this kick on one stick with the required 90° marking room. '
          'Shorten Leg Length or adjust the kick measurements, then tap MAX STUB again.');
      return;
    }
    // Keep exact precision for calculations; only the field display is rounded.
    setState(() {
      kickStubCtl.setInches(fittingStub);
      _maximizedKickStub = fittingStub;
      _applyKickRackInputsToState();
    });
  }

  void _continueKickMeasurements({bool allowOverlength = false}) {
    _applyKickRackInputsToState();
    _sendPipeProgressionOffsetsToRackState();

    if (!allowOverlength &&
        _kickInputsReadyForLengthCheck &&
        _kickLongestCutLength > 120.001) {
      _hideKeypad();
      FocusScope.of(context).unfocus();
      setState(() {
        _kickMeasurementsExpanded = true;
        _showKickBendingMethodCard = false;
        _kickBendingMethodConfirmed = false;
      });
      return;
    }

    _hideKeypad();
    FocusScope.of(context).unfocus();
    setState(() {
      _kickMeasurementsExpanded = false;
      _showKickBendingMethodCard = true;
      _kickBendingMethodConfirmed = true;
    });
  }

  bool get _kickUsesMatchBendInput {
    return _selectedKickStyle == '90 → Match Bend' ||
        _selectedKickStyle == '90 → Match Bend 2';
  }

  bool get _kickUsesAngleInput {
    return !_kickUsesMatchBendInput;
  }

  String get _boxVerticalSupportLabel =>
      (_boxToStrutTop ?? RackState.parseInches(distanceFromBoxCtl.text)) >
              RunSegment.stockStickLength
          ? 'First Vertical Support (from Box)'
          : 'Vertical Support (from Box)';

  Widget _buildKickDirectionRow() {
    Widget arrowButton({
      required int quarterTurns,
      required bool active,
      required VoidCallback onTap,
    }) {
      return Expanded(
        key: ValueKey('rack-kick-direction-$quarterTurns'),
        child: _BeveledButton(
          active: active,
          onTap: onTap,
          child: RotatedBox(
            quarterTurns: quarterTurns,
            child: const Text(
              '➜',
              style: TextStyle(
                color: kLight,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(180),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFC0C0C0),
          width: 1.2,
        ),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Expanded(
                flex: 2,
                child: Text('KICK DIRECTION',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w800)),
              ),
              SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: Text('TURN DIRECTION',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 5),
          SizedBox(
            height: 40,
            child: Row(
              children: [
                arrowButton(
                  quarterTurns: 3,
                  active: _kickVerticalDirection == 'up',
                  onTap: () => setState(() => _kickVerticalDirection = 'up'),
                ),
                const SizedBox(width: 4),
                arrowButton(
                  quarterTurns: 1,
                  active: _kickVerticalDirection == 'down',
                  onTap: () => setState(() => _kickVerticalDirection = 'down'),
                ),
                const SizedBox(width: 12),
                arrowButton(
                  quarterTurns: 2,
                  active: _kickDirection == 'left',
                  onTap: () => setState(() => _kickDirection = 'left'),
                ),
                const SizedBox(width: 4),
                arrowButton(
                  quarterTurns: 0,
                  active: _kickDirection == 'right',
                  onTap: () => setState(() => _kickDirection = 'right'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  double _kickRunCenterToCenterDisplay() {
    final enteredSpacing = RackState.parseInches(runC2C.text);

    if (_rackSpacingIsCenterToCenter) {
      return enteredSpacing;
    }

    final pipeSize = _selectedRackPipeSizeDisplay();
    final od = _rackPipeOd(pipeSize);

    return enteredSpacing + od;
  }

  double _kickBoxCenterToCenterDisplay() {
    final runCenterToCenter = _kickRunCenterToCenterDisplay();

    if (_selectedKickStyle == 'Parallel') {
      return runCenterToCenter * bending_data.calculateCosecant(rack.kickAngle);
    }

    return runCenterToCenter;
  }

  Widget _buildKickTypeCard() {
    Widget typeButton(String label, {String? value}) {
      final String buttonValue = value ?? label;
      final bool active = _selectedKickType == buttonValue;

      return Expanded(
        child: _BeveledButton(
          active: active,
          onTap: () {
            setState(() {
              _selectedKickType = buttonValue;
              _selectedKickStyle = buttonValue;

              if (buttonValue == 'Parallel') {
                rack.setKick90RackStyle(Kick90RackStyle.parallel);
              } else if (buttonValue == 'Forward') {
                rack.setKick90RackStyle(Kick90RackStyle.perpendicular);
              } else if (buttonValue == 'Same Angle') {
                rack.setKick90RackStyle(Kick90RackStyle.sameAngle);
              } else if (buttonValue == '90 → Match Bend') {
                rack.setKick90RackStyle(Kick90RackStyle.sameStart);
              } else if (buttonValue == 'Same Angle 2') {
                rack.setKick90RackStyle(Kick90RackStyle.sameAngleSamePlane);
              } else if (buttonValue == '90 → Match Bend 2') {
                rack.setKick90RackStyle(Kick90RackStyle.sameStartSamePlane);
              } else {
                rack.setKick90RackStyle(Kick90RackStyle.perpendicular);
              }
            });
          },
          child: label == '90 → Match Bend'
              ? const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('90', style: TextStyle(color: kLight, fontSize: 14, fontWeight: FontWeight.w800)),
                    SizedBox(width: 6),
                    Text('➜', style: TextStyle(color: kLight, fontSize: 20, fontWeight: FontWeight.w900)),
                    SizedBox(width: 6),
                    Text('Match Bend', style: TextStyle(color: kLight, fontSize: 14, fontWeight: FontWeight.w800)),
                  ]),
                )
              : Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: kLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFC0C0C0),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          if (_showKickTypeCard) ...[
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'CHANGE PLANE',
                style: TextStyle(
                  color: Color(0xFFE0E0E0),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                typeButton('Parallel'),
                const SizedBox(width: 8),
                typeButton('Forward'),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                typeButton('Same Angle'),
                const SizedBox(width: 8),
                typeButton('90 → Match Bend', value: '90 → Match Bend'),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Container(
                height: 1,
                width: double.infinity,
                color: Colors.white38,
              ),
            ),
            const SizedBox(height: 8),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'SAME PLANE',
                style: TextStyle(
                  color: Color(0xFFE0E0E0),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                typeButton('Same Angle 2'),
                const SizedBox(width: 8),
                typeButton('90 → Match Bend', value: '90 → Match Bend 2'),
              ],
            ),
            const SizedBox(height: 8),
            _BeveledButton(
              active: false,
              redOutline: true,
              subtle: true,
              onTap: () {
                setState(() {
                  _kickTypeConfirmed = true;
                  _showKickTypeCard = false;
                  _kickMeasurementsExpanded = true;
                });
              },
              child: const Text(
                'Continue',
                style: TextStyle(
                  color: kLight,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  bending_data.BendingMethod get _offsetShoeMethod =>
      bending_data.mechanicalElectricBenderBrands.contains(_selectedRackBenderBrand)
          ? bending_data.BendingMethod.hook
          : bending_data.BendingMethod.notch;

  Widget _buildUniversalBendingMethodCard() {
    final shoeMethod = _offsetShoeMethod;
    final isMachineBender = shoeMethod == bending_data.BendingMethod.hook;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC0C0C0), width: 1.5),
      ),
      child: Column(
        children: [
          Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: const Center(
              child: Text(
                'BENDING METHOD',
                style: TextStyle(
                  color: kLight,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (!isMachineBender) ...[
              Expanded(
                child: _BeveledButton(
                  active: rack.isArrowMethod,
                  onTap: () {
                    setState(() {
                      rack.setBendingMethod(
                          bending_data.BendingMethod.centerline,
                          arrow: true);
                    });
                  },
                  child: const Text('ARROW',
                      style: TextStyle(
                          color: kLight,
                          fontSize: 13,
                          fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 4),
              ],
              Expanded(
                child: _BeveledButton(
                  active: !rack.isArrowMethod &&
                      rack.bendingMethod == shoeMethod,
                  onTap: () {
                    setState(() {
                      _kickMarkMethod = shoeMethod;
                      rack.setBendingMethod(shoeMethod, arrow: false);
                    });
                  },
                  child: Text(shoeMethod == bending_data.BendingMethod.hook
                      ? 'HOOK' : 'NOTCH',
                      style: const TextStyle(
                          color: kLight,
                          fontSize: 13,
                          fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _BeveledButton(
                  active: !rack.isArrowMethod &&
                      rack.bendingMethod ==
                          bending_data.BendingMethod.centerline,
                  onTap: () {
                    setState(() {
                      _kickMarkMethod = bending_data.BendingMethod.centerline;
                      rack.setBendingMethod(
                          bending_data.BendingMethod.centerline,
                          arrow: false);
                    });
                  },
                  child: Text(isMachineBender ? 'CENTERLINE' : '℄ LINE',
                      style: const TextStyle(
                          color: kLight,
                          fontSize: 13,
                          fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!rack.isArrowMethod) ...[
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Orientation:',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                _BeveledButton(
                  width: 90,
                  height: 34,
                  active: !rack.isBenderDirectionReversed,
                  onTap: () => setState(() => rack
                      .setBendingMethod(rack.bendingMethod, reverse: false)),
                  child: const Text('FORWARD',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 4),
                _BeveledButton(
                  width: 90,
                  height: 34,
                  active: rack.isBenderDirectionReversed,
                  onTap: () => setState(() =>
                      rack.setBendingMethod(rack.bendingMethod, reverse: true)),
                  child: const Text('REVERSE',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: Colors.white10, borderRadius: BorderRadius.circular(8)),
            child: Text(
              _getBendingMethodExplanation(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 13, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKickBendingMethodCard() {
    final bool isMachineBender = bending_data.mechanicalElectricBenderBrands
        .contains(_selectedRackBenderBrand);
    final stubInstruction = isMachineBender
        ? 'For the 90° stub, align Mark A with the front edge of the hook. '
            'The hook serves as the take-up reference in place of a hand-bender arrow.'
        : 'For the 90° stub, align Mark A with the bender arrow.';
    final kickInstruction =
        rack.bendingMethod == bending_data.BendingMethod.centerline
            ? 'For the kick, align Mark B with the center-of-bend line on the shoe for the selected angle.'
            : isMachineBender
                ? 'For the kick, align Mark B with the front edge of the hook. '
                    'The app adjusts Mark B for the center of bend automatically.'
                : 'For the kick, align Mark B with the 45° notch. '
                    'The app adjusts the kick mark automatically.';

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC0C0C0), width: 1.5),
      ),
      child: Column(
        children: [
          const Text(
            'BENDING METHOD',
            style: TextStyle(
                color: kLight, fontSize: 14, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _BeveledButton(
                  active: rack.bendingMethod ==
                      (isMachineBender
                          ? bending_data.BendingMethod.hook
                          : bending_data.BendingMethod.notch),
                  onTap: () {
                    setState(() {
                      rack.setBendingMethod(
                          isMachineBender
                              ? bending_data.BendingMethod.hook
                              : bending_data.BendingMethod.notch,
                          arrow: false);
                    });
                  },
                  child: Text(isMachineBender ? 'USE HOOK' : 'USE NOTCH',
                      style: const TextStyle(
                          color: kLight,
                          fontSize: 14,
                          fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BeveledButton(
                  active: rack.bendingMethod ==
                      bending_data.BendingMethod.centerline,
                  onTap: () {
                    setState(() {
                      rack.setBendingMethod(
                          bending_data.BendingMethod.centerline,
                          arrow: false);
                    });
                  },
                  child: const Text('USE CENTERLINE',
                      style: TextStyle(
                          color: kLight,
                          fontSize: 14,
                          fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: Colors.white10, borderRadius: BorderRadius.circular(8)),
            child: Text(
              '$stubInstruction\n\n$kickInstruction\n\nMark C is the cut length.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 13, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  String _getBendingMethodExplanation() {
    if (rack.isArrowMethod) {
      return "Standard Hand Bending: Place the bender's ARROW on your marks.";
    }
    switch (rack.bendingMethod) {
      case bending_data.BendingMethod.notch:
        return "Notch Method: Use the 45° notch or teardrop for all marks. The app adjusts measurements automatically.";
      case bending_data.BendingMethod.hook:
        return 'Align the front edge of the hook with each mark. '
            'The app adjusts the marks for the center of bend automatically.';
      case bending_data.BendingMethod.centerline:
        return "Center-of-Bend: Align the center of the bender shoe with your calculated marks.";
    }
  }

  Widget _buildOffsetGeometryResultsCard() {
    final double offsetVal = rack.calcMode == RackCalcMode.rollingOffset
        ? math.sqrt(
            math.pow(rack.offsetHeight, 2) + math.pow(rack.offsetHorizontal, 2))
        : rack.offsetHeight;
    final double angle = rack.bendAngle;

    // PULL DATA FROM THE ACTUAL SELECTED BENDER/CONDUIT DATA in RackState
    final pipe = rack.current;
    final double clr = pipe.benderCLR ?? rack.kickCLR;
    final double pipeOD = pipe.pipeOD ?? rack.kickPipeOD;
    final double takeUp = pipe.benderTakeup ?? rack.benderTakeup;

    final double shrink = offsetVal * math.tan((angle * math.pi / 180.0) / 2.0);

    double radAdj = 0.0;
    double refAdj = 0.0;
    String refLabel = 'Reference Adjustment';

    if (!rack.isArrowMethod && clr > 0) {
      radAdj =
          bending_data.calculateRadiusAdjustment(clr: clr, angleDeg: angle);
      if (rack.bendingMethod == bending_data.BendingMethod.notch) {
        refAdj =
            bending_data.calculate45NotchCorrection(clr: clr, angleDeg: angle);
        refLabel = 'Notch Adjustment';
      } else if (rack.bendingMethod == bending_data.BendingMethod.hook) {
        refAdj = bending_data.calculateFrontHookAdjustment(
            deduct: takeUp, clr: clr, pipeOD: pipeOD, angleDeg: angle);
        refLabel = 'Front Hook Adjustment';
      }
    }

    final double travel = offsetVal / math.sin(angle * math.pi / 180.0);

    final maxMarkA = rack.allConduits.map((pipe) => pipe.markA).reduce(math.max);
    final isOverLength =
        rack.allConduits.any((pipe) => pipe.markA > pipe.ol - 0.5);

    Widget resRow(String label, String value, {bool isRed = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label,
                style: const TextStyle(
                    color: Color(0xFFE0E0E0),
                    fontSize: 16,
                    fontWeight: FontWeight.w700))),
            const SizedBox(width: 8),
            Container(
              width: 200,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isRed
                      ? [const Color(0xFF8A1010), const Color(0xFFD12A2A)]
                      : [const Color(0xFF5A5A5F), const Color(0xFF2C3030)],
                ),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: isRed ? kRed : const Color(0xFFD0D0D0), width: 1.2),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(180),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isOverLength ? kRed : const Color(0xFFC0C0C0), width: 1.5),
      ),
      child: Column(
        children: [
          const Text('OFFSET GEOMETRY',
              style: TextStyle(
                  color: kLight, fontSize: 13, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          if (isOverLength) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                  color: kRed.withAlpha(40),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: kRed)),
              child: const Text(
                '⚠️ IMPOSSIBLE BEND\nMark A exceeds pipe length!',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: kRed, fontWeight: FontWeight.w900, fontSize: 13),
              ),
            ),
          ],
          resRow('Shrink', RackState.inchFmt(shrink)),
          resRow('Distance Between Bends', RackState.inchFmt(travel)),
          resRow('Mark A (Furthest Pipe)', RackState.inchFmt(maxMarkA),
              isRed: isOverLength),
          resRow('Radius Adjustment',
              rack.isArrowMethod ? '—' : RackState.inchFmt(radAdj)),
          resRow(
              refLabel,
              (rack.isArrowMethod ||
                      rack.bendingMethod ==
                          bending_data.BendingMethod.centerline)
                  ? '—'
                  : RackState.inchFmt(refAdj)),
        ],
      ),
    );
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFC0C0C0), width: 1.4),
        ),
        title: const Text(
          'Rack Builder Help',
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
                  'Build complex parallel conduit runs with precise alignment.',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 16),
                Text(
                  'Workflow:',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 19),
                ),
                SizedBox(height: 4),
                Text(
                  'Start by entering the measurements for your first pipe (the inside of the turn). The app automatically adjusts stubs, legs, and kick heights for subsequent pipes to maintain perfectly parallel spacing.',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 16),
                Text(
                  'For a Kick 90, align Mark A with the arrow for the 90. '
                  'Choose the reference below to line up Mark B for the kick.',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 8),
                Text(
                  'Use Notch:',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 19),
                ),
                SizedBox(height: 4),
                Text(
                  'Standard for hand benders. Translates center-of-bend measurements to the 45° notch / teardrop.',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 16),
                Text(
                  'Use Hook:',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 19),
                ),
                SizedBox(height: 4),
                Text(
                  'Standard for machine benders. Translates center-of-bend measurements to the front edge of the hook.',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 16),
                Text(
                  'Use Centerline:',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 19),
                ),
                SizedBox(height: 4),
                Text(
                  'Choose this if you have marked your own center-of-bend lines on the shoe.',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 17, height: 1.4),
                ),
              ],
            ),
          ),
        ),
        actions: [HelpVideoActions(screen: 'Rack Builder', onClose: () => Navigator.pop(context))],
      ),
    );
  }

  void _toggleParallel90sMode() {
    setState(() {
      _isParallel90sMode = !_isParallel90sMode;
      if (_isParallel90sMode) {
        _beginNewBendResult();
        final hasKick90Data = widget.initialMarkA != null &&
            widget.initialMarkB != null &&
            widget.initialCut != null;

        if (!hasKick90Data) {
          rack.resetParallel90sState();
        }

        _activeController = hasKick90Data ? null : stubCtl;
        _isKeypadVisible = false;
      } else {
        _hideKeypad();
      }
    });
  }

  Widget _buildBottomButtons() {
    const spacing = 4.0;

    if (_isOffsetMode) {
      return Row(
        key: const ValueKey('rack-offset-directions'),
        children: [
          // LEFT
          Expanded(
            child: _BeveledButton(
              active: rack.offsetDirectionSign == -1,
              onTap: () {
                rack.setOffsetDirection(-1);
                setState(() => _rollingNeedsDirection = false);
              },
              child: const RotatedBox(
                quarterTurns: 2,
                child: Text("➜",
                    style: TextStyle(
                        color: kLight,
                        fontSize: 24,
                        fontWeight: FontWeight.w900)),
              ),
            ),
          ),
          const SizedBox(width: spacing),

          if (!rack.isRollingMode) ...[
          // UP
          Expanded(
            child: _BeveledButton(
              active: rack.offsetDirectionSign == 0,
              onTap: () {
                rack.setOffsetDirection(0);
                setState(() => _rollingNeedsDirection = false);
              },
              child: const RotatedBox(
                quarterTurns: -1,
                child: Text("➜",
                    style: TextStyle(
                        color: kLight,
                        fontSize: 24,
                        fontWeight: FontWeight.w900)),
              ),
            ),
          ),
          const SizedBox(width: spacing),

          // DOWN
          Expanded(
            child: _BeveledButton(
              active: rack.offsetDirectionSign == 2,
              onTap: () {
                rack.setOffsetDirection(2);
                setState(() => _rollingNeedsDirection = false);
              },
              child: const RotatedBox(
                quarterTurns: 1,
                child: Text("➜",
                    style: TextStyle(
                        color: kLight,
                        fontSize: 24,
                        fontWeight: FontWeight.w900)),
              ),
            ),
          ),
          const SizedBox(width: spacing),

          ],
          // RIGHT
          Expanded(
            child: _BeveledButton(
              active: rack.offsetDirectionSign == 1,
              onTap: () {
                rack.setOffsetDirection(1);
                setState(() => _rollingNeedsDirection = false);
              },
              child: const Text("➜",
                  style: TextStyle(
                      color: kLight,
                      fontSize: 24,
                      fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      );
    }

    if (_isNextRackMode) {
      return Row(
        children: [
          Expanded(
            child: _BeveledButton(
              onTap: _toggleParallel90sMode,
              child: Text(
                _isParallel90sMode ? "Back" : "90s",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (!_isParallel90sMode) ...[
            const SizedBox(width: spacing),
            Expanded(
              child: _BeveledButton(
                onTap: _chooseNewOffset,
                child: const Text(
                  "Offsets",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: spacing),
            Expanded(
              child: _BeveledButton(
                onTap: () {},
                child: const Text(
                  "Saddles",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: spacing),
            Expanded(
              child: _BeveledButton(
                onTap: () {
                  setState(() {
                    _showRackSetupStart = false;

                    _isKick90sMode = true;
                    _beginNewBendResult();
                    _isParallel90sMode = false;
                    _isOffsetMode = false;
                    _isNextRackMode = false;

                    _showRackResults = false;

                    _activeController = kickHeightCtl;
                    _isKeypadVisible = false;
                    _clearOnNextInput = true;
                    _showKickMeasurements = true;
                    _showKickTypeSelector = false;
                    _kickMeasurementsExpanded = true;
                  });

                  rack.setCalcMode(RackCalcMode.kick90);
                  rack.setKick90RackStyle(Kick90RackStyle.perpendicular);
                },
                child: const Text(
                  "Kicks",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: _BeveledButton(
            onTap: () {
              setState(() {
                _isNextRackMode = true;
              });
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                RotatedBox(
                  quarterTurns: 2,
                  child: Text(
                    "➜",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  "Next Rack",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: spacing),
        Expanded(
          child: _BeveledButton(
            onTap: () {},
            child: const Text(
              "Optimize",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _returnToBenderScreen() {
    _hideKeypad();

    setState(() {
      _isOffsetMode = false;
      _isParallel90sMode = false;
      _isNextRackMode = false;
      _isKick90sMode = false;

      _showKickMeasurements = true;
      _showKickTypeSelector = false;

      _showRackSetupStart = true;
      _isRackSetupExpanded = false;
      _isRackBenderExpanded = true;
      _isRackBendTypeExpanded = false;
    });
  }

  void _goToChooseNextBend() {
    _boxPanelEntryHeight = null;
    _panelBackOf90 = null;
    _panelCutResult = null;
    _panelFloorHeightCtl.clear();
    _kickHandoffActive = false;
    _reviewingStartingPoint = false;
    _hideKeypad();
    FocusScope.of(context).unfocus();

    rack.setIsFromBox(
        false); // Move out of transition mode for subsequent bends

    setState(() {
      _viewingLatestResult = false;
      _isProjectHubVisible = false; // Hide Hub to show the menu
      _isAddingStraightSegment = false;
      _showRackSetupStart = true;
      _choosingNextBend = true;
      _reviewingStartingPoint = false;
      _showKickTypeCard = true;
      _kickTypeConfirmed = false;
      _showKickBendingMethodCard = false;
      _rackNextBendMode = true;
      _straightSticksCount = 1;

      // Expand the Bend Type section for the next stage
      _isRackSetupExpanded = false;
      _isRackBenderExpanded = false;
      _isRackBendTypeExpanded = true;

      _isKick90sMode = false;
      _showKickMeasurements = true;
      _showKickTypeSelector = false;

      _isParallel90sMode = false;
      _parallel90ShowResults = false;
      _showParallel90Measurements = true;

      _isOffsetMode = false;
      _showOffsetInputs = true;
      _showRackResults = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_choosingNextBend) return;
      final nextBendContext = _nextBendKey.currentContext;
      if (nextBendContext != null) {
        final heading = nextBendContext.findRenderObject() as RenderBox?;
        final viewport = Scrollable.of(nextBendContext).position.viewportDimension;
        final alignmentSpace = viewport - (heading?.size.height ?? 60);
        final alignment = alignmentSpace > 0
            ? (0.04 - 15 / alignmentSpace).clamp(0.0, 1.0).toDouble()
            : 0.0;
        Scrollable.ensureVisible(nextBendContext,
            alignment: alignment,
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeInOut);
      }
    });
  }

  bool get _isResultVisible =>
      (_isParallel90sMode && _parallel90ShowResults) ||
      (_isOffsetMode && _showRackResults) ||
      (_isKick90sMode && _showKickTypeSelector);

  bool get _canSaveEditedBend => _isResultVisible && !_isKeypadVisible &&
      !(_isParallel90sMode && _showParallel90Measurements) &&
      !(_isOffsetMode && _showOffsetInputs) &&
      !(_isKick90sMode && _showKickMeasurements);

  bool get _canAdvanceToNextBend => _isResultVisible;

  bool get _reviewingRackSetup => _showRackSetupStart && !_isOffsetMode &&
      !_isRackSetupExpanded && _showRackSetupOutput &&
      !_isRackBenderExpanded && !_isRackBendTypeExpanded;

  bool get _canGoBackOneStep =>
      Navigator.canPop(context) ||
      _isProjectHubVisible ||
      !_showRackSetupStart ||
      _isOffsetMode ||
      _isParallel90sMode ||
      _isKick90sMode ||
      _reviewingRackSetup ||
      _choosingNextBend ||
      _isRackBenderExpanded ||
      _isRackBendTypeExpanded;

  void _openLatestResult() {
    if (_resultBeforeRackChange != null) {
      _openSavedResult(_resultBeforeRackChange!);
      return;
    }
    final latest = rack.runSequence.reversed.firstWhereOrNull((stage) => stage.savedResult != null);
    if (latest?.savedResult?.settings.containsKey('panelEntryAboveFloor') == true) {
      _openSavedResult(latest!.savedResult!);
      return;
    }
    final resultView = _lastResultView;
    if (resultView == null) return;

    _hideKeypad();
    if (resultView == _RackResultView.parallel90) {
      rack.setIsFromBox(_latestParallel90WasStartingPoint);
      rack.forceRefresh();
      stubCtl.text = RackState.inchFmt(rack.stubLength);
      legCtl.setInches(rack.legLength);
    }
    _reviewingStartingPoint = false;
    setState(() {
      _isParallel90sMode = false;
      _isOffsetMode = false;
      _isKick90sMode = false;
      _parallel90ShowResults = false;
      _showRackResults = false;
      _showKickTypeSelector = false;

      switch (resultView) {
        case _RackResultView.parallel90:
          _isParallel90sMode = true;
          _parallel90ShowResults = true;
          _showParallel90Measurements = false;
          break;
        case _RackResultView.offset:
        case _RackResultView.rollingOffset:
          _isOffsetMode = true;
          _showRackResults = true;
          _showOffsetInputs = false;
          _showOffsetBendingMethod = false;
          _showOffsetGeometryResults = false;
          break;
        case _RackResultView.kick90:
          _isKick90sMode = true;
          _selectedRackPipe = 0;
          _currentSet = 0;
          rack.select(0);
          _showKickMeasurements = false;
          _showKickTypeSelector = true;
          _showKickBendingMethodCard = false;
          break;
      }

      _showRackSetupStart = false;
      _viewingLatestResult = true;
    });
  }

  void _commitVisibleResultIfNeeded({List<double> riserCuts = const []}) {
    if (_lastResultCommitted) return;

    if (_isParallel90sMode && _parallel90ShowResults) {
      final label = rack.isFromBox ? '90° Up (Box Transition)' : '90° Rack';
      final gain = _selectedRackBender?.gain ?? rack.benderGain;
      final takeup = _selectedRackBender?.deduct ?? rack.benderTakeup;
      rack.addBendSegment(
        label,
        90.0,
        rack.stubLength + rack.legLength - gain +
            riserCuts.fold(0.0, (total, cut) => total + cut),
        commitId: _resultCommitId,
        savedResult: _captureHubResult(riserCuts: riserCuts),
        multiplier: _rackPipeCount,
        stub: rack.stubLength,
        leg: rack.legLength,
        gain: gain,
        takeup: takeup,
        direction: _parallel90Direction,
        riserCuts: riserCuts,
      );
    } else if (_isKick90sMode && _showKickTypeSelector) {
      _panelCutResult = null;
      rack.addBendSegment(
        'Kick 90',
        90.0 + rack.kickAngle,
        rack.kickStubLength + rack.kickLegLength,
        commitId: _resultCommitId,
        savedResult: _captureHubResult(),
        multiplier: _rackPipeCount,
        stub: rack.kickStubLength,
        leg: rack.kickLegLength,
        direction: _usesTopViewKick ? _kickOutletDirection : _kickDirection,
      );
    } else if (_isOffsetMode && _showRackResults) {
      final label = rack.isRollingMode ? 'Rolling Offset' : 'Offset';
      rack.addBendSegment(
        label,
        rack.bendAngle * 2,
        rack.isFullStick ? 120.0 : rack.overallLength,
        commitId: _resultCommitId,
        savedResult: _captureHubResult(),
        multiplier: _rackPipeCount,
      );
    }

    _lastResultCommitted = true;
    _triggerHubFlash();
  }

  void _advanceToNextBend() {
    if (widget.editingResult != null) {
      _saveEditedBend();
      return;
    }
    _hideKeypad();
    FocusScope.of(context).unfocus();

    if (_canAdvanceToNextBend) {
      _commitVisibleResultIfNeeded();
      _goToChooseNextBend();
    }
  }

  void _goBackOneStep() {
    _hideKeypad();
    FocusScope.of(context).unfocus();

    if (_isProjectHubVisible) {
      setState(() => _isProjectHubVisible = false);
      return;
    }

    if ((widget.startInOffsetMode || widget.startInRollingOffsetMode) &&
        _isResultVisible &&
        !_lastResultCommitted) {
      Navigator.pop(context);
      return;
    }

    if (_isParallel90sMode && _parallel90ShowResults &&
        _latestParallel90WasStartingPoint) {
      setState(() {
        _reviewingStartingPoint = true;

        _isParallel90sMode = false;
        _parallel90ShowResults = false;
        _showRackSetupStart = true;
        _isRackBendTypeExpanded = true;
        _choosingNextBend = false;
      });
      return;
    }
    if (_isParallel90sMode && _parallel90ShowResults) {
      setState(() {
        _viewingLatestResult = false;
        _parallel90ShowResults = false;
        _showParallel90Measurements = true;
      });
      return;
    }

    if (_isOffsetMode && _showRackResults) {
      setState(() {
        _viewingLatestResult = false;
        _showRackResults = false;
        _showOffsetInputs = false;
        _showOffsetGeometryResults = true;
        _showOffsetBendingMethod = false;
      });
      return;
    }

    if (_isKick90sMode && _showKickTypeSelector) {
      setState(() {
        _viewingLatestResult = false;
        _showKickTypeSelector = false;
        _showKickMeasurements = true;
        _showKickBendingMethodCard = true;
        _kickBendingMethodConfirmed = true;
      });
      return;
    }

    if (_isKick90sMode) {
      if (_showKickBendingMethodCard) {
        setState(() {
          _showKickBendingMethodCard = false;
          _kickTypeConfirmed = true;
          _kickMeasurementsExpanded = true;
        });
        return;
      }
      if (_kickTypeConfirmed) {
        setState(() {
          _kickTypeConfirmed = false;
          _showKickTypeCard = true;
        });
        return;
      }
      if (_kickHandoffActive && _lastResultView == null) {
        Navigator.pop(context);
        return;
      }
      _returnToBendTypeScreen();
      return;
    }

    if (_isOffsetMode) {
      if (_showOffsetGeometryResults) {
        setState(() {
          _showOffsetGeometryResults = false;
          _showOffsetBendingMethod = true;
        });
        return;
      }
      if (_showOffsetBendingMethod) {
        setState(() {
          _showOffsetBendingMethod = false;
          _showOffsetInputs = true;
          _offsetMeasurementsExpanded = true;
        });
        return;
      }
      _returnToBendTypeScreen();
      return;
    }

    if (_isParallel90sMode) {
      _returnToBendTypeScreen();
      return;
    }

    if (_choosingNextBend && _lastResultView != null) {
      _openLatestResult();
      return;
    }
    if (_choosingNextBend && _savedStartingPoint != null) {
      _openStartingPointForm();
      if (_scrollCtl.hasClients) {
        _scrollCtl.animateTo(0, duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut);
      }
      return;
    }

    if (_isRackBendTypeExpanded && _skipStartingPoint && rack.runSequence.isEmpty) {
      setState(() => _skipStartingPoint = false);
      return;
    }
    if (_isRackBendTypeExpanded) {
      _returnToBenderScreen();
      return;
    }

    if (_isRackBenderExpanded) {
      setState(() {
        _isRackBenderExpanded = false;
        _isRackSetupExpanded = !_showRackSetupOutput;
      });
      return;
    }

    if (_reviewingRackSetup) {
      setState(() => _isRackSetupExpanded = true);
      if (_scrollCtl.hasClients) _scrollCtl.jumpTo(0);
      return;
    }

    Navigator.maybePop(context);
  }

  void _returnToBendTypeScreen() {
    _hideKeypad();

    setState(() {
      if (_isKick90sMode && _showKickTypeSelector) {
        _showKickMeasurements = true;
        _showKickTypeSelector = false;
        _kickMeasurementsExpanded = true;
        _activeController = kickHeightCtl;
        return;
      }

      _isOffsetMode = false;
      _isParallel90sMode = false;
      _isNextRackMode = false;
      _isKick90sMode = false;

      _showKickMeasurements = true;
      _showKickTypeSelector = false;

      _showRackSetupStart = true;
      _isRackSetupExpanded = false;
      _isRackBenderExpanded = false;
      _isRackBendTypeExpanded = true;
    });
  }

  void _toggleProjectHub({Object? expandStage}) {
    setState(() {
      _isProjectHubVisible = !_isProjectHubVisible;
      if (_isProjectHubVisible) {
        _expandedHubIds.clear(); // COLLAPSE ALL BY DEFAULT
        if (expandStage != null) _expandedHubIds.add(expandStage);
        _showHubGuidance = true;
      }
      _hubGuidanceTimer?.cancel(); // REMOVE AUTO-HIDE TIMER
    });
  }

  void _openExpandedRackView({bool startInSideView = false}) {
    if (rack.runSequence.isEmpty) return;
    rack.refreshWallKickSupports();
    showGeneralDialog<void>(
      context: context,
      pageBuilder: (_, __, ___) => ExpandedRackView(
        rack: rack,
        strutLength: RackState.parseInches(strutLengthCtl.text),
        startInSideView: startInSideView,
      ),
    );
  }

  bool _rackFileBusy = false;

  String? _lastProjectName;
  String? get _currentProjectName => _branches?.projectName ?? _lastProjectName ?? widget.restoredProjectName;
  Future<String?> _requestRackName() => showRackNameDialog(context, initialName: _currentProjectName);
  Future<RackProjectFile?> _chooseSavedRack() async {
    final projects = await RackProjectStore.load();
    if (!mounted) return null;
    if (projects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No racks saved on this device.')));
      return null;
    }
    return showDialog<RackProjectFile>(context: context, builder: (dialog) => AlertDialog(
      title: const Text('Open saved rack'),
      content: SizedBox(width: 420, child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 380),
        child: ListView.builder(shrinkWrap: true, itemCount: projects.length,
          itemBuilder: (context, index) {
            final project = projects[index];
            final savedAt = project.created.toLocal();
            final localizations = MaterialLocalizations.of(context);
            return ListTile(
              title: Text(project.name),
              subtitle: Text('${localizations.formatCompactDate(savedAt)} '
                  '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(savedAt))}'),
              onTap: () => Navigator.pop(dialog, project),
            );
          }),
      )),
      actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Cancel'))],
    ));
  }

  Future<void> _handleRackFile(_RackFileAction action) async {
    if (_rackFileBusy) return;
    _rackFileBusy = true;
    try {
      switch (action) {
        case _RackFileAction.pdf:
          _syncRackBranchLayout();
          final workspace = _branches ?? RackBranches(_branchConfiguration('Main Rack', rack));
          final bytes = await buildPwReport('Rack Builder', rackReportSections(workspace));
          if (mounted) await Navigator.of(context).push(MaterialPageRoute(builder: (_) => PwPdfPreview(bytes: bytes, filename: 'pipe-and-wire-rack.pdf')));
        case _RackFileAction.save:
        case _RackFileAction.share:
          final name = action == _RackFileAction.share && _currentProjectName != null ? _currentProjectName : await _requestRackName();
          if (!mounted || name == null) return;
          _syncRackBranchLayout();
          final workspace = _branches ?? RackBranches(_branchConfiguration('Main Rack', rack));
          final file = RackProjectFile.create(name, workspace, expandedStages: _expandedHubIds);
          if (action == _RackFileAction.share) {
            await AppShare.file(filename: file.filename, contents: file.contents);
            workspace.projectName = name;
            if (mounted) setState(() => _lastProjectName = name);
          } else {
            await RackProjectStore.save(file);
            workspace.projectName = name;
            if (mounted) setState(() => _lastProjectName = name);
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Saved $name in this app. Reopen with PW → Open saved file.')));
          }
        case _RackFileAction.recall:
          final file = await _chooseSavedRack();
          if (mounted && file != null) await openRackProject(context, file);
        case _RackFileAction.open:
          final contents = await AppShare.openFile();
          if (mounted && contents != null) {
            final file = RackProjectFile.decode(contents);
            await openRackProject(context, file);
          }
      }
    } catch (error) {
      if (!mounted) return;
      final message = switch (error) {
        FormatException(:final message) => message.toString(),
        StateError(:final message) => message.toString(),
        _ => 'Could not open, save or share the rack. Try again.',
      };
      await showDialog<void>(context: context, builder: (dialog) => AlertDialog(
        title: const Text('Rack Files'),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('OK'))],
      ));
    } finally {
      _rackFileBusy = false;
    }
  }

  Future<void> _showRackFiles() async {
    final action = await showDialog<_RackFileAction>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: const Color(0xFF16181B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFC0C0C0), width: 1.5)),
        title: const Text('Rack Files', style: TextStyle(color: kLight, fontWeight: FontWeight.w800)),
        scrollable: true,
        content: SizedBox(width: 400, child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Save keeps a copy in this app’s Rack Files. Share exports a .pw file. On iPhone, choose Share → Save to Files to pick a folder.',
              style: TextStyle(color: Colors.white70, fontSize: 16)),
          const SizedBox(height: 12),
          for (final (value, icon, title, description) in [
            (_RackFileAction.save, Icons.save_outlined, 'Save Rack', 'Keep this rack on this device.'),
            (_RackFileAction.recall, Icons.folder_open, 'Open Saved Rack', 'Continue a rack saved on this device.'),
            (_RackFileAction.share, Icons.share_outlined, 'Share Rack File', 'Export a file with the rack and its measurements.'),
            (_RackFileAction.open, Icons.file_open_outlined, 'Open Rack File', 'Import a previously shared rack file.'),
          ])
            Padding(padding: const EdgeInsets.only(bottom: 8), child: Material(
              color: const Color(0xFF292D31),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: Colors.white38)),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                enabled: (value != _RackFileAction.save && value != _RackFileAction.share) || rack.runSequence.isNotEmpty,
                leading: Icon(icon, color: kLight),
                title: Text(title, style: const TextStyle(color: kLight, fontSize: 17, fontWeight: FontWeight.w700)),
                subtitle: Text(description, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                onTap: () => Navigator.pop(dialog, value),
              ),
            )),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Cancel'))],
      ),
    );
    if (mounted && action != null) await _handleRackFile(action);
  }

  Widget _buildProjectHub() {
    final summary = _branches?.materials ?? rack.projectMaterialSummary;
    final totalSticks = summary.sticks;
    final totalPipeFeet = summary.footage;
    final totalDeg = rack.totalRunDegrees;
    final degreesText =
        totalDeg.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
    final bool warning = totalDeg > 360;

    return Positioned.fill(
      child: Stack(
        children: [
          // FULL SCREEN DARKNESS: Completely hides previous screen
          GestureDetector(
            onTap: () {
              _hideKeypad();
              setState(() => _isProjectHubVisible = false);
            },
            child: Container(color: kBlack),
          ),

          Positioned(
            top: 0,
            left: 0,
            right: 0,
            bottom: 12,
            child: GestureDetector(
              onVerticalDragUpdate: (details) {
                if (details.primaryDelta! < -7) {
                  _hideKeypad();
                  setState(() => _isProjectHubVisible = false);
                }
              },
              child: Material(
                color: Colors.transparent,
                child: Container(
                  margin: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A0A0A),
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: const Color(0xFFC0C0C0), width: 2.0),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withAlpha(200),
                          blurRadius: 15,
                          spreadRadius: 2),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      // TOP DASHBOARD: Machined Metal Look
                      if (widget.restoredProjectName case final name?)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                          child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: kLight, fontWeight: FontWeight.w700)),
                        ),
                      _activeRackSelector(),
                      if (_branches != null) const Text('Materials: all racks · Stages/supports: active rack',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 11)),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF2A2A2A), Color(0xFF1E1E1E)],
                          ),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(18),
                            topRight: Radius.circular(18),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _materialMiniItem('Sticks', '$totalSticks'),
                                  _materialMiniItem(
                                      'Couplings', '${summary.couplings}'),
                                  _materialMiniItem('Stock Footage',
                                      '${totalPipeFeet.toInt()} ft'),
                                  _materialMiniItem(
                                      'Run Dist',
                                      RackState.feetInchFmt(
                                          rack.totalRunLength)),
                                  _materialMiniItem('Degrees', '$degreesText°',
                                      valueColor: warning ? kRed : kLight),
                                ],
                              ),
                            ),
                            Container(
                                width: 1, height: 30, color: Colors.white10),
                            IconButton(
                              icon: const Icon(Icons.refresh,
                                  color: kRed, size: 20),
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    backgroundColor: const Color(0xFF1A1A1A),
                                    title: Text(_branches == null ? 'Clear Hub?' : 'Clear branch additions?',
                                        style: const TextStyle(color: Colors.white)),
                                    content: Text(_branches == null
                                        ? 'This will permanently delete all segments in your current rack run.'
                                        : 'Remove additions on this rack after its split. Shared upstream stages and other racks stay unchanged.',
                                        style:
                                            TextStyle(color: Colors.white70)),
                                    actions: [
                                      TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context),
                                          child: const Text('CANCEL',
                                              style: TextStyle(
                                                  color: Colors.white54))),
                                      TextButton(
                                          onPressed: () {
                                            rack.clearRunSequence();
                                            Navigator.pop(context);
                                          },
                                          child: const Text('CLEAR ALL',
                                              style: TextStyle(
                                                  color: kRed,
                                                  fontWeight:
                                                      FontWeight.bold))),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                          child: Row(children: [
                            Expanded(child: _BeveledButton(
                              key: const ValueKey('rack-hub-files'),
                              height: 52,
                              primary: true,
                              onTap: _showRackFiles,
                              child: const FittedBox(fit: BoxFit.scaleDown,
                                child: Text('Rack Files', style: TextStyle(color: kLight,
                                    fontSize: 15, fontWeight: FontWeight.w900))),
                            )),
                            if (rack.runSequence.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Expanded(child: _BeveledButton(
                                key: const ValueKey('rack-hub-expand'),
                                width: double.infinity,
                                height: 52,
                                primary: true,
                                onTap: _openExpandedRackView,
                                child: const FittedBox(fit: BoxFit.scaleDown, child: Text('Expand Rack View',
                                    style: TextStyle(color: kLight,
                                        fontSize: 15, fontWeight: FontWeight.w900))),
                              )),
                            ],
                          ]),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                        child: Text(
                          'Cut footage: ${RackState.feetInchFmt(summary.cutFootage * 12)} · Stock estimate reuses matching offcuts',
                          key: const ValueKey('rack-hub-cut-footage'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ),
                      Container(height: 1.5, color: const Color(0xFFC0C0C0)),

                      if (warning)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          color: kRed,
                          child: const Text('⚠️ NEC 360° LIMIT EXCEEDED',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: kLight,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12)),
                        ),

                      Expanded(
                        child: ListView(
                          controller: _hubScrollCtl,
                          padding: const EdgeInsets.all(12),
                          children: [
                            ...() {
                              final List<Widget> items = [];
                              for (int i = 0;
                                  i < rack.runSequence.length;
                                  i++) {
                                items.add(_buildSegmentCard(
                                    i + 1, rack.runSequence[i],
                                    index: i));
                              }
                              return items;
                            }(),
                            if (rack.supportPositions.any((p) => p > rack.supportRunLength)) ...[
                              const SizedBox(height: 12),
                              const Text('PLANNED SUPPORTS BEYOND CONDUIT',
                                  style: TextStyle(color: kGreen, fontWeight: FontWeight.w700)),
                              for (var i = 0; i < rack.supportPositions.length; i++)
                                if (rack.supportPositions[i] > rack.supportRunLength)
                                  _supportListRow(i + 1, rack.supportPositions[i], index: i),
                            ],
                            if (_activeController == supportPosCtl &&
                                _editingSupportIndex == null)
                              _buildSupportAdder(),
                            if (rack.runSequence.isEmpty &&
                                !_isAddingStraightSegment)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.only(top: 40.0),
                                  child: Text(
                                    'No segments added. Start below.',
                                    style: TextStyle(
                                        color: Colors.white38,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 12),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                const Text(
                                  'ADD NEW SUPPORT',
                                  style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.2),
                                ),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    setState(() {
                                      // Opening or canceling the editor must not
                                      // insert a support before the gap is entered.
                                      supportPosCtl.text = rack.supportPositions.isEmpty ? '' : '120';
                                      _insertSupportAfter = null;
                                      _editingSupportIndex = null;
                                      _clearOnNextInput = true;
                                    });
                                    _showKeypad(supportPosCtl);

                                    WidgetsBinding.instance.addPostFrameCallback((_) {
                                      if (!mounted) return;
                                      final entryContext = _supportAdderKey.currentContext;
                                      if (entryContext != null) {
                                        Scrollable.ensureVisible(entryContext,
                                            alignment: 0.1,
                                            duration: const Duration(milliseconds: 250),
                                            curve: Curves.easeOut);
                                      }
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: kGreen.withAlpha(40),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                          color: kGreen.withAlpha(100)),
                                    ),
                                    child: const Text('+ SUPPORT',
                                        style: TextStyle(
                                            color: kGreen,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900)),
                                  ),
                                ),
                              ],
                            ),
                            if (_isKeypadVisible) const SizedBox(height: 450),
                          ],
                        ),
                      ),

                      if (_isAddingStraightSegment && !_isKeypadVisible)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                          child: _buildStraightPipeAdder(isHub: true),
                        ),

                      // BOTTOM ACTION CONSOLE
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Color(0xFF2A2A2A), Color(0xFF1E1E1E)],
                          ),
                          border: Border(
                              top: BorderSide(
                                  color: Color(0xFFC0C0C0), width: 1.5)),
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(18),
                            bottomRight: Radius.circular(18),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _BeveledButton(
                                    height: 52,
                                    primary: true,
                                    onTap: () {
                                      _hideKeypad();
                                      setState(() {
                                        _isAddingStraightSegment = true;
                                        _editingSegmentIndex = null;
                                        _straightSticksCount = 1;
                                        straightRunLengthCtl.clear();
                                      });
                                    },
                                    child: const Text('+ STRAIGHT',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 13)),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _BeveledButton(
                                    height: 52,
                                    primary: true,
                                    onTap: _goToChooseNextBend,
                                    child: const Text('+ BEND',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 13)),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _BeveledButton(
                                    height: 52,
                                    primary: true,
                                    onTap: () {
                                      rack.addFittingSegment('Pull Box', 0.0);
                                      _triggerHubFlash();
                                      _goToChooseNextBend();
                                    },
                                    child: const Text('+ PULL POINT',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 13)),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: 45,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                        ),
                      ),
                      const CollapsibleTipsBar(
                        key: ValueKey('rack-hub-tips'),
                        text: 'Expand a stage to review its measurements and '
                            'supports. Tap an editable measurement to change it. '
                            'Choose + Bend or + Straight at the bottom of the '
                            'screen to continue the run. Rack Files lets you save '
                            'on this device, open a saved rack, or share/export a '
                            'rack file. Use Open Rack File to import it later.',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

        ],
      ),
    );
  }

  Widget _buildSupportAdder() {
    const accent = kGreen;
    final String currentVal = supportPosCtl.text;

    return Container(
      key: _supportAdderKey,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withAlpha(30),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withAlpha(120), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.straighten, color: accent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _insertSupportAfter == null ? 'NEXT SUPPORT' : 'INSERT SUPPORT',
                  style: const TextStyle(
                      color: accent,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white54, size: 20),
                onPressed: () { _insertSupportAfter = null; _hideKeypad(); },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _showKeypad(supportPosCtl),
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: kGreen, width: 2.0),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          _addInchIfMissing(currentVal),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _BeveledButton(
                width: 100,
                height: 44,
                active: false,
                redOutline: true,
                onTap: () {
                  _saveStateFromActiveController();
                  _hideKeypad();
                  _triggerHubFlash();
                },
                child: const Text('ADD',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _insertSupportAfter != null
                ? 'Distance after selected support at ${RackState.inchFmt(_insertSupportAfter!)} from run start.'
                : rack.supportPositions.isEmpty
                ? 'Distance from run start.'
                : 'Distance from previous support.',
            style: TextStyle(
                color: Colors.white.withAlpha(100),
                fontSize: 11,
                fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }

  Widget _materialMiniItem(String label, String value, {Color? valueColor}) {
    return Flexible(
      child: Column(
        children: [
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: TextStyle(
                    color: valueColor ?? kLight,
                    fontSize: 18,
                    fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  void _cancelStraightLength() {
    straightRunLengthCtl.clear();
    _hideKeypad();
  }

  void _closeStraightAdder() {
    _cancelStraightLength();
    setState(() {
      _isAddingStraightSegment = false;
      _straightSticksCount = 1;
    });
  }

  void _addStraightLength(double length) {
    if (!length.isFinite || length <= 0) return;
    _closeStraightAdder();
    _recordStraightLength(length);
  }

  void _recordStraightLength(double length) {
    rack.addStraightSegment(length, multiplier: _rackPipeCount);
    _triggerHubFlash();
    if (_isProjectHubVisible || !_choosingNextBend) return;
    final inches = RackState.inchFmt(length);
    final feet = length / 12;
    final measurement = feet == feet.roundToDouble()
        ? '${feet.round()} ft ($inches)' : inches;
    _straightFeedbackTimer?.cancel();
    setState(() {
      _straightAddedMessage = '$measurement added to the Hub';
      _straightFeedbackId = Object();
    });
    _straightFeedbackTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _straightAddedMessage = null);
    });
  }

  Widget _buildStraightPipeAdder({bool isHub = false}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(150),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24, width: 1.5),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.linear_scale, color: Colors.white54, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isHub ? 'STRAIGHT PIPES' : 'ADD STRAIGHT PIPES',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.1),
                    ),
                    Text(
                      '10ft (120") Sticks',
                      style: TextStyle(
                          color: Colors.white.withAlpha(150),
                          fontSize: 11,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              if (isHub)
                IconButton(
                  tooltip: 'Close straight pipe adder',
                  icon:
                      const Icon(Icons.close, color: Colors.white54, size: 20),
                  onPressed: _closeStraightAdder,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // Stick Counter area (left)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _BeveledButton(
                    width: 38,
                    height: 38,
                    onTap: () {
                      setState(() {
                        _straightSticksCount =
                            math.max(1, _straightSticksCount - 1);
                      });
                    },
                    child: const Text('-',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)),
                  ),
                  Container(
                    width: 36,
                    alignment: Alignment.center,
                    child: Text('$_straightSticksCount',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w900)),
                  ),
                  _BeveledButton(
                    width: 38,
                    height: 38,
                    onTap: () {
                      setState(() {
                        _straightSticksCount++;
                      });
                    },
                    child: const Text('+',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),

              const Spacer(),

              // ADD button (above the input field visually in the final result)
              _BeveledButton(
                width: 100,
                height: 38,
                active: false,
                redOutline: true,
                onTap: () => _addStraightLength(
                    _straightSticksCount * RunSegment.stockStickLength),
                child: const Text('ADD',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Custom Length Input (Matches ADD button size and sits below it)
          Row(
            children: [
              const Expanded(child: Text('Custom segment length',
                  style: TextStyle(color: kLight, fontSize: 14,
                      fontWeight: FontWeight.w600))),
              GestureDetector(
                key: const ValueKey('rack-custom-straight-length'),
                onTap: () => _showKeypad(straightRunLengthCtl),
                child: Container(
                  width: 100,
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: kGreen,
                      width:
                          _activeController == straightRunLengthCtl ? 2.0 : 1.0,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      straightRunLengthCtl.text.isEmpty
                          ? 'Enter'
                          : _addInchIfMissing(straightRunLengthCtl.text),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentCard(int num, RunSegment seg, {required int index}) {
    Color accent;
    IconData icon;
    switch (seg.type) {
      case RunSegmentType.straight:
        accent = Colors.blueAccent;
        icon = Icons.linear_scale;
        break;
      case RunSegmentType.bend:
        accent = kRed;
        icon = Icons.architecture;
        break;
      case RunSegmentType.fitting:
        accent = kGreen;
        icon = Icons.crop_square;
        break;
    }

    final bool isEditing = _editingSegmentIndex == index;
    final bool isExpanded = _expandedHubIds.contains(seg.id);

    return Column(
      key: ObjectKey(seg.id),
      children: [
        GestureDetector(
          onTap: () {
            setState(() {
              if (isExpanded) {
                _expandedHubIds.remove(seg.id);
              } else {
                _expandedHubIds.add(seg.id);
              }
            });
          },
          child: Container(
            margin: EdgeInsets.only(bottom: isExpanded ? 0 : 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A1A),
              borderRadius: isExpanded
                  ? const BorderRadius.vertical(top: Radius.circular(10))
                  : BorderRadius.circular(10),
              border: Border.all(
                  color: isEditing ? accent : accent.withAlpha(80),
                  width: isEditing ? 2.0 : 1.2),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                      color: accent.withAlpha(40), shape: BoxShape.circle),
                  child: Icon(icon, color: accent, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('STAGE $num',
                          style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w900)),
                      if (rack.isSharedStage(seg.id))
                        const Text('Shared before split · View only', style: TextStyle(color: Colors.white54, fontSize: 11)),
                      if (seg.savedResult?.settings.containsKey('needsReview') == true)
                        const Text('Review after earlier edit',
                          style: TextStyle(color: Colors.amber, fontSize: 12)),
                      if (isEditing && seg.type == RunSegmentType.straight)
                        Text(_addInchIfMissing(straightRunLengthCtl.text),
                            style: const TextStyle(
                                color: kLight,
                                fontSize: 17,
                                fontWeight: FontWeight.w900))
                      else
                        Text(seg.label,
                            style: const TextStyle(
                                color: kLight,
                                fontSize: 17,
                                fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                if (seg.degrees > 0)
                  Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: Text('${seg.degrees.toInt()}°',
                        style: const TextStyle(
                            color: Colors.orangeAccent,
                            fontSize: 16,
                            fontWeight: FontWeight.w900)),
                  ),
                Theme(
                  data: Theme.of(context)
                      .copyWith(cardColor: const Color(0xFF222222)),
                  child: PopupMenuButton<String>(
                    key: ValueKey('hub-step-menu-$num'),
                    enabled: !rack.isSharedStage(seg.id),
                    icon: const Icon(Icons.more_vert, color: Colors.white70),
                    onSelected: (val) {
                      if (val == 'delete') {
                        final currentIndex = rack.segmentIndex(seg.id);
                        if (currentIndex != null) _confirmStageLayoutChange(seg.id);
                      } else if (val == 'edit') {
                        if (seg.type == RunSegmentType.straight) {
                          setState(() {
                            _editingSegmentId = seg.id;
                            _isAddingStraightSegment = false;
                            straightRunLengthCtl.text =
                                RackState.inchFmt(seg.length)
                                    .replaceAll('"', '');
                          });
                          _showKeypad(straightRunLengthCtl);
                        } else if (seg.savedResult != null) {
                          _editHubBend(seg);
                        }
                      }
                    },
                    itemBuilder: (ctx) => [
                      if (seg.type == RunSegmentType.straight)
                        const PopupMenuItem(
                            value: 'edit', child: Text('Edit Length')),
                      if (seg.type == RunSegmentType.bend && seg.savedResult != null)
                        const PopupMenuItem(value: 'edit', child: Text('Edit Step')),
                      const PopupMenuItem(
                          value: 'delete',
                          child: Text('Remove Step',
                              style: TextStyle(color: kRed))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isExpanded)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: Color(0xFF111111),
              borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(10),
                  bottomRight: Radius.circular(10)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (seg.type == RunSegmentType.straight) ...[
                  _hubDetailRow(
                      'Total Length Added', RackState.inchFmt(seg.length)),
                ] else if (seg.type == RunSegmentType.bend) ...[
                  if (seg.savedResult?.settings['needsReview'] case final review?)
                    Padding(padding: const EdgeInsets.only(bottom: 8),
                      child: Text(review, style: const TextStyle(color: Colors.amber, fontSize: 15))),
                  if (seg.savedResult != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: FractionallySizedBox(
                        widthFactor: 0.5,
                        alignment: Alignment.centerLeft,
                        child: _BeveledButton(
                          height: 40,
                          onTap: () => _openSavedResult(seg.savedResult!),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.visibility, color: kLight, size: 20),
                                SizedBox(width: 8),
                                Text('VIEW RESULTS',
                                    style: TextStyle(color: kLight,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    const Text('Saved results unavailable for this earlier stage.', style: TextStyle(color: Colors.white54)),
                  if (seg.savedResult != null && seg.savedResult!.settings['view'] == 'offset') ...[
                    _hubDetailRow('Offset height', RackState.inchFmt(seg.savedResult!.inputs['Offset height']!)),
                    _hubDetailRow('Angle', '${seg.savedResult!.inputs['Bend angle']}°'),
                  ],
                  if (seg.savedResult case final saved? when saved.panelStraightCuts.isNotEmpty)
                    _hubDetailRow('Straight cuts after 90 (per pipe)',
                        _formatPanelStraightCuts(saved.panelStraightCuts)),
                  if (seg.distanceAfter90 != null &&
                      (!seg.has90Corner || seg.isBoxTransition))
                    _hubDetailRow('Distance from Back of 90 (OUT)', RackState.inchFmt(seg.distanceAfter90!)),
                  if (seg.isBoxTransition && seg.has90Corner)
                    _buildBoxStartPreview(seg)
                  else if (seg.has90Corner) ...[
                    ..._hubCornerDetails(seg, index),
                  ],
                ],

                // Professional Overhang Details & SUPPORTS
                ...() {
                  final double start = rack.runSequence
                      .sublist(0, index)
                      .fold(0.0, (sum, s) => sum + s.supportLength);
                  final double end = start + seg.supportLength;

                  final supportsInSegment = rack.supportPositions.where((p) {
                    if (index == 0) return p >= 0 && p <= end;
                    return p > start && p <= end;
                  }).toList();

                  final double lastSup = supportsInSegment.isEmpty
                      ? (index == 0 ? 0.0 : start)
                      : supportsInSegment.last;

                  final double overhang = end - lastSup;
                  final Color overhangColor = overhang < 0
                      ? kRed
                      : (overhang < 3.0 ? Colors.amber : kLight);

                  final List<Widget> segmentItems = [];

                  segmentItems
                      .add(const Divider(color: Colors.white10, height: 12));
                  if (seg.distanceBefore90 != null &&
                      (!seg.has90Corner || seg.isBoxTransition)) {
                    segmentItems.add(_hubDetailRow(
                        'Distance to Back of 90 (IN)', RackState.inchFmt(seg.distanceBefore90!)));
                  }
                  if (supportsInSegment.isNotEmpty) {
                    segmentItems.add(const SizedBox(height: 12));
                    segmentItems.add(const Text('SUPPORTS',
                        style: TextStyle(
                            color: kGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1)));
                    segmentItems.add(const SizedBox(height: 6));

                    for (var pos in supportsInSegment) {
                      final supIdx = rack.supportPositions.indexOf(pos);
                      segmentItems.add(_supportListRow(supIdx + 1, pos,
                          index: supIdx, parentSegmentIndex: index));
                    }
                  }

                  segmentItems.add(
                    _hubDetailRow(
                      supportsInSegment.isEmpty
                          ? 'Stage length (no supports)'
                          : 'Pipe beyond last support',
                      RackState.inchFmt(overhang),
                      valueColor: overhangColor,
                    ),
                  );

                  if (overhang < 0) {
                    segmentItems.add(
                      const Text(
                        '⚠️ ADJ SUPPORT: Pipe too short to reach!',
                        style: TextStyle(
                            color: kRed,
                            fontSize: 10,
                            fontWeight: FontWeight.w900),
                      ),
                    );
                  }

                  return segmentItems;
                }(),
                const SizedBox(height: 4),
              ],
            ),
          ),
        const SizedBox(height: 4),
      ],
    );
  }

  List<Widget> _hubCornerDetails(RunSegment segment, int index) {
    final turnsDown = segment.direction == 'left' || segment.direction == 'down';
    final plannedOut = rack.supportPositions.any(
        (position) => rack.plannedCornerSupportStage(position) == index);
    final incoming = RackState.inchFmt(segment.distanceBefore90!);
    final outgoing = segment.distanceAfter90 == null
        ? null
        : RackState.inchFmt(segment.distanceAfter90!);
    final inRow = _hubDetailRow('Distance to Back of 90 (IN)', incoming,
        compact: true);
    final outRow = outgoing == null
        ? null
        : _hubDetailRow('Distance from Back of 90 (OUT)', outgoing,
            compact: true);
    return [
      if (turnsDown) inRow else if (outRow != null) outRow,
      const SizedBox(height: 6),
      _CornerDiagram(
        incoming: incoming,
        outgoing: outgoing,
        inOffset: rack.cornerSupportOffset(segment.id, incoming: true),
        outOffset: rack.cornerSupportOffset(segment.id,
            incoming: false, includePlanned: plannedOut),
        plannedOut: plannedOut,
        turnsDown: turnsDown,
      ),
      const SizedBox(height: 6),
      if (!turnsDown) inRow else if (outRow != null) outRow,
    ];
  }

  Widget _hubDetailRow(String label, String value,
      {Color? valueColor, bool compact = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Flexible(
            fit: compact ? FlexFit.loose : FlexFit.tight,
            child: Text(label,
              style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          Text(value,
              style: TextStyle(
                  color: valueColor ?? kLight,
                  fontSize: 13,
                  fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _supportListRow(int num, double pos,
      {required int index, int? parentSegmentIndex}) {
    final String? label = rack.getSupportLabel(pos);
    final bool isSelected = _editingSupportIndex == index;

    // Logic: Extract the user-friendly relative value from the label if possible
    // e.g. "Horizontal (off Wall) | 50\"" -> we want to show 50" as the main editable number
    String mainValueDisp = "";
    String cleanTitle = label ?? 'Support $num';
    String distText = "";

    if (label != null && label.contains(' | ')) {
      final parts = label.split(' | ');
      if (label.contains('Turn')) {
        // Special case for 90 degree turnaround supports
        // label looks like: "Support (Before Turn) | 24\" | 42\" from last coupling"
        mainValueDisp = parts[1]; // "24\""
        cleanTitle = label.contains('Before') ? 'Before turn (IN)' : 'After turn (OUT)';
        if (parts.length > 2) {
          distText = parts[2]; // Additional reference for the incoming support
        }
      } else {
        cleanTitle = parts[0];
        mainValueDisp = parts[1];
        if (parts.length > 2) {
          distText = parts[2];
        } else if (cleanTitle == 'Support (Panel)') {
          distText = mainValueDisp;
          mainValueDisp = mainValueDisp.split(' from box / panel').first;
        }
      }
    } else {
      // Default to gap-based for normal sequential supports
      double distFromLast = pos;
      if (index > 0) {
        distFromLast = pos - rack.supportPositions[index - 1];
      }
      mainValueDisp = RackState.inchFmt(distFromLast);
    }

    if (label?.contains('Turn') ?? false) {
      final incoming = label!.contains('Before');
      if (incoming && parentSegmentIndex == 0) {
        distText = '${RackState.inchFmt(pos)} from starting point';
      }
      final reference = incoming
          ? 'Support → back of 90: $mainValueDisp'
          : 'Back of 90 → support: $mainValueDisp';
      distText = incoming && distText.isNotEmpty
          ? '$reference\n$distText'
          : reference;
    }
    if (cleanTitle == 'Support') {
      cleanTitle = 'Next Support';
      mainValueDisp = RackState.inchFmt(pos - (index == 0 ? 0 : rack.supportPositions[index - 1]));
      distText = '$mainValueDisp from previous support';
    }
    if (cleanTitle == 'Support (Panel)' && parentSegmentIndex != null) {
      final end = rack.runSequence.take(parentSegmentIndex + 1)
          .fold<double>(0, (sum, segment) => sum + segment.supportLength);
      mainValueDisp = RackState.inchFmt(end - pos);
      distText = '$mainValueDisp from box / panel';
    }

    if (cleanTitle == 'Horizontal (off Wall)') {
      distText = '$mainValueDisp from wall';
    } else if (cleanTitle == 'Vertical (from Box)' ||
        cleanTitle == 'Support (from Box)') {
      if (rack.hubStartsAtBox) {
        distText = '$mainValueDisp from box';
      } else {
        // Also correct the old automatic label on an existing skipped-start run.
        cleanTitle = 'Support (from Run Start)';
        mainValueDisp = RackState.inchFmt(pos);
        distText = '$mainValueDisp from run start';
      }
    } else if (cleanTitle == 'Support (from Run Start)') {
      mainValueDisp = RackState.inchFmt(pos);
      distText = '$mainValueDisp from run start';
    } else if (distText.isEmpty) {
      distText = (index == 0)
          ? (pos == 36.0 && rack.hubStartsAtBox
              ? '$mainValueDisp from box'
              : '$mainValueDisp from run start')
          : '$mainValueDisp from previous support';
    }

    if (parentSegmentIndex != null &&
        cleanTitle != 'Vertical (from Box)' &&
        !(label?.contains('Turn') ?? false)) {
      final start = rack.runSequence.take(parentSegmentIndex)
          .fold<double>(0, (sum, s) => sum + s.supportLength);
      distText += '\n${RackState.inchFmt(pos - start)} from stage start';
    } else if (pos > rack.supportRunLength) {
      distText += '\n${RackState.inchFmt(pos - rack.supportRunLength)} beyond conduit end';
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (rack.isSharedSupport(pos)) return;
        if (_activeController == supportPosCtl && _editingSupportIndex != null) {
          _saveStateFromActiveController();
          _hideKeypad();
          return;
        }
        setState(() {
          _insertSupportAfter = null;
          _editingSupportIndex = index;
          _editingSupportParentSegmentIndex =
              rack.plannedCornerSupportStage(pos) ?? parentSegmentIndex;
          _editingSupportIsIncoming = label?.contains('Before') ?? false;
          supportPosCtl.text = mainValueDisp.replaceAll('"', '');
          _clearOnNextInput = true;
        });
        _showKeypad(supportPosCtl);
        // Preserve the selected measurement until the first actual key press.
        supportPosCtl.text = mainValueDisp.replaceAll('"', '');
        _clearOnNextInput = true;
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        margin: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(
          color: isSelected ? kGreen.withAlpha(40) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isSelected ? Border.all(color: kGreen, width: 1.5) : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cleanTitle,
                      style: TextStyle(
                          color: isSelected ? kGreen : Colors.white70,
                          fontSize: 14,
                          fontWeight: FontWeight.bold)),
                  Text(distText,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11)),
                  if (rack.isSharedSupport(pos)) const Text('Shared before split',
                    style: TextStyle(color: Colors.white54, fontSize: 11)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                    color: isSelected ? kGreen : Colors.white24, width: 1.2),
              ),
              child: Text(
                  isSelected
                      ? (supportPosCtl.text.isEmpty
                          ? '0"'
                          : (supportPosCtl.text.contains('"')
                              ? supportPosCtl.text
                              : '${supportPosCtl.text}"'))
                      : mainValueDisp,
                  style: TextStyle(
                      color: isSelected ? kLight : kGreen,
                      fontSize: 18,
                      fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 6),
            Theme(
              data: Theme.of(context)
                  .copyWith(cardColor: const Color(0xFF222222)),
              child: PopupMenuButton<String>(
                enabled: !rack.isSharedSupport(pos),
                icon: const Icon(Icons.more_vert,
                    color: Colors.white24, size: 20),
                onSelected: (val) {
                  if (val == 'insert') {
                    _hideKeypad();
                    setState(() {
                      _editingSupportIndex = null;
                      _editingSupportParentSegmentIndex = null;
                      _activeController = supportPosCtl;
                      _insertSupportAfter = pos;
                      supportPosCtl.text = '';
                      _isKeypadVisible = true;
                      _clearOnNextInput = true;
                    });
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      final target = _supportAdderKey.currentContext;
                      if (mounted && target != null) Scrollable.ensureVisible(target,
                        duration: const Duration(milliseconds: 250));
                    });
                  } else if (val == 'delete') {
                    // Deleting changes support indices; discard any open editor.
                    _hideKeypad();
                    setState(() {
                      _editingSupportIndex = null;
                      _editingSupportParentSegmentIndex = null;
                      _editingSupportIsIncoming = false;
                      supportPosCtl.clear();
                    });
                    rack.removeSupport(index);
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(value: 'insert', child: Text('Insert after this support')),
                  const PopupMenuItem(
                      value: 'delete',
                      child: Text('Remove Support',
                          style: TextStyle(color: kRed))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.editingResult != null) {
      return Scaffold(backgroundColor: kBlack, body: Column(children: [
        Expanded(child: _buildScreen(context)),
        SafeArea(top: false, child: Material(color: const Color(0xFF222222),
          child: Padding(padding: const EdgeInsets.all(8), child: Row(children: [
            Expanded(child: Text('Editing Step ${widget.editingStepNumber}',
              style: const TextStyle(color: kLight, fontWeight: FontWeight.bold))),
            TextButton(onPressed: () => Navigator.pop(context), style: TextButton.styleFrom(foregroundColor: Colors.white), child: const Text('Cancel')),
            const SizedBox(width: 8),
            ElevatedButton(key: const ValueKey('save-hub-step'),
              onPressed: _canSaveEditedBend ? _saveEditedBend : null,
              style: ElevatedButton.styleFrom(backgroundColor: kRed, foregroundColor: kLight),
              child: const Text('Save Changes')),
          ])))),
      ]));
    }
    if (widget.branches != null || widget.savedResult != null) return _buildScreen(context);
    final workspace = _ownedBranches;
    return IndexedStack(index: workspace?.active ?? 0, children: [
      TickerMode(enabled: (workspace?.active ?? 0) == 0, child: _buildScreen(context)),
      if (workspace != null) for (int i = 1; i < workspace.branches.length; i++)
        ChangeNotifierProvider<RackState>(key: ObjectKey(workspace.branches[i]),
          create: (_) => workspace.branches[i].rack,
          child: TickerMode(enabled: workspace.active == i,
            child: RackBuilderScreen(branches: workspace, branch: workspace.branches[i],
              restoredProjectName: widget.restoredProjectName,
              restoredHubStages: widget.restoredHubStages,
              onBranchSelected: (index) => setState(() => workspace.active = index)))),
    ]);
  }

  Widget _buildScreen(BuildContext context) {
    if (widget.savedResult != null) return _buildSavedResults(context);
    final mq = MediaQuery.of(context);
    final bottomSafe = mq.padding.bottom;

    final rack = Provider.of<RackState>(context);

    // Safety Guard: If list is empty, don't build result-dependent widgets yet
    if (rack.allConduits.isEmpty) {
      return const Scaffold(
          backgroundColor: kBlack,
          body: Center(child: CircularProgressIndicator()));
    }

    final selectedPipeIndexInSet = (rack.allConduits.isNotEmpty &&
            rack.selectedPipeIndex < rack.allConduits.length)
        ? (rack.selectedPipeIndex % 3)
        : 0;
    final selectedPipeIndex = rack.selectedPipeIndex;

    final conduit = (rack.allConduits.isNotEmpty &&
            selectedPipeIndex < rack.allConduits.length)
        ? rack.allConduits[selectedPipeIndex]
        : rack.current;

    final panelCut = _selectedPanelCut;
    final markA = RackState.inchFmt(panelCut?.markA ?? conduit.markA);
    final markB = RackState.inchFmt(conduit.markB);
    final cut = RackState.inchFmt(panelCut?.markC ?? conduit.ol);
    final clearanceMessages = <String>[
      if (rack.parallel90ClearanceWarning case final warning?) warning,
      if ((rack.calcMode == RackCalcMode.kick90 ? rack.kickFitWarningSummary :
          (panelCut == null ? rack.benderFitWarning :
            _resultWithPanelCuts?.settings['benderFitWarning'])) case final warning?) warning,
    ];
    final bendClearanceWarning = clearanceMessages.isEmpty ? null : clearanceMessages.join('\n');
    final measuringEndGuide = panelCut == null ? rack.parallel90MeasuringEndGuide : null;

    final labels = List.generate(3, (i) => (_currentSet * 3) + i + 1);
    final bool parallel90Complete = _isParallel90sMode &&
        stubCtl.text.trim().isNotEmpty &&
        legCtl.text.trim().isNotEmpty;
    final boxStart = _isParallel90sMode && _parallel90ShowResults && rack.isFromBox
        ? _savedStartingPoint
        : null;
    const spacing = 2.0;

    // --- STICKY FOOTER LOGIC ---
    final pinOffsetResultActions = _isOffsetMode && _showRackResults &&
        !_showRackSetupStart && !_canAdjustRackAllowances;
    Widget? stickyFooter;
    if (_isProjectHubVisible) {
      stickyFooter = null;
    } else if (_showRackSetupStart && !_isOffsetMode) {
      final text = _rackSetupInfoText;
      stickyFooter = CollapsibleTipsBar(
        key: ValueKey(text),
        text: text,
        horizontalMargin: 0,
        bottomMargin: 0,
      );
    } else if (!_showRackSetupStart &&
        _isParallel90sMode &&
        !_parallel90ShowResults) {
      stickyFooter = _RackInfoBar(
        isOffsetMode: false,
        isRollingMode: false,
        needsDirection: false,
        showResults: false,
        isFromBox: rack.isFromBox,
        isWall90: rack.parallel90OnWall && _parallel90Direction == 'down' &&
            (rack.floorElevation?.backOfDown90 != null || _panelBackOf90 != null),
      );
    } else if (boxStart?.isBoxTransition == true) {
      stickyFooter = CollapsibleTipsBar(
        key: const ValueKey('rack-box-start-tips'),
        horizontalMargin: 0,
        bottomMargin: 0,
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_boxStartMarksTip(boxStart!)),
              const SizedBox(height: 8),
              const Row(children: [
                _MiniArrowButton(label: '⬅'),
                SizedBox(width: 8),
                Expanded(child: Text('Choose the next bend')),
              ]),
              const SizedBox(height: 6),
              const Row(children: [
                _MiniArrowButton(label: '➡'),
                SizedBox(width: 8),
                Expanded(child: Text('Return to starting-point measurements')),
              ]),
              const SizedBox(height: 8),
              const Text(_expandRackViewTip),
            ],
          ),
        ),
      );
    } else if (_isParallel90sMode && _parallel90ShowResults) {
      if (_showHubGuidance || rack.isFromBox || _isVertical90) {
        stickyFooter = _RackInfoBar(
          isVertical90: _isVertical90,
          isWall90: _isVertical90 && rack.parallel90OnWall,
          isOffsetMode: false,
          isRollingMode: false,
          needsDirection: false,
          showResults: true,
          isFromBox: rack.isFromBox,
        );
      }
    } else if (_isOffsetMode && !_showRackResults) {
      stickyFooter = _RackInfoBar(
        isOffsetMode: _isOffsetMode,
        isRollingMode: rack.isRollingMode,
        needsDirection: _rollingNeedsDirection,
        showResults: false,
        isBendingMethod: _showOffsetBendingMethod,
        isGeometry: _showOffsetGeometryResults,
        isFromBox: rack.isFromBox,
      );
    } else if (_isOffsetMode && _showRackResults) {
      if (_showHubGuidance || _isStraightOffset) {
        stickyFooter = _RackInfoBar(
          isStraightOffset: _isStraightOffset,
          isOffsetMode: _isOffsetMode,
          isRollingMode: rack.isRollingMode,
          needsDirection: false,
          showResults: true,
          isFromBox: rack.isFromBox,
        );
      }
    } else if (_isKick90sMode && _showKickTypeSelector) {
      stickyFooter = _RackInfoBar(
        isOffsetMode: false,
        isRollingMode: false,
        needsDirection: false,
        showResults: true,
        isFromBox: false,
        isKick90Results: true,
        showInsideMiddleOutside: _selectedKickStyle == 'Same Angle 2',
        showKickLandscapeHint: _selectedKickStyle == 'Parallel',
      );
    } else if (_isKick90sMode && _showKickMeasurements && _kickTypeConfirmed &&
        !_showKickBendingMethodCard) {
      stickyFooter = const CollapsibleTipsBar(
        key: ValueKey('rack-kick-measurement-tips'),
        horizontalMargin: 0,
        bottomMargin: 0,
        text: 'On the inside pipe, measure Leg Length from the last coupling to the '
            'wall strut location along the original surface before you make the kick. '
            'That distance is the adjacent side of the kick triangle.\n\n'
            'Measure the marks from the stub end. Mark A locates the 90, '
            'Mark B locates the kick, and Mark C is the cut length.\n\n'
            'Outer pipes need more length. MAX STUB keeps the leg fixed and sets the '
            'stub so the longest pipe fits a 10-ft stick.',
      );
    }

    final screen = Scaffold(
      backgroundColor: kBlack,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: 52 + (_canAdvanceToNextBend ? 58 : 0) + (_canGoBackOneStep ? 54 : 0),
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 2),
            IconButton(
              icon: Icon(widget.restoredProjectName == null
                  ? Icons.home : Icons.arrow_back, color: kLight, size: 24),
              tooltip: widget.restoredProjectName == null ? 'Home' : 'Close reopened rack',
              onPressed: () {
                if (widget.restoredProjectName != null) {
                  Navigator.pop(context);
                  return;
                }
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const MainMenuScreen()),
                  (route) => false,
                );
              },
            ),
            if (_canAdvanceToNextBend) ...[
              SizedBox(
                width: 54,
                child: _MiniArrowButton(
                  label: '⬅',
                  key: const ValueKey('rack-next-bend'),
                  onTap: _advanceToNextBend,
                ),
              ),
              const SizedBox(width: 4),
            ],
            if (_canGoBackOneStep)
              SizedBox(
                width: 54,
                child: _MiniArrowButton(
                  label: '➡',
                  key: const ValueKey('rack-back'),
                  onTap: _goBackOneStep,
                ),
              ),
          ],
        ),
        backgroundColor: const Color(0xFF1F1F1F),
        foregroundColor: kLight,
        centerTitle: false,
        elevation: 0.5,
        title: Transform.translate(
          offset: const Offset(-12, 0),
          child: const FittedBox(fit: BoxFit.scaleDown, child: Text(
            'Rack Builder',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          )),
        ),
        actions: [
          PwFileButton(key: const ValueKey('rack-pw'), saveLabel: 'Save in app', shareLabel: _currentProjectName == null ? null : 'Share '+_currentProjectName!, onSelected: (action) => _handleRackFile(switch (action) {
            PwFileAction.pdf => _RackFileAction.pdf,
            PwFileAction.share => _RackFileAction.share,
            PwFileAction.save => _RackFileAction.save,
            PwFileAction.recall => _RackFileAction.recall,
            PwFileAction.open => _RackFileAction.open,
          })),
          Stack(
            alignment: Alignment.center,
            children: [
              RotationTransition(
                turns: _infoAnimCtrl,
                child: AnimatedBuilder(
                  animation: _infoAnimCtrl,
                  builder: (context, child) {
                    return ShaderMask(
                      shaderCallback: (rect) {
                        return SweepGradient(
                          colors: [
                            (_hubRecentlyUpdated ? Colors.blueAccent : kLight)
                                .withAlpha(0),
                            (_hubRecentlyUpdated ? Colors.blueAccent : kLight)
                                .withAlpha((255 *
                                        (0.2 +
                                            (0.7 *
                                                (0.5 +
                                                    0.5 *
                                                        math.sin(_infoAnimCtrl
                                                                .value *
                                                            2 *
                                                            math.pi)))))
                                    .toInt()),
                            (_hubRecentlyUpdated ? Colors.blueAccent : kLight)
                                .withAlpha(0),
                          ],
                          stops: const [0.0, 0.5, 1.0],
                        ).createShader(rect);
                      },
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: _hubRecentlyUpdated
                                    ? Colors.blueAccent
                                    : kLight,
                                width: 2.0)),
                      ),
                    );
                  },
                ),
              ),
              IconButton(
                icon: Text('H',
                    style: TextStyle(
                        color: _hubRecentlyUpdated ? Colors.blueAccent : kLight,
                        fontSize: 18,
                        fontWeight: FontWeight.w900)),
                onPressed: _toggleProjectHub,
              ),
            ],
          ),
          const SizedBox(width: 4),
          Stack(
            alignment: Alignment.center,
            children: [
              if (!_hasViewedInfo)
                RotationTransition(
                  turns: _infoAnimCtrl,
                  child: AnimatedBuilder(
                    animation: _infoAnimCtrl,
                    builder: (context, child) {
                      return ShaderMask(
                        shaderCallback: (rect) {
                          return SweepGradient(
                            colors: [
                              kLight.withValues(alpha: 0.0),
                              kLight.withValues(
                                  alpha: 0.2 +
                                      (0.7 *
                                          (0.5 +
                                              0.5 *
                                                  math.sin(_infoAnimCtrl.value *
                                                      2 *
                                                      math.pi)))),
                              kLight.withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 0.5, 1.0],
                          ).createShader(rect);
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: kLight, width: 2.0),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.info_outline, color: kLight, size: 24),
                onPressed: () {
                  setState(() => _hasViewedInfo = true);
                  _showInfoDialog();
                },
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: tabletToolBody(context, SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                Column(
                  children: [
                    if (widget.startFromBoxTransition && Navigator.canPop(context))
                      Container(
                        key: const ValueKey('rack-box-layout-handoff'),
                        margin: const EdgeInsets.fromLTRB(6, 4, 6, 4),
                        padding: const EdgeInsets.fromLTRB(12, 0, 8, 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF202024),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white54),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                          Row(children: [
                            const Expanded(child: Text('From Box Layout',
                                style: TextStyle(color: Colors.white,
                                    fontSize: 14, fontWeight: FontWeight.bold))),
                            TextButton.icon(
                              key: const ValueKey('rack-back-to-box-layout'),
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.arrow_back, size: 17),
                              label: const Text('Back to Box Layout',
                                  style: TextStyle(fontSize: 13)),
                              style: TextButton.styleFrom(foregroundColor: Colors.white),
                            ),
                          ]),
                          Text(_isRackBenderExpanded
                              ? 'Your conduit sizes and spacing are carried over. Choose your bender to continue.'
                              : 'Continue building a parallel rack run with your Box Layout conduit sizes and spacing.',
                              style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        ]),
                      ),
                    Expanded(
                      child: _buildRackScrollArea(
                        fillOffsetPicture: pinOffsetResultActions && !_isStraightOffset,
                        bottomPadding: pinOffsetResultActions ? 0 : bottomSafe + 10,
                        content: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_showRackSetupStart && !_isOffsetMode) ...[
                              _buildRackSetupStartScreen(),
                            ] else ...[
                              if (_isOffsetMode && !_showRackResults)
                                Column(
                                  children: [
                                    if (!_showOffsetBendingMethod &&
                                        !_showOffsetGeometryResults) ...[
                                      if (rack.calcMode ==
                                              RackCalcMode.rollingOffset ||
                                          rack.calcMode ==
                                              RackCalcMode
                                                  .parallelRollingOffset)
                                        _RollingInputCard(
                                          distanceCtl: rollingDistanceCtl,
                                          verticalCtl: rollingVerticalCtl,
                                          horizontalCtl: rollingHorizontalCtl,
                                          overallCtl: rollingOverallCtl,
                                          angleCtl: rollingAngleCtl,
                                          onDistanceTap: () =>
                                              _showKeypad(rollingDistanceCtl),
                                          onVerticalTap: () =>
                                              _showKeypad(rollingVerticalCtl),
                                          onHorizontalTap: () =>
                                              _showKeypad(rollingHorizontalCtl),
                                          onOverallTap: () =>
                                              _showKeypad(rollingOverallCtl),
                                          onAngleTap: () =>
                                              _showKeypad(rollingAngleCtl),
                                          activeController: _activeController,
                                          isFullStick: rack.isFullStick,
                                          onFullStickToggle: _setOffsetFullStick,
                                          isExpanded:
                                              _offsetMeasurementsExpanded,
                                          onHeaderTap: () => setState(() =>
                                              _offsetMeasurementsExpanded =
                                                  !_offsetMeasurementsExpanded),
                                          spacingValue: _rackSpacingIsCenterToCenter
                                              ? RackState.inchFmt(math.max(
                                                  0,
                                                  RackState.parseInches(
                                                          runC2C.text) -
                                                      _rackPipeOd(
                                                          _rackDefaultPipeSize)))
                                              : RackState.inchFmt(
                                                  RackState.parseInches(
                                                      runC2C.text)),
                                          c2cValue: _rackSpacingIsCenterToCenter
                                              ? RackState.inchFmt(
                                                  RackState.parseInches(
                                                      runC2C.text))
                                              : RackState.inchFmt((_rackPipeSizes
                                                          .isNotEmpty
                                                      ? _rackPipeOd(_rackPipeSizes.first) /
                                                          2
                                                      : 0.0) +
                                                  RackState.parseInches(
                                                      runC2C.text) +
                                                  (_rackPipeSizes.length > 1
                                                      ? _rackPipeOd(_rackPipeSizes[1]) /
                                                          2
                                                      : (_rackPipeSizes.isNotEmpty
                                                          ? _rackPipeOd(
                                                                  _rackPipeSizes
                                                                      .first) /
                                                              2
                                                          : 0.0))),
                                        )
                                      else
                                        _OffsetInputCard(
                                          heightCtl: offsetHeightCtl,
                                          angleCtl: offsetAngleCtl,
                                          distanceCtl: offsetDistanceCtl,
                                          overallCtl: offsetOverallCtl,
                                          onHeightTap: () =>
                                              _showKeypad(offsetHeightCtl),
                                          onAngleTap: () =>
                                              _showKeypad(offsetAngleCtl),
                                          onDistanceTap: () =>
                                              _showKeypad(offsetDistanceCtl),
                                          onOverallTap: () =>
                                              _showKeypad(offsetOverallCtl),
                                          activeController: _activeController,
                                          isFullStick: rack.isFullStick,
                                          onFullStickToggle: _setOffsetFullStick,
                                          isExpanded:
                                              _offsetMeasurementsExpanded,
                                          onHeaderTap: () => setState(() =>
                                              _offsetMeasurementsExpanded =
                                                  !_offsetMeasurementsExpanded),
                                          spacingValue: _rackSpacingIsCenterToCenter
                                              ? RackState.inchFmt(math.max(
                                                  0,
                                                  RackState.parseInches(
                                                          runC2C.text) -
                                                      _rackPipeOd(
                                                          _rackDefaultPipeSize)))
                                              : RackState.inchFmt(
                                                  RackState.parseInches(
                                                      runC2C.text)),
                                          c2cValue: _rackSpacingIsCenterToCenter
                                              ? RackState.inchFmt(
                                                  RackState.parseInches(
                                                      runC2C.text))
                                              : RackState.inchFmt((_rackPipeSizes
                                                          .isNotEmpty
                                                      ? _rackPipeOd(_rackPipeSizes.first) /
                                                          2
                                                      : 0.0) +
                                                  RackState.parseInches(
                                                      runC2C.text) +
                                                  (_rackPipeSizes.length > 1
                                                      ? _rackPipeOd(_rackPipeSizes[1]) /
                                                          2
                                                      : (_rackPipeSizes.isNotEmpty
                                                          ? _rackPipeOd(
                                                                  _rackPipeSizes
                                                                      .first) /
                                                              2
                                                          : 0.0))),
                                        ),
                                      const SizedBox(height: 8),
                                      _buildBottomButtons(),
                                      const SizedBox(height: 8),
                                      _BeveledButton(
                                        key: _offsetContinueKey,
                                        active: true,
                                        onTap: () {
                          if (rack.isRollingMode) {
                                            _onRollingInputSubmitted();
                                          } else {
                                            _onOffsetInputSubmitted();
                                          }
                                          if (_pendingOffsetMeasurements.isNotEmpty) {
                                            _showKeypad(_pendingOffsetMeasurements.first);
                                            return;
                                          }
                                          if (rack.isRollingMode && rack.offsetDirectionSign != -1 &&
                                              rack.offsetDirectionSign != 1) {
                                            _revealOffsetContinue();
                                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                              content: Text('Choose Left or Right for the rolling offset, then continue.')));
                                            return;
                                          }
                                          if ((rack.isArrowMethod && _offsetShoeMethod == bending_data.BendingMethod.hook) || (!rack.isArrowMethod &&
                                              rack.bendingMethod != bending_data.BendingMethod.centerline &&
                                              rack.bendingMethod != _offsetShoeMethod)) {
                                            rack.setBendingMethod(_offsetShoeMethod, arrow: false);
                                          }
                                          setState(() {
                                            _offsetMeasurementsExpanded = false;
                                            _showOffsetBendingMethod = true;
                                            _hideKeypad();
                                          });
                                        },
                                        child: const Text(
                                          'CONTINUE',
                                          style: TextStyle(
                                            color: kLight,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                    ] else if (_showOffsetBendingMethod) ...[
                                      _buildUniversalBendingMethodCard(),
                                      const SizedBox(height: 12),
                                      _BeveledButton(
                                        active: true,
                                        onTap: () {
                                          setState(() {
                                            _showOffsetBendingMethod = false;
                                            _showOffsetGeometryResults = true;
                                          });
                                        },
                                        child: const Text(
                                          'CONTINUE',
                                          style: TextStyle(
                                            color: kLight,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ] else if (_showOffsetGeometryResults) ...[
                                      _buildOffsetGeometryResultsCard(),
                                      const SizedBox(height: 12),
                                      _BeveledButton(
                                        active: true,
                                        onTap: () {
                                          if (_showRackResults) return;
                                          final label = rack.isRollingMode
                                              ? 'Rolling Offset'
                                              : 'Offset';
                                          rack.addBendSegment(
                                              label,
                                              rack.bendAngle * 2,
                                              rack.isFullStick
                                                  ? 120.0
                                                  : rack.overallLength,
                                              commitId: _resultCommitId,
        savedResult: _captureHubResult(),
                                              multiplier: _rackPipeCount);
                                          _triggerHubFlash();
                                          setState(() {
                                            _showRackResults = true;
                                            _showOffsetInputs = false;
                                            _showRackSetupStart = false;
                                            _lastResultView = rack.isRollingMode
                                                ? _RackResultView.rollingOffset
                                                : _RackResultView.offset;
                                            _lastResultCommitted = true;
                                            _viewingLatestResult = false;
                                            _showOffsetBendingMethod = false;
                                            _showOffsetGeometryResults = false;
                                            _hideKeypad();
                                          });
                                        },
                                        child: const Text(
                                          'CALCULATE',
                                          style: TextStyle(
                                            color: kLight,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                )
                              else if (_isKick90sMode)
                                Column(
                                  children: [
                                    if (_showKickMeasurements) ...[
                                      _SectionContainer(
                                        label: '4. KICK MEASUREMENTS',
                                        children: [
                                          if (_kickHandoffActive && widget.initialKick?.clearanceWarning != null)
                                            Padding(padding: const EdgeInsets.all(8), child: Text('Original standalone bend: ${widget.initialKick!.clearanceWarning}', style: const TextStyle(color: Colors.amber))),
                                          _subHeader(
                                            label: 'Kick Type',
                                            isExpanded: _showKickTypeCard,
                                            onToggle: () {
                                              setState(() {
                                                _showKickTypeCard =
                                                    !_showKickTypeCard;
                                                if (_showKickTypeCard) {
                                                  _kickTypeConfirmed = false;
                                                  _showKickBendingMethodCard =
                                                      false;
                                                }
                                              });
                                            },
                                          ),
                                          if (_showKickTypeCard) ...[
                                            const SizedBox(height: 4),
                                            _buildKickTypeCard(),
                                          ],
                                          if (_kickTypeConfirmed) ...[
                                            const SizedBox(height: 4),
                                            _Kick90RackInputCard(
                                              isExpanded:
                                                  _kickMeasurementsExpanded,
                                              onHeaderTap: () {
                                                setState(() {
                                                  _kickMeasurementsExpanded =
                                                      !_kickMeasurementsExpanded;
                                                });
                                              },
                                              onContinue: () =>
                                                  _continueKickMeasurements(),
                                              onContinueAnyway: () =>
                                                  _continueKickMeasurements(
                                                      allowOverlength: true),
                                              stubCtl: kickStubCtl,
                                              kickHeightCtl: kickHeightCtl,
                                              kickAngleCtl: kickAngleCtl,
                                              kickMatchBendCtl:
                                                  kickMatchBendCtl,
                                              legCtl: kickLegCtl,
                                              spacingCtl: runC2C,
                                              activeController:
                                                  _activeController,
                                              kickMarkMethod:
                                                  rack.bendingMethod,
                                              usesMatchBendInput:
                                                  _kickUsesMatchBendInput,
                                              isCenterToCenter:
                                                  _rackSpacingIsCenterToCenter,
                                              onStubTap: () =>
                                                  _showKeypad(kickStubCtl),
                                              onKickHeightTap: () =>
                                                  _showKeypad(kickHeightCtl),
                                              onKickAngleTap: () =>
                                                  _showKeypad(kickAngleCtl),
                                              onKickMatchBendTap: () =>
                                                  _showKeypad(kickMatchBendCtl),
                                              onUseNotch: () {
                                                setState(() {
                                                  rack.setBendingMethod(
                                                      bending_data
                                                          .BendingMethod.notch);
                                                });
                                              },
                                              onUseCenterline: () {
                                                setState(() {
                                                  rack.setBendingMethod(
                                                      bending_data.BendingMethod
                                                          .centerline);
                                                });
                                              },
                                              onLegTap: () =>
                                                  _showKeypad(kickLegCtl),
                                              onUseMaxStub: _useMaximumKickStub,
                                              longestCutLength:
                                                  _kickInputsReadyForLengthCheck
                                                      ? _kickLongestCutLength
                                                      : 0.0,
                                              longestPipeNumber:
                                                  _kickInputsReadyForLengthCheck
                                                      ? _kickLongestPipeNumber
                                                      : 0,
                                              maxStubCanFit: _maximumKickStub != null,
                                              onSpacingTap: () =>
                                                  _showKeypad(runC2C),
                                              onSpaceBetweenTap: () {
                                                setState(() {
                                                  _rackSpacingIsCenterToCenter =
                                                      false;
                                                });
                                                _sendPipeProgressionOffsetsToRackState();
                                              },
                                              onCenterToCenterTap: () {
                                                setState(() {
                                                  _rackSpacingIsCenterToCenter =
                                                      true;
                                                });
                                                _sendPipeProgressionOffsetsToRackState();
                                              },
                                              isFromBox: rack.isFromBox,
                                              distanceFromBoxCtl:
                                                  distanceFromBoxCtl,
                                              onDistanceFromBoxTap: () =>
                                                  _showKeypad(
                                                      distanceFromBoxCtl),
                                              measureToTop: rack.measureToTop,
                                              onToggleStrut: () => setState(
                                                  () => rack.setMeasureToTop(
                                                      !rack.measureToTop)),
                                            ),
                                          ],
                                          if (_showKickBendingMethodCard) ...[
                                            const SizedBox(height: 4),
                                            _buildKickBendingMethodCard(),
                                            const SizedBox(height: 8),
                                            _BeveledButton(
                                              active: false,
                                              redOutline: true,
                                              subtle: true,
                                              onTap: () {
                                                if (_showKickTypeSelector) return;
                                                if (_selectedRackPipe != 0) {
                                                  _selectedRackPipe = 0;
                                                  _clearRackBenderIfPipeChanged();
                                                }
                                                _currentSet = 0;
                                                rack.select(0);
                                                _applyKickRackInputsToState();
                                                _sendPipeProgressionOffsetsToRackState();
                                                _hideKeypad();
                                                FocusScope.of(context)
                                                    .unfocus();
                                                setState(() {
                                                  _showKickBendingMethodCard =
                                                      false;
                                                  _kickBendingMethodConfirmed =
                                                      false;
                                                  _showKickMeasurements = false;
                                                  _showKickTypeSelector = true;
                                                  _lastResultView =
                                                      _RackResultView.kick90;
                                                  _lastResultCommitted = false;
                                                  _viewingLatestResult = false;
                                                });
                                                _commitVisibleResultIfNeeded();
                                                _startKickResultCycle();
                                              },
                                              child: const Text(
                                                'CALCULATE',
                                                style: TextStyle(
                                                  color: kLight,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      if (!_showKickTypeSelector) ...[
                                        () {
                                          final styleData = kickPreviewConfig[
                                                      _selectedKickStyle]
                                                  ?[_kickVisualVariant] ??
                                              [-12.0, -10.0, 1.0, 1.0];
                                          return _KickStylePictureCard(
                                            selectedKickStyle:
                                                _selectedKickStyle,
                                            selectedPipeIndexInSet:
                                                selectedPipeIndexInSet,
                                            kickDirection: _kickDirection,
                                            assetPath: _kickAssetPath,
                                            variantLabel: _kickInstallationLabel,
                                            labels: labels,
                                            showDots: false,
                                            cardHeight: 210,
                                            imgScaleX: styleData[2],
                                            imgScaleY: styleData[3],
                                            imgYShift: styleData[1],
                                            imgXShift: styleData[0],
                                            onDirectionChanged: (value) {
                                              setState(() {
                                                _kickDirection = value;
                                              });
                                            },
                                            onDotTap: (_) {},
                                          );
                                        }(),
                                        const SizedBox(height: 6),
                                        if (_showKickTypeCard) ...[
                                          _buildKickDirectionRow(),
                                          const SizedBox(height: 8),
                                        ],
                                      ],
                                      if (_showKickTypeCard)
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withAlpha(180),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                              color: const Color(0xFFC8C8C8),
                                              width: 1.2,
                                            ),
                                          ),
                                          child: Text(
                                            'Choose a kick type, then select Kick Up or Down and Turn Left or Right. Compare the preview with your layout, then press Continue.',
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: kLight,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              height: 1.25,
                                            ),
                                          ),
                                        ),
                                    ],
                                    if (_showKickTypeSelector) ...[
                                      _SectionTitleButton(
                                        label: '5. RESULTS',
                                        fontSize: 19,
                                        height: 50,
                                        isActive: true,
                                        onTap: () {},
                                      ),
                                      const SizedBox(height: 4),
                                    ],
                                  ],
                                )
                              else
                                Column(
                                  children: [
                                    if (_isParallel90sMode &&
                                        (!_parallel90ShowResults ||
                                            _showParallel90Measurements)) ...[
                                      _buildParallel90sInputs(),
                                    ],
                                  ],
                                ),
                            ],
                            if (_isParallel90sMode &&
                                _parallel90ShowResults && !_showParallel90Measurements) ...[
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _showParallel90Measurements =
                                          !_showParallel90Measurements;
                                    });
                                  },
                                  child: Text(
                                    _showParallel90Measurements
                                        ? 'Hide Measurements'
                                        : 'Show Measurements',
                                    style: const TextStyle(
                                        color: kLight,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            if (!_showRackSetupStart &&
                                ((_isOffsetMode && _showRackResults) ||
                                    (_isParallel90sMode &&
                                        _parallel90ShowResults) ||
                                    (_isKick90sMode &&
                                        _showKickTypeSelector))) ...[
                              _buildRackPreview(
                                showSizeButtons: false,
                                fitToWidth: true,
                                showSideLabels: true,
                              ),
                              const SizedBox(height: 6),
                              if (measuringEndGuide != null)
                                Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Text(measuringEndGuide,
                                    style: const TextStyle(color: Colors.white70)),
                                ),
                              if (bendClearanceWarning != null)
                                BenderFitNotice(message: bendClearanceWarning,
                                  anglePreview: _isKick90sMode ? _buildRackKickAnglePreview() : null),
                              _MarksCard(
                                markA: markA,
                                markB: markB,
                                shift: selectedPipeIndex <= 0
                                    ? '0'
                                    : RackState.inchFmt(rack
                                        .graduationForPipe(selectedPipeIndex)),
                                cut: cut,
                                isParallel90s: _isParallel90sMode,
                                parallel90Complete: parallel90Complete,
                                rack: rack,
                                panelStraightCuts: _resultWithPanelCuts?.panelStraightCuts,
                              ),
                              if (boxStart?.isBoxTransition == true)
                                _buildBoxStartPreview(boxStart!, showHubButton: true),
                              SizedBox(height: _isOffsetMode ? 8 : 6),
                              if (!(pinOffsetResultActions && !_isStraightOffset))
                                _buildResultPicture(context),
                              if (!pinOffsetResultActions) _buildBendResultActions(),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (pinOffsetResultActions)
                      Padding(
                        padding: EdgeInsets.fromLTRB(2, 0, 2,
                            stickyFooter != null ? 2 : bottomSafe + 8),
                        child: _buildBendResultActions(),
                      ),
                    if (stickyFooter != null)
                      Padding(
                        padding: _isKick90sMode || _isOffsetMode ||
                            (boxStart?.isBoxTransition == true) ||
                            (_isVertical90 && rack.parallel90OnWall && _parallel90ShowResults)
                            ? const EdgeInsets.fromLTRB(spacing, 2, spacing, 6)
                            : const EdgeInsets.fromLTRB(10, 2, 10, 6),
                        child: stickyFooter,
                      ),
                  ],
                ),
                if (_isProjectHubVisible) _buildProjectHub(),
                if (_isNameEntryMode)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          margin: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(220),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: const Color(0xFFC0C0C0), width: 1.5),
                          ),
                          child: Column(
                            children: [
                              const Text('Name Custom Bender',
                                  style: TextStyle(
                                      color: kLight,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                height: 46,
                                alignment: Alignment.centerLeft,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                    color: kBlack,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: Colors.white54, width: 1.2)),
                                child: Text(
                                    _customBenderName.isEmpty
                                        ? 'Enter bender name'
                                        : _customBenderName,
                                    style: TextStyle(
                                        color: _customBenderName.isEmpty
                                            ? Colors.white38
                                            : kLight,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700)),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                      child: _BeveledButton(
                                          onTap: () => setState(() {
                                                _isNameEntryMode = false;
                                                _customBenderName = '';
                                              }),
                                          child: const Text('Cancel',
                                              style: TextStyle(
                                                  color: kLight,
                                                  fontWeight:
                                                      FontWeight.w800)))),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: _BeveledButton(
                                          active: _customBenderName
                                              .trim()
                                              .isNotEmpty,
                                          onTap:
                                              _customBenderName.trim().isEmpty
                                                  ? null
                                                  : _saveCustomBender,
                                          child: const Text('Save',
                                              style: TextStyle(
                                                  color: kLight,
                                                  fontWeight:
                                                      FontWeight.w800)))),
                                ],
                              ),
                            ],
                          ),
                        ),
                        AlphaInputKeypad(onTap: _onNameKeyTap),
                      ],
                    ),
                  ),
                if (_isKeypadVisible)
                  Positioned(
                      bottom: bottomSafe + 5,
                      left: 0,
                      right: 0,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_isAddingStraightSegment &&
                              _activeController == straightRunLengthCtl)
                            Container(
                              color: kBlack,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Custom length  ${_addInchIfMissing(straightRunLengthCtl.text)}',
                                      style: const TextStyle(
                                          color: kLight,
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _cancelStraightLength,
                                    child: const Text('Cancel',
                                        style: TextStyle(color: kLight)),
                                  ),
                                ],
                              ),
                            ),
                          NumericInputKeypad(
                            key: _numericKeypadKey,
                            onTap: _onKeypadTap,
                            lengthOnly: _editingFloorHeight,
                            selectedUnit: _editingFloorHeight
                                ? _floorHeightInput.unit : null,
                          ),
                        ],
                      )),
              ],
            );
          },
        ),
      ), maxWidth: _rackPanelWidth, maxHeight: double.infinity),
    );
    return PopScope<void>(
      canPop: !_reviewingRackSetup,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _reviewingRackSetup) _goBackOneStep();
      },
      child: screen,
    );
  }

  bool get _isStraightOffset => _isOffsetMode && !rack.isRollingMode &&
      (rack.offsetDirectionSign == 0 || rack.offsetDirectionSign == 2);

  bool get _isVertical90 => _isParallel90sMode &&
      (_parallel90Direction == 'up' || _parallel90Direction == 'down');

  int? get _wall90PreviewInsidePipe {
    if (!_isVertical90) return null;
    final saved = widget.savedResult;
    if (saved != null) return int.tryParse(saved.settings['wall90InsidePipe'] ?? '');
    return rack.parallel90OnWall ? rack.parallel90InsidePipeIndex : null;
  }

  Widget _buildWall90Preview(int inside, Widget markingPicture) {
    final down = _parallel90Direction == 'down';
    final direction = down ? 'Down' : 'Up';
    final photo = down ? 'parallel_90s_left.png' : 'parallel_90s_right.png';
    final saved = widget.savedResult;
    final turn = saved == null
        ? rack.parallel90WallFeedDirection
        : saved.settings['wall90FeedDirection'] ?? widget.savedWallFeedDirection;
    final travelsLeft = turn == 'left';
    final distanceFromInside = (rack.selectedPipeIndex - inside).abs();
    final selectedFromInside = distanceFromInside % 3;
    final selectedDot = down ? 2 - selectedFromInside : selectedFromInside;
    // The incoming ends of the three pipes have the same heights when flipped.
    final rowCenters =
        down ? const [.170, .316, .464] : const [.554, .701, .848];
    return Container(
      key: const ValueKey('rack-wall-90-finished-preview'),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFC0C0C0), width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text('Wall 90° $direction · Inside pipe ${inside + 1}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: kLight, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Semantics(
            label: 'Selected pipe ${rack.selectedPipeIndex + 1}',
            child: LayoutBuilder(builder: (context, constraints) {
              const dotGutter = 18.0;
              final width = constraints.maxWidth;
              final height = math.max(1.0, width - dotGutter) * 1119 / 2122;
              final dotX = travelsLeft ? width - dotGutter / 2 : dotGutter / 2;
              return SizedBox(height: height, child: Stack(
                children: [
                  Positioned.fill(
                    left: travelsLeft ? 0 : dotGutter,
                    right: travelsLeft ? dotGutter : 0,
                    child: Transform.flip(
                      flipX: !travelsLeft,
                      child: Image.asset(
                        'assets/images/rack_builder/$photo',
                        key: const ValueKey('rack-wall-90-photo'),
                        fit: BoxFit.contain,
                        semanticLabel: 'Finished wall rack turns ${direction.toLowerCase()}',
                      ),
                    ),
                  ),
                  for (final (slot, center) in rowCenters.indexed)
                    _dotAt(
                      dotX - 5,
                      height * (1 - center) - 5,
                      slot == selectedDot ? kRed : Colors.white38,
                      slot: slot,
                    ),
                ],
              ));
            }),
          ),
          markingPicture,
        ],
      ),
    );
  }

  void _exportToBoxLayout() {
    var exportSpacing = rack.centerToCenterSpacing;
    if (rack.calcMode == RackCalcMode.kick90 &&
        (rack.kick90RackStyle == Kick90RackStyle.sameAngle ||
            rack.kick90RackStyle == Kick90RackStyle.sameStart)) {
      final cosine = math.cos(rack.kickAngle * math.pi / 180);
      if (cosine.abs() > .1) exportSpacing /= cosine;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BoxLayoutModeScreen(
          prePopulatedConduits: rack.allConduits,
          preCalculatedCenterToCenter: exportSpacing,
          preCalculatedCenterMarks: rack.boxCenterMarks,
          prePopulatedStrutDepth: rack.supportDepth,
          showBackButton: true,
        ),
      ),
    );
  }

  bool get _canAdjustRackAllowances => widget.savedResult == null &&
      _isResultVisible && rack.allConduits.isNotEmpty &&
      !_isVertical90 && _panelCutResult == null &&
      rack.canAdjustRigidPipe(rack.current);

  Future<void> _editRackAllowances() async {
    final pipe = rack.current;
    final ends = switch (rack.calcMode) {
      RackCalcMode.kick90 => RigidAllowanceEnds.stubFromLeft,
      RackCalcMode.parallel90 => pipe.measureFromTail
          ? RigidAllowanceEnds.legFromLeft
          : RigidAllowanceEnds.stubFromRight,
      _ => RigidAllowanceEnds.tapeFromRight,
    };
    final result = await showRigidConduitAllowances(context,
      current: pipe.allowances, pipeSize: _rackPipeSizeKey(pipe.size),
      ends: ends,
      isValid: (value) => rack.rigidAllowancesFit(pipe, value));
    if (!mounted || result == null) return;
    if (!rack.setRigidAllowances(pipe, result)) return;
    setState(() => _lastResultCommitted = false);
    _commitVisibleResultIfNeeded();
  }

  Widget _buildBendResultActions() {
    return Padding(
      padding: EdgeInsets.only(top: _isParallel90sMode && rack.isFromBox ? 2 : 8),
      child: Column(children: [
        if (rack.allConduits.isNotEmpty && rack.current.allowanceNeedsReview)
          const Text('Previous allowances do not fit these measurements. Review and re-enter them.', style: TextStyle(color: Colors.amber)),
        if (_canAdjustRackAllowances) ...[
          const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 18), SizedBox(width: 6),
            Expanded(child: Text(rigidCutLengthWarning, style: TextStyle(color: Colors.amber, fontSize: 13))),
          ]),
          const SizedBox(height: 6),
          SizedBox(width: double.infinity, height: 44, child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: rack.current.allowances.isAdjusted ? const Color(0xFF163B20) : const Color(0xFF303033),
              foregroundColor: Colors.white,
              side: BorderSide(color: rack.current.allowances.isAdjusted ? const Color(0xFF4CAF50) : const Color(0xFFC0C0C0)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            onPressed: _editRackAllowances,
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(rack.current.allowances.isAdjusted
                ? 'P${rack.selectedPipeIndex + 1} · Rigid allowances applied · Edit'
                : 'P${rack.selectedPipeIndex + 1} · Rigid cut length adjustments', style: const TextStyle(fontWeight: FontWeight.bold))),
          )),
          const SizedBox(height: 6),
        ],
        Row(
        children: [
          if (_canAdvanceToNextBend) ...[
            Expanded(child: _RackResultButton(
              key: const ValueKey('rack-result-next-bend'),
              label: 'Next Bend', onTap: _advanceToNextBend,
            )),
            const SizedBox(width: 8),
          ],
          Expanded(child: _RackResultButton(
            key: const ValueKey('rack-result-export-box-layout'),
            label: 'Export to\nBox Layout',
            subtitle: 'Optional',
            onTap: _exportToBoxLayout,
          )),
          if (rack.runSequence.isNotEmpty) ...[
            const SizedBox(width: 8),
            Expanded(child: _ExpandRackButton(
              onPressed: () => _openExpandedRackView(
                  startInSideView: _isParallel90sMode && rack.isFromBox),
            )),
          ],
        ],
      ),]),
    );
  }

  Widget _buildRackScrollArea({required Widget content,
      required bool fillOffsetPicture, required double bottomPadding}) {
    if (!fillOffsetPicture) {
      return SingleChildScrollView(controller: _scrollCtl,
          padding: EdgeInsets.fromLTRB(2, 2, 2, bottomPadding), child: content);
    }
    return CustomScrollView(controller: _scrollCtl, slivers: [
      SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 2, 2, 0), child: content)),
      SliverLayoutBuilder(builder: (context, constraints) {
        final width = constraints.crossAxisExtent - 4;
        final minimum = width / (2535 / 1065) + 150;
        final height = math.max(minimum,
            constraints.viewportMainAxisExtent - constraints.precedingScrollExtent);
        return SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: _buildResultPicture(context, cardHeight: height)));
      }),
    ]);
  }

  Widget _buildOffsetResultPicture(BuildContext context, int selectedPhotoPipe,
      {required double height}) {
    final pipe = rack.current;
    final values = [('C', pipe.ol), ('A', pipe.markA), ('B', pipe.markB)];
    final isLeft = rack.offsetDirectionSign == -1;
    return SizedBox(height: height, child: Container(
      key: const ValueKey('rack-result-picture'),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      decoration: BoxDecoration(border: Border.all(color: const Color(0xFFC0C0C0), width: 1.5),
          borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Expanded(child: LayoutBuilder(builder: (context, bounds) {
          final width = math.min(bounds.maxWidth - 14, bounds.maxHeight * (2535 / 1065));
          final photoHeight = width / (2535 / 1065);
          return Center(child: SizedBox(width: width + 14, height: photoHeight,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned(left: 14, right: 0, top: 0, bottom: 0,
                child: Image.asset(_offsetAssetPath,
                  key: const ValueKey('rack-offset-photo'), fit: BoxFit.contain,
                  filterQuality: FilterQuality.high)),
              for (var slot = 0; slot < 3; slot++)
                Positioned(left: 0,
                  top: photoHeight * ((isLeft ? .48 : .14) + slot * .19) - 5,
                  child: Container(key: ValueKey('rack-result-photo-dot-$slot'),
                    width: 10, height: 10,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                      color: selectedPhotoPipe == slot ? kRed : Colors.white38))),
            ])));
        })),
        const SizedBox(height: 8),
        Row(children: [for (final (label, value) in values)
          Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              decoration: BoxDecoration(border: Border.all(color: Colors.white38),
                  borderRadius: BorderRadius.circular(8)),
              child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min,
                children: [Text('$label: ', style: const TextStyle(color: kLight,
                    fontSize: 18, fontWeight: FontWeight.w800)),
                  Text(RackState.inchFmt(value), style: const TextStyle(color: kLight,
                    fontSize: 18, fontWeight: FontWeight.w800))]))),
            const Icon(Icons.arrow_downward, color: kLight, size: 24),
          ])),
        ]),
        SizedBox(height: 28, child: Image.asset('assets/conduits/emt/pipe_5_ol.png',
            key: const ValueKey('rack-offset-measuring-pipe'), width: double.infinity,
            fit: BoxFit.fill, filterQuality: FilterQuality.high)),
        const SizedBox(height: 4),
        _InfoBar(expanded: _showInfo, onMore: () => setState(() => _showInfo = !_showInfo),
            measureFromTail: pipe.measureFromTail),
      ]),
    ));
  }

  Widget _buildResultPicture(BuildContext context, {double? cardHeight}) {
    if (_isStraightOffset) {
      return const SizedBox.shrink();
    }
    if (_isParallel90sMode && rack.isFromBox) {
      return const SizedBox.shrink();
    }
    final mq = MediaQuery.of(context);
    final pictureWidth = usesTabletLayout(context)
        ? math.min(mq.size.width, _rackPanelWidth)
        : mq.size.width;
    final conduit = rack.current;
    final panelCut = _selectedPanelCut;
    final markFromTail = panelCut?.measureFromTail ?? conduit.measureFromTail;
    final markA = RackState.inchFmt(panelCut?.markA ?? conduit.markA);
    final markB = RackState.inchFmt(conduit.markB);
    final cut = RackState.inchFmt(panelCut?.markC ?? conduit.ol);
    final selectedPipe = rack.selectedPipeIndex;
    // Keep a full final group where possible: on five pipes the last photo
    // shows P3–P5, rather than P4–P6 with a nonexistent outside pipe.
    final offsetPhotoStart = math.min((selectedPipe ~/ 3) * 3,
        math.max(0, rack.allConduits.length - 3));
    final offsetPhotoCount = math.min(3, rack.allConduits.length);
    if (_isOffsetMode) {
      final indexInPhoto = selectedPipe - offsetPhotoStart;
      final selectedPhotoPipe = offsetPhotoCount == 1 ? 1
          : offsetPhotoCount == 2 ? indexInPhoto * 2 : indexInPhoto;
      // The top photo pipe is P1. Rolling keeps it at the right of the strut;
      // its marks are longest for Left and shortest for Right.
      return _buildOffsetResultPicture(context, selectedPhotoPipe,
          height: cardHeight ?? (pictureWidth - 4) / (2535 / 1065) + 150);
    }
    final selectedPhotoPipe = selectedPipe % 3;
    final inside = _wall90PreviewInsidePipe;
    final markingPicture = SizedBox(
                                height: inside != null
                                    ? math.max(96.0, (pictureWidth - 36) * .24)
                                    : (_isVertical90 ? 0.5 : 1.0) * math.max(
                                  (pictureWidth - 20) * (designH / designW),
                                  mq.size.height *
                                      (_isKick90sMode
                                          ? (kickResultCardHeightFractions[
                                                      _selectedKickStyle]
                                                  ?[_kickVisualVariant] ??
                                              resultsCardHeightViewportFraction)
                                          : resultsCardHeightViewportFraction),
                                ),
                                child: Container(
                                  key: const ValueKey('rack-result-picture'),
                                  decoration: inside != null ? null : BoxDecoration(
                                    border: Border.all(
                                        color: const Color(0xFFC0C0C0),
                                        width: 1.5),
                                    borderRadius: BorderRadius.circular(12.0),
                                  ),
                                  child: LayoutBuilder(
                                    builder: (context, c) {
                                      final scale = (c.maxWidth / designW);
                                      final canvasW = designW * scale;
                                      final canvasH = designH * scale;
                                      double sx(double x) => x * scale;
                                      double sy(double y) => y * scale;
                                      double mainY = 0, mainScale = 1.0;
                                      double mainScaleY = 1.0;
                                      double dotPosX = 0;
                                      double dotPosX2 = 0;
                                      double dotPosX3 = 0;
                                      double dY1 = 0, dY2 = 0, dY3 = 0;
                                      String currentAsset = '';
                                      final styleData =
                                          kickResultsConfig[_selectedKickStyle]
                                                  ?[_kickVisualVariant] ??
                                              [
                                                -12.0,
                                                -150.0,
                                                1.0,
                                                1.0,
                                                100.0,
                                                1050.0,
                                                1800.0,
                                                1880.0,
                                                565.0,
                                                410.0,
                                                260.0
                                              ];
                                      double currentXShift =
                                          styleData[kickImageXIndex];
                                      double currentYShift =
                                          styleData[kickImageYIndex];
                                      double currentScaleX =
                                          styleData[kickImageScaleXIndex];
                                      double currentScaleY =
                                          styleData[kickImageScaleYIndex];
                                      if (_isParallel90sMode) {
                                        final bool isLeft =
                                            _parallel90Direction == 'left';
                                        mainY = isLeft
                                            ? p90MainYShift_Left
                                            : p90MainYShift_Right;
                                        mainScale = isLeft
                                            ? p90MainScale_Left
                                            : p90MainScale_Right;
                                        mainScaleY = isLeft
                                            ? p90MainScaleY_Left
                                            : p90MainScaleY_Right;
                                        dotPosX = isLeft
                                            ? p90DotX_Left
                                            : p90DotX_Right;
                                        dotPosX2 = dotPosX;
                                        dotPosX3 = dotPosX;
                                        dY1 = isLeft
                                            ? p90DotY1_Left
                                            : p90DotY1_Right;
                                        dY2 = isLeft
                                            ? p90DotY2_Left
                                            : p90DotY2_Right;
                                        dY3 = isLeft
                                            ? p90DotY3_Left
                                            : p90DotY3_Right;
                                        currentAsset = _parallel90AssetPath;
                                      } else if (_isOffsetMode) {
                                        if (rack.offsetDirectionSign == -1) {
                                          mainY = offMainY_Left;
                                        } else if (rack.offsetDirectionSign ==
                                            1) {
                                          mainY = offMainY_Right;
                                        } else if (rack.offsetDirectionSign ==
                                            2) {
                                          mainY = offMainY_Down;
                                        } else {
                                          mainY = offMainY_Up;
                                        }
                                        mainScale = offsetMainScale;
                                        mainScaleY = offsetMainScale;
                                        final bool isLeft =
                                            rack.offsetDirectionSign == -1;
                                        dotPosX = isLeft
                                            ? offDotX_Left
                                            : offDotX_Right;
                                        dotPosX2 = dotPosX;
                                        dotPosX3 = dotPosX;
                                        dY1 = isLeft
                                            ? offDotY1_Left
                                            : offDotY1_Right;
                                        dY2 = isLeft
                                            ? offDotY2_Left
                                            : offDotY2_Right;
                                        dY3 = isLeft
                                            ? offDotY3_Left
                                            : offDotY3_Right;
                                        currentAsset = _offsetAssetPath;
                                      } else if (_isKick90sMode) {
                                        mainY = currentYShift;
                                        mainScale = 1.0;
                                        final bool dotsAreHorizontal =
                                            kickDotsHorizontal[
                                                        _selectedKickStyle]
                                                    ?[_kickVisualVariant] ??
                                                false;
                                        if (dotsAreHorizontal) {
                                          final dots =
                                              kickHorizontalDotPositions[
                                                          _selectedKickStyle]
                                                      ?[_kickVisualVariant] ??
                                                  const [
                                                    260.0,
                                                    900.0,
                                                    650.0,
                                                    900.0,
                                                    1400.0,
                                                    900.0
                                                  ];
                                          dotPosX = dots[0];
                                          dY1 = dots[1];
                                          dotPosX2 = dots[2];
                                          dY2 = dots[3];
                                          dotPosX3 = dots[4];
                                          dY3 = dots[5];
                                        } else {
                                          dotPosX = styleData[kickDotXIndex];
                                          dotPosX2 = dotPosX;
                                          dotPosX3 = dotPosX;
                                          dY1 = styleData[kickDotY1Index];
                                          dY2 = styleData[kickDotY2Index];
                                          dY3 = styleData[kickDotY3Index];
                                        }
                                        currentAsset = _kickAssetPath ?? '';
                                      }
                                      currentAsset = widget.savedResult?.settings['asset'] ?? currentAsset;
                                      int visualPipeIndex(int visualIndex) {
                                        // Parallel 90 dots are supplied below
                                        // in photograph order (top = 2,
                                        // middle = 1, bottom = 0). The left
                                        // photograph already follows that
                                        // order, so reversing it again makes
                                        // P1 select the outside pipe.
                                        if (_isParallel90sMode &&
                                            _parallel90Direction == 'right')
                                          return 2 - visualIndex;
                                        if (_isOffsetMode &&
                                            rack.offsetDirectionSign == -1)
                                          return 2 - visualIndex;
                                        if (_isKick90sMode) {
                                          final reverseForPicture =
                                              kickReversePipeOrder[
                                                      _selectedKickStyle]
                                                  ?[_kickVisualVariant];
                                          if (reverseForPicture != null) {
                                            return reverseForPicture
                                                ? 2 - visualIndex
                                                : visualIndex;
                                          }
                                        }
                                        if (_isKick90sMode &&
                                            _selectedKickStyle ==
                                                'Same Angle' &&
                                            _kickDirection == 'right')
                                          return 2 - visualIndex;
                                        if (_isKick90sMode &&
                                            _kickDirection == 'left')
                                          return 2 - visualIndex;
                                        return visualIndex;
                                      }

                                      Color dotColorForVisual(int visualIndex) {
                                        return selectedPhotoPipe ==
                                                visualPipeIndex(visualIndex)
                                            ? kRed
                                            : Colors.white38;
                                      }

                                      return Stack(
                                        clipBehavior: Clip.hardEdge,
                                        children: <Widget>[
                                          Positioned.fill(
                                            child: Stack(children: [
                                          if (!_isVertical90 && widget.savedResult != null && currentAsset.isEmpty && !_isKick90sMode)
                                            const Positioned.fill(child: Center(child: Text('No photograph available for this saved direction.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)))),
                                          if (_isKick90sMode &&
                                              currentAsset.isEmpty)
                                            Positioned.fill(
                                              child: _MissingKickPhoto(
                                                style: _selectedKickStyle,
                                                variantLabel: _kickInstallationLabel,
                                              ),
                                            ),
                                          if (!_isVertical90 && !(_isKick90sMode &&
                                              currentAsset.isEmpty))
                                            Positioned(
                                              left: sx(20.0 +
                                                  (_isParallel90sMode
                                                      ? (_parallel90Direction ==
                                                              'left'
                                                          ? p90MainXShift_Left
                                                          : p90MainXShift_Right)
                                                      : 0.0)),
                                              bottom: sy(mainY),
                                              width: canvasW,
                                              height: canvasH,
                                              child: currentAsset.isEmpty
                                                  ? const SizedBox.shrink()
                                                  : _isKick90sMode
                                                      ? Center(
                                                          child: Transform
                                                              .translate(
                                                            offset: Offset(
                                                                sx(currentXShift),
                                                                0),
                                                            child: Transform(
                                                              alignment:
                                                                  Alignment
                                                                      .center,
                                                              transform: Matrix4
                                                                  .diagonal3Values(
                                                                      currentScaleX,
                                                                      currentScaleY,
                                                                      1.0),
                                                              child:
                                                                  Image.asset(
                                                                currentAsset,
                                                                fit: BoxFit
                                                                    .contain,
                                                                filterQuality:
                                                                    FilterQuality
                                                                        .high,
                                                              ),
                                                            ),
                                                          ),
                                                        )
                                                      : Transform(
                                                          alignment:
                                                              Alignment.center,
                                                          transform: Matrix4
                                                              .diagonal3Values(
                                                                  mainScale,
                                                                  mainScaleY,
                                                                  1.0),
                                                          child: Image.asset(
                                                            currentAsset,
                                                            fit: BoxFit.fill,
                                                            filterQuality:
                                                                FilterQuality
                                                                    .high,
                                                          ),
                                                        ),
                                            ),
                                          if (!_isVertical90 && !(_isKick90sMode &&
                                              currentAsset.isEmpty)) ...[
                                            _dotAt(
                                                sx(dotPosX),
                                                sy(dY1),
                                                dotColorForVisual(
                                                    _isKick90sMode ? 0 : 2),
                                                slot: 0),
                                            _dotAt(sx(dotPosX2), sy(dY2),
                                                dotColorForVisual(1), slot: 1),
                                            _dotAt(
                                                sx(dotPosX3),
                                                sy(dY3),
                                                dotColorForVisual(
                                                    _isKick90sMode ? 2 : 0),
                                                slot: 2),
                                          ],
                                          Positioned(
                                            left: sx(bottomPipePaddingX),
                                            bottom: sy(bottomPipeGlue),
                                            width: sx(designW -
                                                (bottomPipePaddingX * 2)),
                                            height: sy(80),
                                            child: Image.asset(
                                              'assets/conduits/emt/pipe_5_ol.png',
                                              fit: BoxFit.fill,
                                              filterQuality: FilterQuality.high,
                                            ),
                                          ),
                                          () {
                                            double pA, pB, pC;
                                            if (_isParallel90sMode) {
                                              final markFromLeg = markFromTail;
                                              final p90MarkBottom =
                                                  _parallel90Direction == 'left'
                                                      ? p90BottomMarkGlue_Left
                                                      : p90BottomMarkGlue_Right;
                                              pA = markFromLeg
                                                  ? sx(p90MarkA_Left_X)
                                                  : sx(p90MarkA_Right_X);
                                              pC = markFromLeg
                                                  ? sx(p90MarkC_Right_X)
                                                  : sx(p90MarkC_Left_X);
                                              return Stack(
                                                children: [
                                                  _downMarkAtBottom(
                                                      pA,
                                                      sy(p90MarkBottom),
                                                      'A',
                                                      markA),
                                                  _downMarkAtBottom(
                                                      pC,
                                                      sy(p90MarkBottom),
                                                      'C',
                                                      cut),
                                                ],
                                              );
                                            } else if (_isKick90sMode) {
                                              return Stack(
                                                children: [
                                                  _downMarkAtBottom(
                                                      sx(styleData[
                                                          kickMarkAIndex]),
                                                      sy(bottomMarkGlue),
                                                      'A',
                                                      markA,
                                                      centerOnX: true),
                                                  _downMarkAtBottom(
                                                      sx(styleData[
                                                          kickMarkBIndex]),
                                                      sy(bottomMarkGlue),
                                                      'B',
                                                      markB,
                                                      centerOnX: true,
                                                      valueColor: _kickEndFit(rack).color),
                                                  _downMarkAtBottom(
                                                      sx(styleData[
                                                          kickMarkCIndex]),
                                                      sy(bottomMarkGlue),
                                                      'C',
                                                      cut,
                                                      centerOnX: true),
                                                ],
                                              );
                                            } else {
                                              final bool isLeft =
                                                  rack.offsetDirectionSign ==
                                                      -1;
                                              double pC = sx(isLeft
                                                  ? offMarkC_Left_X
                                                  : offMarkC_Right_X);
                                              double pA = sx(isLeft
                                                  ? offMarkA_Left_X
                                                  : offMarkA_Right_X);
                                              double pB = sx(isLeft
                                                  ? offMarkB_Left_X
                                                  : offMarkB_Right_X);
                                              return Stack(
                                                children: [
                                                  _downMarkAtBottom(
                                                      pC,
                                                      sy(bottomMarkGlue),
                                                      'C',
                                                      cut),
                                                  _downMarkAtBottom(
                                                      pA,
                                                      sy(bottomMarkGlue),
                                                      'A',
                                                      markA),
                                                  _downMarkAtBottom(
                                                      pB,
                                                      sy(bottomMarkGlue),
                                                      'B',
                                                      markB),
                                                ],
                                              );
                                            }
                                          }(),
                                            ]),
                                          ),
                                          Positioned(
                                            left: 0,
                                            right: 0,
                                            bottom: sy(bottomMeasureTextGlue),
                                            child: _InfoBar(
                                              expanded: _showInfo,
                                              onMore: () => setState(
                                                  () => _showInfo = !_showInfo),
                                              measureFromTail: markFromTail,
                                              showOnLeftOverride:
                                                  _isKick90sMode ? true : null,
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                              );
    return inside == null ? markingPicture : _buildWall90Preview(inside, markingPicture);
  }

  SavedBendResult _captureHubResult({List<double> riserCuts = const [],
      double? panelEntryHeight, double? panelBentDrop,
      List<double> panelStraightCuts = const []}) =>
      rack.captureResult({
    'view': _isParallel90sMode ? 'parallel90' : (_isKick90sMode ? 'kick90' : 'offset'),
    if (_isVertical90 && rack.parallel90OnWall)
      'wall90InsidePipe': '${rack.parallel90InsidePipeIndex}',
    if (rack.parallel90WallFeedDirection case final turn?
        when _isVertical90 && rack.parallel90OnWall)
      'wall90FeedDirection': turn,
    if (panelEntryHeight != null) 'panelEntryAboveFloor': '$panelEntryHeight',
    'style': _selectedKickStyle,
    if (_isKick90sMode && _kickMaxStubActive) 'kickMaxStub': 'true',
    'kickDirection': _isKick90sMode && _usesTopViewKick
        ? _kickPlanDirection : _kickDirection,
    'kickVertical': _kickVerticalDirection,
    if (_isKick90sMode && _usesTopViewKick) ...{
      'kickTurnArrow': _kickDirection,
      'kickVerticalTurn': _kickOutletDirection,
    },
    'asset': _isParallel90sMode ? _parallel90AssetPath :
        (_isKick90sMode ? (_kickAssetPath ?? '') : _offsetAssetPath),
    'spacingMode': _rackSpacingIsCenterToCenter ? 'Center to center' : 'Space between',
    'enteredSpacing': runC2C.text,
    'strutLength': strutLengthCtl.text,
    if (_isParallel90sMode && rack.isFromBox) ...{
      if (_boxToStrutTop case final rise?) ...{
        'boxToRack': '${_calculateStartingPointStub()}',
        'boxRackReference': 'Top of rack',
        'boxToStrut': '${rise - (rack.floorStrutToTop ? 0 : rack.supportDepth)}',
        'boxStrutReference': rack.floorStrutToTop ? 'Top of strut' : 'Bottom of strut',
        'strutAboveFloor': '${rack.startingRackAboveFloor!}',
      } else ...{
        'boxToRack': '${rack.distanceFromBox}',
        'boxRackReference': rack.measureToTop ? 'Top of rack' : 'Bottom of rack',
      },
      'boxSupportDepth': '${rack.supportDepth}',
      if (riserCuts.isNotEmpty) 'boxRiserCuts': riserCuts.join(','),
    },
    if (_isKick90sMode && _kickHandoffActive && widget.initialKick?.clearanceWarning != null)
      'sourceClearanceWarning': widget.initialKick!.clearanceWarning!,
  }, panelBentDrop: panelBentDrop, panelStraightCuts: panelStraightCuts);

  String _boxStartMarksTip(RunSegment stage) {
    const meaning = 'Mark A locates the 90 and Mark C gives the cut length.';
    final pipes = stage.savedResult?.pipes ?? const [];
    if (pipes.length == 1) {
      return 'Use the shown Mark A and Mark C for this conduit. $meaning';
    }
    if (stage.hasMatchingBoxStartMarks) {
      return 'Same Mark A and Mark C for all conduits. $meaning';
    }
    return 'Tap a pipe in the rack strip to see its marks. $meaning';
  }

  Widget _buildBoxStartPreview(RunSegment stage, {bool showHubButton = false}) {
    final profile = RackBoxStartPainter.fromStage(rack, stage);
    final settings = stage.savedResult?.settings;
    final boxToRack = double.tryParse(settings?['boxToStrut'] ?? settings?['boxToRack'] ?? '');
    final depth = double.tryParse(settings?['boxSupportDepth'] ?? '');
    final strutReference = settings?['boxStrutReference'];
    final reference = strutReference ?? settings?['boxRackReference'];
    final boxHeight = rack.startingBoxAboveFloor;
    final strutHeight = double.tryParse(settings?['strutAboveFloor'] ?? '') ??
        (strutReference != null && boxHeight != null && boxToRack != null
            ? boxHeight + boxToRack : null);
    final pipes = stage.savedResult?.pipes;
    final selected = pipes != null && pipes.isNotEmpty
        ? pipes[rack.selectedPipeIndex.clamp(0, pipes.length - 1)]
        : null;
    final sameMarks = stage.hasMatchingBoxStartMarks;

    return _BoxStartPreview(
      profile: profile,
      boxToRack: boxToRack != null && boxToRack > 0 ? boxToRack : profile.rise,
      reference: boxToRack != null && boxToRack > 0
          ? reference
          : null,
      supportDepth: depth,
      floorMeasurement: strutReference != null && strutHeight != null
          ? 'Finished floor to ${strutReference.toLowerCase()} ${RackState.feetInchFmt(strutHeight)}'
          : null,
      riserCuts: stage.riserCuts,
      markA: selected == null ? null : RackState.inchFmt(selected.markA),
      markC: selected == null ? null : RackState.inchFmt(selected.markC),
      sameMarks: sameMarks,
      onOpenHub: showHubButton
          ? () => _toggleProjectHub(expandStage: stage.id)
          : null,
    );
  }

  void _openSavedResult(SavedBendResult saved) {
    final stageIndex = rack.runSequence.indexWhere((stage) => stage.savedResult == saved);
    final wallFeed = saved.settings.containsKey('wall90InsidePipe')
        ? rack.wallKickBeforeStage(stageIndex)?.wallKickTurn : null;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
      ChangeNotifierProvider(create: (_) => RackState.fromSavedResult(saved),
        child: RackBuilderScreen(savedResult: saved, savedWallFeedDirection: wallFeed))));
  }

  Widget _buildSavedResults(BuildContext context) {
    final saved = widget.savedResult!;
    final pipe = saved.pipes[rack.selectedPipeIndex];
    // Derive the finished length from this snapshot, never the current bend.
    final finishedOffsetLength = _isOffsetMode && saved.settings['fullStick'] == 'true'
        ? bending_data.calculateOffsetLayout(
            verticalOffset: saved.inputs['Offset height']!,
            horizontalRoll: saved.mode.toLowerCase().contains('rolling')
                ? saved.inputs['Horizontal roll']! : 0,
            angleDeg: saved.inputs['Bend angle']!,
            distanceToObstruction: saved.inputs['Distance']!,
            requestedFinishedOverallLength: 0,
            layoutDirection: saved.settings['layout'] == 'towardObstruction'
                ? bending_data.OffsetLayoutDirection.towardObstruction
                : bending_data.OffsetLayoutDirection.pastObstruction,
            useFullStick: true,
            stockLength: pipe.markC,
          ).finishedOverallLength
        : saved.inputs['Overall length'];
    final title = _isParallel90sMode ? 'Parallel 90' :
        (_isKick90sMode ? 'Kick 90 — $_selectedKickStyle' :
          (saved.mode.toLowerCase().contains('rolling') ? 'Rolling Offset' : 'Offset'));
    final inputKeys = _isParallel90sMode ? ['Stub', 'Leg'] :
        (_isKick90sMode ? ['Kick stub', 'Kick leg', 'Kick height', 'Kick angle', 'Match bend distance'] :
          ['Distance', 'Offset height', if (saved.mode.toLowerCase().contains('rolling')) 'Horizontal roll', 'Overall length', 'Bend angle']);
    return Scaffold(
      backgroundColor: kBlack,
      appBar: AppBar(title: Text('Saved $title'), backgroundColor: kBlack),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(10), children: [
        const Text('Saved results • Read-only', style: TextStyle(color: Colors.white70)),
        if (saved.settings['needsReview'] case final review?)
          Padding(padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(review, style: const TextStyle(color: Colors.amber, fontSize: 16))),
        if ((rack.calcMode == RackCalcMode.kick90 ? rack.kickFitWarningSummary :
            saved.settings['benderFitWarning']) case final warning?)
          BenderFitNotice(message: warning),
        if (rack.kickFitWarningSummary == null && saved.settings['kickClearanceWarning'] == null && saved.settings['sourceClearanceWarning'] != null)
          Text('Original standalone bend: ${saved.settings['sourceClearanceWarning']}', style: const TextStyle(color: Colors.amber)),
        Wrap(spacing: 8, children: List.generate(saved.pipes.length, (i) => ChoiceChip(
          label: Text('Pipe ${i + 1}'), selected: rack.selectedPipeIndex == i,
          onSelected: (_) => setState(() { rack.select(i); _selectedRackPipe = i; _currentSet = i ~/ 3; }),
        ))),
        _hubDetailRow('Pipe ${rack.selectedPipeIndex + 1}', '${pipe.size} ${pipe.conduitType.toUpperCase()}'),
        if (saved.settings['parallel90ClearanceWarning'] case final warning?)
          Text(warning, style: const TextStyle(color: Colors.amber)),
        if (rack.parallel90MeasuringEndGuide case final guide?)
          Text(guide, style: const TextStyle(color: Colors.white70)),
        _hubDetailRow('Mark A', RackState.inchFmt(pipe.markA)),
        if (!_isParallel90sMode) _hubDetailRow('Mark B', RackState.inchFmt(pipe.markB),
          valueColor: _kickEndFit(rack).color),
        _hubDetailRow('Mark C / Cut', RackState.inchFmt(pipe.markC),
          valueColor: pipe.markC > 120 + 1e-8 ? Colors.redAccent : null),
        if (_kickEndFit(rack).color != null)
          _hubDetailRow('Straight after kick', _kickTailLabel(_kickEndFit(rack).tail!),
            valueColor: _kickEndFit(rack).color),
        if (saved.settings.containsKey('panelEntryAboveFloor') ||
            saved.panelStraightCuts.isNotEmpty)
          _hubDetailRow('Straight Pipe After 90',
              _formatPanelStraightCuts(saved.panelStraightCuts)),
        if (saved.settings['boxRiserCuts'] case final cuts?)
          _hubDetailRow('Straight riser cuts, from box up',
              cuts.split(',').map(double.parse).map(RackState.inchFmt).join(' + ')),
        // The same picture/mark renderer as the active calculator, with frozen data.
        _buildResultPicture(context),
        const SizedBox(height: 12),
        _hubDetailRow('Bender', pipe.bender ?? 'Custom / unspecified'),
        _hubDetailRow('Method', saved.settings['arrow'] == 'true' ? 'Arrow' : saved.settings['method']!),
        _hubDetailRow('Orientation', saved.settings['reverse'] == 'true' ? 'Reverse' : 'Forward'),
        _hubDetailRow('Direction', _isKick90sMode ? _kickInstallationLabel :
          (_isParallel90sMode ? saved.settings['direction']! : const {'-1': 'Left', '0': 'Up', '1': 'Right', '2': 'Down'}[saved.settings['offsetDirection']] ?? 'Unspecified')),
        if (_isOffsetMode) _hubDetailRow('Layout', saved.settings['layout'] == 'towardObstruction' ? 'Toward obstruction' : 'Past obstruction'),
        _hubDetailRow(saved.settings['spacingMode']!, saved.settings['enteredSpacing']!),
        for (final key in inputKeys) _hubDetailRow(key,
          key.toLowerCase().contains('angle') ? '${saved.inputs[key]}°' : RackState.inchFmt(
              key == 'Overall length' ? finishedOffsetLength! : saved.inputs[key]!)),
        const SizedBox(height: 12),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: kLight,
            side: const BorderSide(color: Color(0xFF8C8C8C)),
          ),
          onPressed: () => Navigator.pop(context),
          child: const Text('BACK TO HUB'),
        ),
      ])),
    );
  }

  Widget _dotAt(double x, double bottom, Color color, {required int slot}) => Positioned(
        left: x,
        bottom: bottom,
        child: Container(
          key: ValueKey('rack-result-photo-dot-$slot'),
          width: 10,
          height: 10,
          decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(color: Colors.black54, blurRadius: 4)
              ]),
        ),
      );

  Widget _downMarkAtBottom(
          double x, double bottomDist, String label, String value,
          {bool centerOnX = false, Color? valueColor}) =>
      Positioned(
        left: x,
        bottom: bottomDist,
        child: FractionalTranslation(
          translation: Offset(centerOnX ? -0.5 : 0.0, 0.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: const Color.fromRGBO(0, 0, 0, 0.9),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white54, width: 1),
                    boxShadow: const [
                      BoxShadow(
                          color: Colors.black54, blurRadius: 4, spreadRadius: 1)
                    ]),
                child: Row(
                  children: [
                    Text('$label: ',
                        style: const TextStyle(
                            color: Color(0xFFE0E0E0),
                            fontWeight: FontWeight.w600,
                            fontSize: 12)),
                    Text(value,
                        style: TextStyle(
                            color: valueColor ?? kLight,
                            fontWeight: FontWeight.w800,
                            fontSize: 15)),
                  ],
                ),
              ),
              const SizedBox(height: 0),
              const RotatedBox(
                quarterTurns: 1,
                child: Text("➜",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      );
}

class _MiniArrowButton extends StatelessWidget {
  const _MiniArrowButton({
    super.key,
    required this.label,
    this.onTap,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 54,
        height: 40,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF8A1010),
              Color(0xFFD12A2A),
            ],
          ),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: const Color(0xFFC8C8C8),
            width: 1.1,
          ),
        ),
        child: Center(
          child: Transform.scale(
            scaleX: label == '⬅' ? -1 : 1,
            child: const Text(
              "➜",
              style: TextStyle(
                color: kLight,
                fontSize: 28,
                fontWeight: FontWeight.w900,
                height: 1.0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloorHeightInput {
  final double? current;
  String _feet = '';
  String _inches = '';
  String _fraction = '';
  bool _editingFeet;
  bool hasEdited = false;

  _FloorHeightInput(this.current, {required bool startInFeet})
      : _editingFeet = startInFeet {
    final current = this.current;
    if (current == null) return;
    final sixteenths = (current * 16).round();
    final feet = sixteenths ~/ 192;
    if (feet > 0) _feet = feet.toString();
    final inches = RackState.inchFmt((sixteenths % 192) / 16, addInchMark: false);
    final parts = inches.split(' ');
    if (parts.first.contains('/')) {
      _fraction = parts.first;
    } else {
      if (parts.first != '0' || feet == 0) _inches = parts.first;
      if (parts.length == 2) _fraction = parts.last;
    }
  }

  String get unit => _editingFeet ? 'FT' : 'IN';
  String get inchText => [_inches, _fraction].where((part) => part.isNotEmpty).join(' ');
  String get display => [
    if (_editingFeet || _feet.isNotEmpty) "${_feet.isEmpty ? '0' : _feet}'",
    if (!_editingFeet || inchText.isNotEmpty) '${inchText.isEmpty ? '0' : inchText}"',
  ].join(' ');

  double? get height {
    if (!hasEdited) return current;
    if (_feet.isEmpty && inchText.isEmpty) return null;
    return (double.tryParse(_feet) ?? 0) * 12 + RackState.parseInches(inchText);
  }

  void press(String key) {
    if (key == 'IN' || key == 'FT') {
      _editingFeet = key == 'FT';
      return;
    }
    if (!hasEdited && key != '⌫') {
      _feet = '';
      _inches = '';
      _fraction = '';
    }
    hasEdited = true;
    if (key.contains('/')) {
      _editingFeet = false;
      _fraction = key;
    } else if (key == '⌫') {
      if (_feet.isNotEmpty && (_editingFeet || inchText.isEmpty)) {
        _feet = _feet.substring(0, _feet.length - 1);
        _editingFeet = true;
      } else if (_fraction.isNotEmpty) {
        _fraction = '';
        _editingFeet = false;
      } else if (_inches.isNotEmpty) {
        _inches = _inches.substring(0, _inches.length - 1);
        _editingFeet = false;
      }
    } else if (_editingFeet) {
      _feet += key;
    } else {
      _inches += key;
    }
  }
}

class _BeveledButton extends StatelessWidget {
  const _BeveledButton({
    super.key,
    this.active = false,
    this.redOutline = false,
    this.greenOutline = false,
    this.subtle = false,
    this.primary = false, // High contrast Primary style
    required this.onTap,
    required this.child,
    this.height = 45,
    this.width,
  });

  final bool active;
  final VoidCallback? onTap;
  final Widget child;
  final bool redOutline;
  final bool greenOutline;
  final bool subtle;
  final bool primary;
  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;

    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        gradient: active
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF8A1010), Color(0xFFC82828)],
              )
            : primary
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF333333), Color(0xFF111111)],
                  )
                : subtle
                    ? null
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: enabled
                            ? const [Color(0xFF454548), Color(0xFF2B2D2D)]
                            : [Colors.grey.shade800, Colors.grey.shade900],
                      ),
        color: subtle && !active ? Colors.transparent : null,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: greenOutline ? kGreen : redOutline
              ? kRed
              : primary
                  ? const Color(0xFFE0E0E0) // Bright Silver for Pop
                  : subtle
                      ? Colors.white38
                      : const Color(0xFF8C8C8C),
          width: (greenOutline || redOutline || primary) ? 1.7 : 0.9,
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

class _SectionTitleButton extends StatelessWidget {
  const _SectionTitleButton({
    required this.label,
    this.onTap,
    this.onReset,
    this.isActive = false,
    this.isCheckmark = false,
    this.height = 44,
    this.fontSize = 15,
  });

  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onReset;
  final bool isActive;
  final bool isCheckmark;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = onTap != null;

    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isActive
              ? const [Color(0xFF8A1010), Color(0xFFD12A2A)]
              : (isEnabled
                  ? const [Color(0xFF4E4E52), Color(0xFF2C3030)]
                  : [Colors.grey.shade800, Colors.grey.shade900]),
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF9E9E9E),
          width: 1.1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                ),
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                          width:
                              36), // Balanced spacer for Reset button on right
                      Expanded(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:
                                isEnabled ? Colors.white : Colors.grey.shade500,
                            fontSize: fontSize,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (isCheckmark) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.check_circle, color: kGreen, size: 24),
                      ],
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (onReset != null) ...[
            Container(width: 1, color: Colors.white24, height: height * 0.6),
            GestureDetector(
              key: ValueKey('rack-reset-$label'),
              behavior: HitTestBehavior.opaque,
              onTap: onReset,
              child: Container(
                width: 48,
                height: height,
                alignment: Alignment.center,
                child: const Icon(Icons.refresh, color: kLight, size: 22),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StyledPipeChip extends StatelessWidget {
  const _StyledPipeChip(
      {required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _BeveledButton(
      active: selected,
      onTap: onTap,
      child: Text(label,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
    );
  }
}

String _formatPanelStraightCuts(List<double> cuts) =>
    cuts.isEmpty ? RackState.inchFmt(0) : cuts.map(RackState.inchFmt).join(' + ');

({Color? color, double? tail}) _kickEndFit(RackState rack) {
  final findings = rack.kickBenderFitFindingsFor(rack.current);
  final tail = findings.firstWhereOrNull((f) => f.code == 'kickGripUnknown')?.available;
  final outside = findings.any((f) => f.code == 'curveOutsidePiece');
  final short = findings.any((f) => f.code == 'shortKickTail');
  return (color: outside ? Colors.redAccent : short ? Colors.orangeAccent : null, tail: tail);
}

String _kickTailLabel(double tail) => tail < 0
    ? 'Short by ${RackState.inchFmt(-tail)}' : RackState.inchFmt(tail);

class _MarksCard extends StatelessWidget {
  const _MarksCard({
    required this.markA,
    required this.markB,
    required this.shift,
    required this.cut,
    this.isParallel90s = false,
    this.parallel90Complete = false,
    this.panelStraightCuts,
    required this.rack,
  });

  final String markA;
  final String markB;
  final String shift;
  final String cut;
  final bool isParallel90s;
  final bool parallel90Complete;
  final List<double>? panelStraightCuts;
  final RackState rack;

  @override
  Widget build(BuildContext context) {
    final endFit = _kickEndFit(rack);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(180),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFFC8C8C8),
          width: 1.6,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _row('Mark A', markA, valueHot: true),
          const SizedBox(height: 2),
          if (!isParallel90s && rack.calcMode != RackCalcMode.kick90) ...[
            _row('Mark B', markB),
            const SizedBox(height: 2),
            _row('Shift (Graduation)', shift),
            const SizedBox(height: 2),
          ],
          if (rack.calcMode == RackCalcMode.kick90) ...[
            _row('Mark B', markB, warningColor: endFit.color),
            const SizedBox(height: 2),
            if (endFit.color != null && endFit.tail != null) ...[
              _row('Straight after kick', _kickTailLabel(endFit.tail!), warningColor: endFit.color),
              const SizedBox(height: 2),
            ],
          ],
          _row('Mark C', cut, valueHot: false,
            warningColor: rack.current.ol > 120 + 1e-8 ? Colors.redAccent : null),
          if (panelStraightCuts case final cuts?) ...[
            const SizedBox(height: 2),
            _row('Straight Pipe After 90', _formatPanelStraightCuts(cuts)),
          ],
          if (!isParallel90s) ...[
            const SizedBox(height: 2),
            _row('Angle',
                '${rack.current.angle.toStringAsFixed(rack.current.angle % 1 == 0 ? 0 : 1)}°'),
          ],
        ],
      ),
    );
  }

  Widget _row(
    String label,
    String value, {
    bool valueHot = false,
    Color? warningColor,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFFE0E0E0),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 150,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: valueHot
                  ? const [Color(0xFF8A1010), Color(0xFFD12A2A)]
                  : const [Color(0xFF5A5A5F), Color(0xFF2C3030)],
            ),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: warningColor ?? const Color(0xFFD0D0D0),
              width: 1.2,
            ),
          ),
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                key: ValueKey('rack-result-$label'),
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: warningColor ?? Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OffsetInputCard extends StatelessWidget {
  const _OffsetInputCard({
    required this.distanceCtl,
    required this.heightCtl,
    required this.overallCtl,
    required this.onDistanceTap,
    required this.onHeightTap,
    required this.onOverallTap,
    required this.angleCtl,
    required this.onAngleTap,
    required this.spacingValue,
    required this.c2cValue,
    required this.isFullStick,
    required this.onFullStickToggle,
    required this.isExpanded,
    required this.onHeaderTap,
    this.activeController,
  });

  final TextEditingController distanceCtl;
  final TextEditingController heightCtl;
  final TextEditingController overallCtl;
  final TextEditingController angleCtl;
  final String spacingValue;
  final String c2cValue;
  final bool isFullStick;
  final ValueChanged<bool> onFullStickToggle;

  final VoidCallback onAngleTap;
  final VoidCallback onDistanceTap;
  final VoidCallback onHeightTap;
  final VoidCallback onOverallTap;
  final TextEditingController? activeController;

  final bool isExpanded;
  final VoidCallback onHeaderTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(0, 0, 0, 0.75),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFC8C8C8),
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: onHeaderTap,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'OFFSET MEASUREMENTS',
                      style: TextStyle(
                        color: kLight,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    isExpanded ? '⌃' : '⌄',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            const SizedBox(height: 6),
            _inputRow(
              'Distance to Obstruction',
              distanceCtl,
              onDistanceTap,
              activeController == distanceCtl,
            ),
            const SizedBox(height: 6),
            _inputRow(
              'Offset Height',
              heightCtl,
              onHeightTap,
              activeController == heightCtl,
            ),
            const SizedBox(height: 6),
            _inputRow(
              'Angle',
              angleCtl,
              onAngleTap,
              activeController == angleCtl,
              suffix: '°',
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('Full Stick (10ft)?',
                    style: TextStyle(
                        color: Color(0xFFE0E0E0),
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
                const Spacer(),
                SizedBox(
                  width: 150,
                  child: _FullStickToggle(
                    value: isFullStick,
                    onChanged: onFullStickToggle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: Container(height: 1, color: Colors.white10)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text('OR',
                      style: TextStyle(
                          color: Colors.white24,
                          fontSize: 10,
                          fontWeight: FontWeight.bold)),
                ),
                Expanded(child: Container(height: 1, color: Colors.white10)),
              ],
            ),
            const SizedBox(height: 8),
            if (!isFullStick) ...[
              _inputRow(
                'Overall Length',
                overallCtl,
                onOverallTap,
                activeController == overallCtl,
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.centerRight,
                child: const Text('Locked at 120"',
                    style: TextStyle(
                        color: kGreen,
                        fontSize: 14,
                        fontWeight: FontWeight.bold)),
              ),
            ],
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Container(height: 1, color: Colors.white24),
            ),
            const SizedBox(height: 10),
            _displayRow('Space Between Pipes', spacingValue),
            const SizedBox(height: 6),
            _displayRow('Center to Center', c2cValue),
          ],
        ],
      ),
    );
  }

  Widget _displayRow(String label, String value) {
    return Row(
      children: [
        Text(label,
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500)),
        const Spacer(),
        Text(value.endsWith('"') ? value : '$value"',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _inputRow(
    String title,
    TextEditingController ctl,
    VoidCallback onTap,
    bool isActive, {
    String suffix = '"',
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(title,
              style: const TextStyle(
                  color: Color(0xFFE0E0E0),
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
        ),
        SizedBox(
          width: 150,
          child: Container(
            width: 150,
            child: GestureDetector(
              onTap: onTap,
              child: AbsorbPointer(
                child: TextField(
                  controller: ctl,
                  readOnly: true,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800),
                  decoration: InputDecoration(
                    suffixText: ctl.text.trim().endsWith(suffix) ? '' : suffix,
                    suffixStyle:
                        const TextStyle(color: Colors.white, fontSize: 18),
                    isDense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: isActive ? kGreen : Colors.white38,
                        width: isActive ? 1.8 : 1.2,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: isActive ? kGreen : Colors.white38,
                        width: 1.5,
                      ),
                    ),
                    fillColor: isActive ? kGreen.withAlpha(40) : Colors.white12,
                    filled: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RollingInputCard extends StatelessWidget {
  const _RollingInputCard({
    required this.distanceCtl,
    required this.verticalCtl,
    required this.horizontalCtl,
    required this.overallCtl,
    required this.angleCtl,
    required this.onDistanceTap,
    required this.onVerticalTap,
    required this.onHorizontalTap,
    required this.onOverallTap,
    required this.onAngleTap,
    required this.spacingValue,
    required this.c2cValue,
    required this.isFullStick,
    required this.onFullStickToggle,
    required this.isExpanded,
    required this.onHeaderTap,
    this.activeController,
  });

  final TextEditingController distanceCtl;
  final TextEditingController verticalCtl;
  final TextEditingController horizontalCtl;
  final TextEditingController overallCtl;
  final TextEditingController angleCtl;
  final String spacingValue;
  final String c2cValue;
  final bool isFullStick;
  final ValueChanged<bool> onFullStickToggle;

  final VoidCallback onDistanceTap;
  final VoidCallback onVerticalTap;
  final VoidCallback onHorizontalTap;
  final VoidCallback onOverallTap;
  final VoidCallback onAngleTap;

  final TextEditingController? activeController;

  final bool isExpanded;
  final VoidCallback onHeaderTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(0, 0, 0, 0.75),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFC8C8C8),
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: onHeaderTap,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'ROLLING OFFSET MEASUREMENTS',
                      style: TextStyle(
                        color: kLight,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    isExpanded ? '⌃' : '⌄',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            const SizedBox(height: 6),
            _inputRow(
              'Distance to Obstruction',
              distanceCtl,
              onDistanceTap,
              activeController == distanceCtl,
            ),
            const SizedBox(height: 6),
            _inputRow(
              'Vertical Offset',
              verticalCtl,
              onVerticalTap,
              activeController == verticalCtl,
            ),
            const SizedBox(height: 6),
            _inputRow(
              'Horizontal Roll',
              horizontalCtl,
              onHorizontalTap,
              activeController == horizontalCtl,
            ),
            const SizedBox(height: 6),
            _inputRow(
              'Angle',
              angleCtl,
              onAngleTap,
              activeController == angleCtl,
              suffix: '°',
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('Full Stick (10ft)?',
                    style: TextStyle(
                        color: Color(0xFFE0E0E0),
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
                const Spacer(),
                SizedBox(
                  width: 150,
                  child: _FullStickToggle(
                    value: isFullStick,
                    onChanged: onFullStickToggle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: Container(height: 1, color: Colors.white10)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text('OR',
                      style: TextStyle(
                          color: Colors.white24,
                          fontSize: 10,
                          fontWeight: FontWeight.bold)),
                ),
                Expanded(child: Container(height: 1, color: Colors.white10)),
              ],
            ),
            const SizedBox(height: 8),
            if (!isFullStick) ...[
              _inputRow(
                'Overall Length',
                overallCtl,
                onOverallTap,
                activeController == overallCtl,
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.centerRight,
                child: const Text('Locked at 120"',
                    style: TextStyle(
                        color: kGreen,
                        fontSize: 14,
                        fontWeight: FontWeight.bold)),
              ),
            ],
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Container(height: 1, color: Colors.white24),
            ),
            const SizedBox(height: 10),
            _displayRow('Space Between Pipes', spacingValue),
            const SizedBox(height: 6),
            _displayRow('Center to Center', c2cValue),
          ],
        ],
      ),
    );
  }

  Widget _displayRow(String label, String value) {
    return Row(
      children: [
        Text(label,
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500)),
        const Spacer(),
        Text(value.endsWith('"') ? value : '$value"',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _inputRow(
    String title,
    TextEditingController ctl,
    VoidCallback onTap,
    bool isActive, {
    String suffix = '"',
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: Color(0xFFE0E0E0),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(
          width: 150,
          child: Container(
            width: 150,
            child: GestureDetector(
              onTap: onTap,
              child: AbsorbPointer(
                child: TextField(
                  controller: ctl,
                  readOnly: true,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: InputDecoration(
                    suffixText: ctl.text.trim().endsWith(suffix) ? '' : suffix,
                    suffixStyle:
                        const TextStyle(color: Colors.white, fontSize: 18),
                    isDense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: isActive ? kGreen : Colors.white38,
                        width: isActive ? 1.8 : 1.2,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: isActive ? kGreen : Colors.white38,
                        width: 1.5,
                      ),
                    ),
                    fillColor: isActive ? kGreen.withAlpha(40) : Colors.white12,
                    filled: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MissingKickPhoto extends StatelessWidget {
  const _MissingKickPhoto({
    required this.style,
    required this.variantLabel,
  });

  final String style;
  final String variantLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF171717),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white38, width: 1.2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.add_photo_alternate_outlined,
                color: Colors.white54, size: 30),
            const SizedBox(height: 8),
            Text(
              '$style — $variantLabel',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: kLight,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'PHOTO NEEDED',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KickStylePictureCard extends StatelessWidget {
  const _KickStylePictureCard({
    required this.selectedKickStyle,
    required this.selectedPipeIndexInSet,
    required this.kickDirection,
    required this.assetPath,
    required this.variantLabel,
    required this.labels,
    required this.onDirectionChanged,
    required this.onDotTap,
    this.showDots = true,
    this.cardHeight = 240,
    this.imgScaleX = 1.0,
    this.imgScaleY = 1.0,
    this.imgXShift = -12.0,
    this.imgYShift = 0.0,
  });
  final String selectedKickStyle;
  final int selectedPipeIndexInSet;
  final String kickDirection;
  final String? assetPath;
  final String variantLabel;
  final List<int> labels;
  final ValueChanged<String> onDirectionChanged;
  final ValueChanged<int> onDotTap;
  final bool showDots;
  final double cardHeight;
  final double imgScaleX;
  final double imgScaleY;
  final double imgXShift;
  final double imgYShift;

  int _visualToPipeIndex(int visualIndex) {
    // visualIndex: 0 = top, 1 = middle, 2 = bottom
    //
    // Right kick:
    // P1 should be top, P2 middle, P3 bottom.
    //
    // Left kick:
    // P1 bottom, P2 middle, P3 top.
    if (kickDirection == 'right') {
      return visualIndex;
    }

    return 2 - visualIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: cardHeight,
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(180),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFC0C0C0),
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Center(
            child: assetPath == null
                ? _MissingKickPhoto(
                    style: selectedKickStyle,
                    variantLabel: variantLabel,
                  )
                : Transform.translate(
                    offset: Offset(imgXShift, imgYShift),
                    child: Transform(
                      alignment: Alignment.center,
                      transform:
                          Matrix4.diagonal3Values(imgScaleX, imgScaleY, 1.0),
                      child: Image.asset(
                        assetPath!,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                  ),
          ),
          if (showDots)
            Positioned(
              top: kickDirection == 'left' ? 25 : 91,
              right: -5,
              child: Column(
                children: List.generate(3, (visualIndex) {
                  final pipeIndex = _visualToPipeIndex(visualIndex);
                  final active = pipeIndex == selectedPipeIndexInSet;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: GestureDetector(
                      onTap: () => onDotTap(pipeIndex),
                      child: _KickDot(
                        active: active,
                      ),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

class _KickDot extends StatelessWidget {
  const _KickDot({
    required this.active,
  });

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? kRed : Colors.black,
        border: Border.all(
          color: active ? kRed : const Color(0xFFC0C0C0),
          width: active ? 2 : 1.3,
        ),
      ),
    );
  }
}

class _Kick90RackInputCard extends StatelessWidget {
  const _Kick90RackInputCard({
    required this.isExpanded,
    required this.onHeaderTap,
    required this.onContinue,
    required this.onContinueAnyway,
    required this.stubCtl,
    required this.kickHeightCtl,
    required this.kickAngleCtl,
    required this.legCtl,
    required this.spacingCtl,
    required this.activeController,
    required this.isCenterToCenter,
    required this.onStubTap,
    required this.onKickHeightTap,
    required this.onKickAngleTap,
    required this.onLegTap,
    required this.onUseMaxStub,
    required this.longestCutLength,
    required this.longestPipeNumber,
    required this.maxStubCanFit,
    required this.onSpacingTap,
    required this.onSpaceBetweenTap,
    required this.onCenterToCenterTap,
    required this.kickMatchBendCtl,
    required this.usesMatchBendInput,
    required this.kickMarkMethod,
    required this.onUseNotch,
    required this.onUseCenterline,
    required this.onKickMatchBendTap,
    this.onBack,
    this.onNext,
    this.isFromBox = false,
    this.distanceFromBoxCtl,
    this.onDistanceFromBoxTap,
    this.onToggleStrut,
    this.measureToTop = true,
  });
  final bool isExpanded;
  final VoidCallback onHeaderTap;
  final VoidCallback onContinue;
  final VoidCallback onContinueAnyway;
  final VoidCallback? onBack;
  final VoidCallback? onNext;
  final TextEditingController stubCtl;
  final TextEditingController kickHeightCtl;
  final TextEditingController kickAngleCtl;
  final TextEditingController legCtl;
  final TextEditingController spacingCtl;
  final TextEditingController? activeController;
  final bool isCenterToCenter;
  final TextEditingController kickMatchBendCtl;

  final bool usesMatchBendInput;

  final VoidCallback onKickMatchBendTap;
  final bending_data.BendingMethod kickMarkMethod;
  final VoidCallback onUseNotch;
  final VoidCallback onUseCenterline;

  final VoidCallback onStubTap;
  final VoidCallback onKickHeightTap;
  final VoidCallback onKickAngleTap;
  final VoidCallback onLegTap;
  final VoidCallback onUseMaxStub;
  final double longestCutLength;
  final int longestPipeNumber;
  final bool maxStubCanFit;
  final VoidCallback onSpacingTap;
  final VoidCallback onSpaceBetweenTap;
  final VoidCallback onCenterToCenterTap;

  final bool isFromBox;
  final TextEditingController? distanceFromBoxCtl;
  final VoidCallback? onDistanceFromBoxTap;
  final VoidCallback? onToggleStrut;
  final bool measureToTop;

  @override
  Widget build(BuildContext context) {
    final bool showLengthWarning =
        longestCutLength > 120.001 && activeController == null;
    final overage = longestCutLength - 120.0;
    final overageLabel = overage > 0 && overage < 1 / 16
        ? 'less than 1/16"' : RackState.inchFmt(overage);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFC0C0C0),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: onHeaderTap,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'MEASUREMENTS',
                      style: TextStyle(
                        color: kLight,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    isExpanded ? '⌃' : '⌄',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            const SizedBox(height: 6),
            if (isFromBox && distanceFromBoxCtl != null) ...[
              _row(
                'Box Top to Strut',
                distanceFromBoxCtl!,
                onDistanceFromBoxTap!,
                activeController == distanceFromBoxCtl,
                leadingInput: GestureDetector(
                  onTap: onToggleStrut,
                  child: Container(
                    width: 54,
                    height: 28,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF8A1010), Color(0xFFD12A2A)],
                      ),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                          color: const Color(0xFFC0C0C0), width: 0.8),
                    ),
                    child: Center(
                      child: Text(
                        measureToTop ? 'TOP' : 'BOT',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 11),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
            _row('Kick Height', kickHeightCtl, onKickHeightTap,
                activeController == kickHeightCtl),
            const SizedBox(height: 6),
            if (usesMatchBendInput)
              _row(
                '90 ➜ Match Bend',
                kickMatchBendCtl,
                onKickMatchBendTap,
                activeController == kickMatchBendCtl,
              )
            else
              _row(
                'Kick Angle',
                kickAngleCtl,
                onKickAngleTap,
                activeController == kickAngleCtl,
                suffix: '°',
              ),
            const SizedBox(height: 6),
            if (!isFromBox) ...[
              _row('Leg Length', legCtl, onLegTap, activeController == legCtl),
              const SizedBox(height: 6),
            ],
            _row(
              'Stub Height',
              stubCtl,
              onStubTap,
              activeController == stubCtl,
              trailingInput: _BeveledButton(
                width: 78,
                height: 30,
                onTap: onUseMaxStub,
                child: const Text('MAX STUB',
                    style: TextStyle(color: kLight, fontSize: 9,
                        fontWeight: FontWeight.w900)),
              ),
            ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Text(
                'Use Pipe 1, the inside pipe. Enter the kick geometry and '
                'measure Leg Length from the start to the back of the 90 '
                'before the kick. Then enter Stub Height or tap MAX STUB.',
                style: TextStyle(color: kLight, fontSize: 13),
              ),
            ),
            if (showLengthWarning)
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF3D2E00),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber, width: 1.2),
                ),
                child: Column(
                  children: [
                    Text(
                      maxStubCanFit
                          ? '⚠️ Pipe $longestPipeNumber exceeds 10 ft by $overageLabel. Tap MAX STUB to keep the leg fixed, or shorten Leg Length to keep more stub.'
                          : '⚠️ This Kick 90 cannot fit on a 10ft stick by reducing Stub Height to the bender minimum. Change the geometry or continue anyway.',
                      style: const TextStyle(
                        color: Colors.amber,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (maxStubCanFit) ...[
                          Expanded(
                            child: _BeveledButton(
                              height: 30,
                              onTap: onUseMaxStub,
                              child: const Text(
                                'MAX STUB',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: _BeveledButton(
                            height: 30,
                            subtle: true,
                            onTap: onContinueAnyway,
                            child: const Text(
                              'CONTINUE ANYWAY',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            if (onBack != null && onNext != null) ...[
              Row(
                children: [
                  Expanded(
                    child: _MiniArrowButton(
                      label: '⬅',
                      onTap: onBack!,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MiniArrowButton(
                      label: '➡',
                      onTap: onNext!,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (!showLengthWarning)
              SizedBox(
                width: double.infinity,
                child: _BeveledButton(
                  active: false,
                  redOutline: true,
                  subtle: true,
                  onTap: onContinue,
                  child: const Text(
                    'Continue',
                    style: TextStyle(
                      color: kLight,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _row(
    String label,
    TextEditingController ctl,
    VoidCallback onTap,
    bool active, {
    String suffix = '"',
    Widget? leadingInput,
    Widget? trailingInput,
  }) {
    final String value = ctl.text.trim();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(180),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: const Color(0xFFC8C8C8),
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFFE0E0E0),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (leadingInput != null) ...[
              leadingInput,
              const SizedBox(width: 8),
            ],
            if (trailingInput != null) ...[
              trailingInput,
              const SizedBox(width: 8),
            ],
            SizedBox(
              width: 120,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: active ? kGreen : Colors.white38,
                    width: active ? 1.5 : 1.0,
                  ),
                ),
                child: Text(
                  value.isEmpty
                      ? '0$suffix'
                      : (value.endsWith(suffix) ? value : '$value$suffix'),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: TextStyle(
                    color: active ? kGreen : kLight,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionContainer extends StatelessWidget {
  const _SectionContainer({required this.label, required this.children});
  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC0C0C0), width: 1.5),
      ),
      child: Column(
        children: [
          _SectionTitleButton(
            label: label,
            fontSize: 19,
            height: 60,
            isActive: true,
            onTap: () {},
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

Widget _subHeader({
  required String label,
  required bool isExpanded,
  required VoidCallback onToggle,
}) {
  return GestureDetector(
    onTap: onToggle,
    child: Container(
      height: 38,
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
              ),
            ),
          ),
          Icon(
            isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
            color: Colors.white54,
            size: 20,
          ),
        ],
      ),
    ),
  );
}

class _Parallel90MeasurementsCard extends StatelessWidget {
  const _Parallel90MeasurementsCard({
    required this.stubCtl,
    required this.legCtl,
    required this.spacingCtl,
    required this.activeController,
    required this.isCenterToCenter,
    required this.onStubTap,
    required this.onLegTap,
    required this.onSpacingTap,
    required this.onSpaceBetweenTap,
    required this.onCenterToCenterTap,
    this.isFromBox = false,
    this.distanceFromBoxCtl,
    this.onDistanceFromBoxTap,
    this.onToggleStrut,
    required this.spacingValue,
    required this.c2cValue,
    this.measureToTop = true,
    this.onAlignEnds,
    this.panelHeightField,
    required this.showSpacing,
  });

  final TextEditingController stubCtl;
  final TextEditingController legCtl;
  final TextEditingController spacingCtl;

  final TextEditingController? activeController;

  final bool isCenterToCenter;

  final VoidCallback onStubTap;
  final VoidCallback onLegTap;
  final VoidCallback onSpacingTap;

  final VoidCallback onSpaceBetweenTap;
  final VoidCallback onCenterToCenterTap;

  final bool isFromBox;
  final TextEditingController? distanceFromBoxCtl;
  final VoidCallback? onDistanceFromBoxTap;
  final VoidCallback? onToggleStrut;
  final bool measureToTop;
  final String spacingValue;
  final String c2cValue;
  final VoidCallback? onAlignEnds;
  final Widget? panelHeightField;
  final bool showSpacing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFC0C0C0),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          if (isFromBox && distanceFromBoxCtl != null) ...[
            _row(
              'Box Top to Strut',
              distanceFromBoxCtl!,
              onDistanceFromBoxTap!,
              activeController == distanceFromBoxCtl,
              leadingInput: GestureDetector(
                onTap: onToggleStrut,
                child: Container(
                  width: 54,
                  height: 28,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF8A1010), Color(0xFFD12A2A)],
                    ),
                    borderRadius: BorderRadius.circular(4),
                    border:
                        Border.all(color: const Color(0xFFC0C0C0), width: 0.8),
                  ),
                  child: Center(
                    child: Text(
                      measureToTop ? 'TOP' : 'BOT',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 11),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          _row(
            'Distance to Back of 90',
            stubCtl,
            onStubTap,
            activeController == stubCtl,
          ),
          if (!isFromBox) ...[
            const SizedBox(height: 8),
            _row(
              'Distance After 90',
              legCtl,
              onLegTap,
              activeController == legCtl,
              trailingInput: onAlignEnds != null
                  ? _BeveledButton(
                      width: 85,
                      height: 32,
                      onTap: onAlignEnds!,
                      child: const Text(
                        'MAX PIPE',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900),
                      ),
                    )
                  : null,
            ),
          ],
          if (panelHeightField != null) ...[
            const SizedBox(height: 8),
            panelHeightField!,
          ],
          if (showSpacing) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Container(height: 1, color: Colors.white24),
            ),
            const SizedBox(height: 10),
            _displayRow('Space Between Pipes', spacingValue),
            const SizedBox(height: 6),
            _displayRow('Center to Center', c2cValue),
          ],
        ],
      ),
    );
  }

  Widget _displayRow(String label, String value) {
    return Row(
      children: [
        Text(label,
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500)),
        const Spacer(),
        Text(value.endsWith('"') ? value : '$value"',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _row(
    String label,
    TextEditingController ctl,
    VoidCallback onTap,
    bool active, {
    Widget? leadingInput,
    Widget? trailingInput,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(180),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? kGreen : const Color(0xFFC8C8C8),
            width: active ? 1.8 : 1.2,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFFE0E0E0),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (leadingInput != null) ...[
              leadingInput,
              const SizedBox(width: 8),
            ],
            if (trailingInput != null) ...[
              trailingInput,
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 120),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: active ? kGreen : Colors.white38,
                    width: active ? 1.5 : 1.0,
                  ),
                ),
                child: Text(
                  ctl.text.isEmpty ? '0"' : ctl.text,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: kLight,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FullStickToggle extends StatelessWidget {
  const _FullStickToggle(
      {required this.value, required this.onChanged, this.useLetters = false});
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool useLetters;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _toggleButton(useLetters ? 'Y' : 'YES', value, () => onChanged(true)),
        const SizedBox(width: 4),
        _toggleButton(useLetters ? 'N' : 'NO', !value, () => onChanged(false)),
      ],
    );
  }

  Widget _toggleButton(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: useLetters ? 38 : 70,
        height: useLetters ? 28 : 34,
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [Color(0xFF8A1010), Color(0xFFD12A2A)])
              : const LinearGradient(
                  colors: [Color(0xFF3A3A3D), Color(0xFF1F1F21)]),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
              color: active ? kRed : const Color(0xFF8C8C8C),
              width: active ? 1.5 : 1.0),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
                color: kLight,
                fontSize: useLetters ? 11 : 15,
                fontWeight: FontWeight.w900),
          ),
        ),
      ),
    );
  }
}

class _RackInfoBar extends StatelessWidget {
  const _RackInfoBar({
    required this.isOffsetMode,
    required this.isRollingMode,
    required this.needsDirection,
    required this.showResults,
    this.isBendingMethod = false,
    this.isGeometry = false,
    this.isFromBox = false,
    this.isKick90Results = false,
    this.showInsideMiddleOutside = false,
    this.showKickLandscapeHint = false,
    this.isStraightOffset = false,
    this.isVertical90 = false,
    this.isWall90 = false,
  });

  final bool isOffsetMode;
  final bool isStraightOffset;
  final bool isVertical90;
  final bool isWall90;
  final bool isRollingMode;
  final bool needsDirection;
  final bool showResults;
  final bool isBendingMethod;
  final bool isGeometry;
  final bool isFromBox;
  final bool isKick90Results;
  final bool showInsideMiddleOutside;
  final bool showKickLandscapeHint;

  static const _resultTipStyle = TextStyle(
      color: kLight, fontSize: 16, fontWeight: FontWeight.w700, height: 1.3);
  static const _pipeGroupTip =
      'Tap a pipe in the rack strip to see its marks. The photo has three '
      'dots, so the sequence repeats. Pipe 4 uses the same dot as Pipe 1, '
      'and Pipe 5 uses the same dot as Pipe 2.';
  static const _expandedRunTip =
      '$_expandRackViewTip '
      'Tap H to open the Hub, review saved stages and material totals, '
      'or add the next section.';

  Widget _arrow(int quarterTurns) {
    return RotatedBox(
      quarterTurns: quarterTurns,
      child: const Text(
        '➜',
        style: TextStyle(
          color: kLight,
          fontSize: 22,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget content;

    if (showResults && isKick90Results) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Begin with the inside pipe (Pipe 1) and measure from the stub end. Mark A locates the 90, Mark B locates the kick, and Mark C is the cut length.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: kLight,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            showInsideMiddleOutside
                ? 'Pipe 1 is the inside pipe. On the top rack strip, it is on '
                    'the right for a right turn and on the left for a left turn. '
                    '$_pipeGroupTip\n\n$_expandedRunTip'
                : '$_pipeGroupTip\n\n$_expandedRunTip',
            textAlign: TextAlign.center,
            style: _resultTipStyle,
          ),
          if (showKickLandscapeHint) ...[
            const SizedBox(height: 8),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.screen_rotation, color: Colors.amber, size: 19),
                SizedBox(width: 7),
                Flexible(
                  child: Text(
                    'Try turning your phone to landscape for a new perspective.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.amber,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    } else if (showResults) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isVertical90) ...[
            Text(
              isWall90
                  ? 'Start with the inside pipe shown in the preview. Tap each pipe in the rack strip to see its marks and which end to measure from.'
                  : 'For up/down 90s, pipes with the same size and bender use the same Mark A and Mark C measurements. Mark A locates the 90 using the take-up. Mark C is the cut length.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: kLight, fontSize: 16,
                  fontWeight: FontWeight.w700, height: 1.3)),
            const SizedBox(height: 8),
          ],
          if (isStraightOffset)
            const Text(
              'These offsets go straight up or down, so pipes with the same size '
              'and bender use the same marks and cut length. Left/right parallel '
              'offsets shift the marks between pipes. Tap a pipe in the rack '
              'strip to see its marks.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kLight, fontSize: 16,
                  fontWeight: FontWeight.w700, height: 1.3),
            )
          else if (isFromBox)
            const Text(
              'These 90s come straight out from the wall, so pipes with the same size '
              'and bender use the same measurements. Tap a pipe in the rack '
              'strip to see its marks.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kLight, fontSize: 16,
                  fontWeight: FontWeight.w700, height: 1.3),
            )
          else Text(
            isVertical90
                ? 'Tap a pipe in the rack strip to see its marks.'
                : isOffsetMode
                    ? 'Tap a pipe in the rack strip to see its marks. The picture '
                      'shows up to three neighboring pipes; the last group overlaps '
                      'the previous group when needed to include the last pipe.'
                    : 'Start with Pipe 1 on the inside of the 90 and work '
                        'outward in rack order. $_pipeGroupTip',
            textAlign: TextAlign.center,
            style: _resultTipStyle,
          ),
          const SizedBox(height: 8),
          const Text(_expandedRunTip,
              textAlign: TextAlign.center, style: _resultTipStyle),
          const SizedBox(height: 8),
          // ALIGNED LEGEND TABLE
          SizedBox(
            width: 260,
            child: Table(
              columnWidths: const {
                0: FixedColumnWidth(54),
                1: FixedColumnWidth(26),
                2: FlexColumnWidth(),
              },
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  children: [
                    const _MiniArrowIndicator(isLeft: true),
                    const Center(
                        child: Text('=',
                            style: TextStyle(
                                color: kLight,
                                fontSize: 18,
                                fontWeight: FontWeight.w900))),
                    const Text('next bend',
                        style: TextStyle(
                            color: kLight,
                            fontSize: 16,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
                const TableRow(
                    children: [SizedBox(height: 4), SizedBox(), SizedBox()]),
                TableRow(
                  children: [
                    const _MiniArrowIndicator(isLeft: false),
                    const Center(
                        child: Text('=',
                            style: TextStyle(
                                color: kLight,
                                fontSize: 18,
                                fontWeight: FontWeight.w900))),
                    Text(isFromBox ? 'back to starting point' : 'back to measurements',
                        style: const TextStyle(
                            color: kLight,
                            fontSize: 16,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    } else if (isBendingMethod) {
      content = const Text(
        'Choose your bending method. The geometry results will update based on this selection.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: kLight,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
      );
    } else if (isGeometry) {
      content = const Text(
        'Review your offset geometry. "Mark A (Furthest Pipe)" ensures the last conduit in your rack will fit your stick length.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: kLight,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          height: 1.35,
        ),
      );
    } else if (isOffsetMode && isRollingMode) {
      content = Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: [
          const Text(
            'Fill measurements, then choose rolling direction:',
            style: TextStyle(
              color: kLight,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          _arrow(2),
          const Text(
            'or',
            style: TextStyle(
              color: kLight,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          _arrow(0),
        ],
      );
    } else if (isOffsetMode) {
      content = Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: [
          const Text(
            'Fill measurements, then choose offset direction:',
            style: TextStyle(
              color: kLight,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          _arrow(-1),
          const Text(
            '= up,',
            style: TextStyle(
              color: kLight,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          _arrow(1),
          const Text(
            '= down,',
            style: TextStyle(
              color: kLight,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          _arrow(2),
          const Text(
            '/',
            style: TextStyle(
              color: kLight,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          _arrow(0),
          const Text(
            '= left/right.',
            style: TextStyle(
              color: kLight,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
        ],
      );
    } else if (!showResults && isWall90) {
      content = const Text(
        'Measure from the last coupling to the back of the inside 90. Enter the '
        'drop or tap MAX PIPE. Enter a box or panel height to calculate any '
        'straight pipe needed after the 90.',
        textAlign: TextAlign.center,
        style: _resultTipStyle,
      );
    } else if (!showResults && isFromBox) {
      content = const Text(
        'Enter vertical Stub and distance from Box Top to Strut. Use TOP if pipe rests on hardware (adds OD) or BOT if hanging (exact mark). Adjust spacing if needed.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: kLight,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          height: 1.3,
        ),
      );
    } else {
      content = const Text(
        'Distance to Back  of 90 = coupling to back of turn on inside pipe. Distance After 90 = run length after turn. Tap MAX PIPE to use the most pipe possible after the back of outer 90. Check the hub for rack positioning.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: kLight,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          height: 1.3,
        ),
      );
    }

    return CollapsibleTipsBar(
      key: ValueKey((isOffsetMode, isRollingMode, needsDirection, showResults,
          isBendingMethod, isGeometry, isFromBox, isKick90Results,
          showKickLandscapeHint, isStraightOffset, isVertical90)),
      horizontalMargin: 0,
      bottomMargin: 0,
      child: content,
    );
  }
}

class _InfoBar extends StatelessWidget {
  const _InfoBar({
    Key? key,
    required this.expanded,
    required this.onMore,
    this.isParallel90s = false,
    this.xShift = 0.0,
    this.measureFromTail = false,
    this.forceOnLeft = false,
    this.showOnLeftOverride,
  }) : super(key: key);

  final bool expanded;
  final VoidCallback onMore;
  final bool isParallel90s;
  final double xShift;
  final bool measureFromTail;
  final bool forceOnLeft;
  final bool? showOnLeftOverride;

  @override
  Widget build(BuildContext context) {
    const chunkyStyle = TextStyle(
        color: kLight, fontSize: 24, fontWeight: FontWeight.w900, height: 1.0);
    const textStyle =
        TextStyle(color: kLight, fontSize: 16, fontWeight: FontWeight.w800);

    // The side after the 90 is drawn on the left of the straight pipe.
    final bool showOnLeft =
        showOnLeftOverride ?? (forceOnLeft || measureFromTail);
    const instruction = Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Measure from this end', style: textStyle),
      ),
    );
    final arrow = Transform.translate(
      offset: Offset(
        0,
        showOnLeft
            ? measureInstructionLeftArrowYShift
            : measureInstructionRightArrowYShift,
      ),
      child: RotatedBox(
        quarterTurns: showOnLeft ? 2 : 0,
        child: const Text('➜',
            key: ValueKey('rack-measuring-end-arrow'), style: chunkyStyle),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: measureInstructionVerticalPadding,
        horizontal: measureInstructionHorizontalPadding,
      ),
      child: Transform.translate(
        offset: Offset(
          showOnLeft
              ? measureInstructionLeftXShift
              : measureInstructionRightXShift,
          0,
        ),
        child: Row(
          mainAxisAlignment:
              showOnLeft ? MainAxisAlignment.start : MainAxisAlignment.end,
          children: [
            showOnLeft ? arrow : instruction,
            const SizedBox(width: measureInstructionArrowGap),
            showOnLeft ? instruction : arrow,
          ],
        ),
      ),
    );
  }
}

const _expandRackViewTip =
    'Tap Expand to open the rack view, where you can hold and drag a strut '
    'to move it.';

class _ExpandRackButton extends StatelessWidget {
  const _ExpandRackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return _RackResultButton(
      key: const ValueKey('rack-result-expand'),
      label: 'Expand',
      onTap: onPressed,
    );
  }
}

class _RackResultButton extends StatelessWidget {
  const _RackResultButton({
    super.key, required this.label, required this.onTap, this.subtitle,
  });

  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(
          color: kLight, fontSize: subtitle == null ? 14 : 12,
          fontWeight: FontWeight.w700),
    );
    return _BeveledButton(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: subtitle == null ? 14 : 6),
        child: subtitle == null ? text : FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              text,
              Text(subtitle!, style: const TextStyle(color: Colors.white70, fontSize: 10)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoxStartPreview extends StatelessWidget {
  const _BoxStartPreview({
    required this.profile,
    required this.boxToRack,
    required this.reference,
    required this.supportDepth,
    required this.floorMeasurement,
    required this.riserCuts,
    required this.markA,
    required this.markC,
    required this.sameMarks,
    this.onOpenHub,
  });

  final RackBoxStartPainter profile;
  final double boxToRack;
  final String? reference;
  final double? supportDepth;
  final String? floorMeasurement;
  final List<double> riserCuts;
  final String? markA;
  final String? markC;
  final bool sameMarks;
  final VoidCallback? onOpenHub;

  @override
  Widget build(BuildContext context) {
    const labelStyle = TextStyle(color: Colors.white, fontSize: 15);
    final diagram = Semantics(
      image: true,
      label: 'Conduit rises from the box on the right, then turns left into the rack.',
      child: CustomPaint(painter: profile),
    );
    final measurements = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Box to ${reference?.toLowerCase() ?? 'rack'} ${RackState.inchFmt(boxToRack)}'
          '\nOff wall ${RackState.inchFmt(profile.run)}'
          '${supportDepth == null || supportDepth! <= 0 ? '' : ' (includes ${RackState.inchFmt(supportDepth!)} strut)'}',
          style: labelStyle,
        ),
        for (final (index, support) in profile.verticalSupports.indexed)
          Text(
            index == 0
                ? 'Vertical support ${RackState.inchFmt(support)} from box'
                : 'Next support ${RackState.inchFmt(support - profile.verticalSupports[index - 1])} from last support',
            style: labelStyle,
          ),
        if (riserCuts.isNotEmpty) ...[
          const SizedBox(height: 6),
          for (final (index, cut) in riserCuts.indexed)
            Text('Pipe ${index + 1} · ${RackState.inchFmt(cut)}'
                '${cut == RunSegment.stockStickLength ? ' full stick' : ' cut'}',
                style: labelStyle),
          Text('Pipe ${riserCuts.length + 1} · 90° bend', style: labelStyle),
          if (markA != null) Text('Mark A = $markA (stub mark)', style: labelStyle),
          if (markC != null) Text('Mark C = $markC', style: labelStyle),
          if (sameMarks)
            const Text('Same Mark A and Mark C for all conduits.', style: labelStyle),
          const SizedBox(height: 6),
        ],
        if (profile.horizontalSupport != null)
          Text('Horizontal support ${RackState.inchFmt(profile.horizontalSupport!)} from wall',
              style: labelStyle),
        if (floorMeasurement != null) Text(floorMeasurement!, style: labelStyle),
      ],
    );
    return Container(
      key: const ValueKey('rack-starting-point-picture'),
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF16181B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC0C0C0), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('90 Up from Box',
                    style: TextStyle(color: kLight, fontWeight: FontWeight.w800)),
              ),
              if (onOpenHub != null)
                _RackResultButton(
                  label: 'Open Hub',
                  onTap: onOpenHub!,
                ),
            ],
          ),
          LayoutBuilder(builder: (context, constraints) {
            if (profile.rise <= profile.run * 2 || constraints.maxWidth < 255) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [SizedBox(height: 174, child: diagram), measurements],
              );
            }
            return Row(
              children: [
                Expanded(flex: 3, child: measurements),
                Expanded(flex: 2,
                    child: SizedBox(height: 285, child: diagram)),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _CornerDiagram extends StatelessWidget {
  const _CornerDiagram({
    required this.incoming,
    required this.outgoing,
    required this.inOffset,
    required this.outOffset,
    required this.plannedOut,
    required this.turnsDown,
  });

  final String incoming;
  final String? outgoing;
  final double? inOffset;
  final double? outOffset;
  final bool plannedOut;
  final bool turnsDown;

  @override
  Widget build(BuildContext context) {
    const height = 126.0;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white10),
      ),
      child: LayoutBuilder(builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final painter = _CornerPainter(
          turnsDown: turnsDown,
          hasInSupport: inOffset != null,
          hasOutSupport: outOffset != null,
          plannedOut: plannedOut,
        );
        final corner = painter.corner(size);
        final inletSupport = painter.inSupport(size);
        final outletSupport = painter.outSupport(size);
        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: painter),
            Positioned(
              left: inletSupport.dx + 8,
              right: 8,
              top: corner.dy + (turnsDown ? -25 : 7),
              child: _label('IN  $incoming'),
            ),
            if (outgoing != null)
              Positioned(
                left: 4,
                width: corner.dx - 10,
                top: (corner.dy + outletSupport.dy) / 2 - 14,
                child: _label('OUT\n$outgoing'),
              ),
            if (inOffset != null)
              Positioned(
                left: inletSupport.dx - 52,
                width: 104,
                top: corner.dy + (turnsDown ? 11 : -27),
                child: _label('Strut ${RackState.inchFmt(inOffset!)}',
                    color: kGreen),
              ),
            if (outOffset != null)
              Positioned(
                left: corner.dx + 13,
                top: outletSupport.dy - 8,
                child: _label(
                    '${plannedOut ? 'Planned strut' : 'Strut'} ${RackState.inchFmt(outOffset!)}',
                    color: kGreen),
              ),
          ],
        );
      }),
    );
  }

  Widget _label(String text, {Color color = kLight}) => Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800),
      );
}


class _MiniArrowIndicator extends StatelessWidget {
  const _MiniArrowIndicator({required this.isLeft});
  final bool isLeft;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 26,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF8A1010),
            Color(0xFFD12A2A),
          ],
        ),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: const Color(0xFFC8C8C8),
          width: 0.9,
        ),
      ),
      child: Center(
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()..scale(isLeft ? -1.1 : 1.1, 1.0, 1.0),
          child: const Text(
            "➜",
            style: TextStyle(
              color: kLight,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter({
    required this.turnsDown,
    required this.hasInSupport,
    required this.hasOutSupport,
    required this.plannedOut,
  });

  final bool turnsDown;
  final bool hasInSupport;
  final bool hasOutSupport;
  final bool plannedOut;

  double get outDirection => turnsDown ? 1 : -1;

  Offset corner(Size size) =>
      Offset(size.width * .24, turnsDown ? 34 : size.height - 34);
  Offset inSupport(Size size) => Offset(size.width * .62, corner(size).dy);
  Offset outSupport(Size size) =>
      Offset(corner(size).dx, turnsDown ? size.height - 18 : 18);

  @override
  void paint(Canvas canvas, Size size) {
    final elbow = corner(size);
    final outletSupport = outSupport(size);
    final endY = plannedOut
        ? outletSupport.dy - 21 * outDirection
        : turnsDown ? size.height - 7 : 7.0;
    final pipePaint = Paint()
      ..color = Colors.white54
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(size.width - 12, elbow.dy)
        ..lineTo(elbow.dx, elbow.dy)
        ..lineTo(elbow.dx, endY),
      pipePaint,
    );

    final arrowPaint = Paint()
      ..color = kGreen
      ..strokeWidth = 3.5;
    _drawArrow(canvas, Offset(size.width - 16, elbow.dy), elbow, arrowPaint);
    _drawArrow(canvas, elbow, Offset(elbow.dx, endY), arrowPaint);

    final strutPaint = Paint()
      ..color = const Color(0xFF6BE5A7)
      ..strokeWidth = 3;
    if (hasInSupport) {
      final point = inSupport(size);
      canvas.drawLine(
          point - const Offset(0, 10), point + const Offset(0, 10), strutPaint);
    }
    if (hasOutSupport) {
      if (plannedOut) {
        final guide = Paint()
          ..color = Colors.white54
          ..strokeWidth = 1.5;
        for (final gap in [4.0, 12.0]) {
          final start = Offset(elbow.dx, endY + gap * outDirection);
          canvas.drawLine(start, start + Offset(0, 4 * outDirection), guide);
        }
      }
      canvas.drawLine(
          outletSupport - const Offset(10, 0),
          outletSupport + const Offset(10, 0), strutPaint);
    }
  }

  void _drawArrow(Canvas canvas, Offset start, Offset end, Paint paint) {
    final direction = (end - start) / (end - start).distance;
    final base = end - direction * 8;
    final wing = Offset(-direction.dy, direction.dx) * 4.5;
    canvas.drawLine(start, base, paint);
    canvas.drawPath(
      Path()
        ..moveTo(end.dx, end.dy)
        ..lineTo((base + wing).dx, (base + wing).dy)
        ..lineTo((base - wing).dx, (base - wing).dy)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(_CornerPainter oldDelegate) =>
      turnsDown != oldDelegate.turnsDown ||
      hasInSupport != oldDelegate.hasInSupport ||
      hasOutSupport != oldDelegate.hasOutSupport ||
      plannedOut != oldDelegate.plannedOut;
}
