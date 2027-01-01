import 'help_video_actions.dart';
import 'dart:math' as math;
import 'tablet_tool_body.dart';
import 'package:flutter/material.dart';
import 'package:pipe_and_wire_clean/keypad_5.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as bending_data;
import 'package:pipe_and_wire_clean/radius_arc_finder_screen.dart';
import 'main_menu_screen.dart';
import 'code_screen.dart';
import 'collapsible_tips_bar.dart';
import 'bending_method_guidance.dart';
import 'bender_picker_dialog.dart';
import 'remembered_bender_setup.dart';
import 'rigid_conduit_allowances.dart';
import 'bender_starting_point_screen.dart' show BenderStartingPointScreen;

void main() {
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Segmented90PlusRadiusScreen(),
    ),
  );
}

// ===== THEME =====
const kRed = Color(0xFFE53935);
const kBlack = Colors.black;
const kLight = Colors.white;
const kGreen = Color(0xFF4CAF50);

enum BoxLayoutConduitType { emt, grc }

enum SegmentedMode { arcOnly, stubbed90 }

enum ArcInputMode { boxToBox, arcAngle }

enum SurfaceFollowed { inside, outside }

enum SupportType { surface, strut }

enum StrutSizeOption { sevenEighths, oneAndFiveEighths, custom }

class Segmented90PlusRadiusScreen extends StatefulWidget {
  const Segmented90PlusRadiusScreen({super.key});

  @override
  State<Segmented90PlusRadiusScreen> createState() =>
      _Segmented90PlusRadiusScreenState();
}

class _Segmented90PlusRadiusScreenState
    extends State<Segmented90PlusRadiusScreen> with TickerProviderStateMixin, RemembersBenderSetup<Segmented90PlusRadiusScreen> {
  // Workflow state
  int _currentStep = 0;
  bool _isBenderExpanded = true;
  bool _isRadiusExpanded = false;
  bool _isDetailsExpanded = false;
  bool _isResultsExpanded = false;
  bool _resultsOnly = false;
  final _workflowScroll = ScrollController();
  final _resultsKey = GlobalKey();
  final _detailsNextKey = GlobalKey();
  final _radiusBottomKey = GlobalKey();
  final _calculateKey = GlobalKey();
  String? _resultTip;
  int _tipsOpenRequest = 0;
  bool _isCalculateReady = false;
  SegmentedMode _segmentedMode = SegmentedMode.stubbed90;
  bool _bendTypeConfirmed = false;
  ArcInputMode _arcInputMode = ArcInputMode.boxToBox;

  late AnimationController _infoAnimCtrl;

  // Bender & conduit state
  BoxLayoutConduitType _selectedConduitType = BoxLayoutConduitType.emt;
  String? _selectedPipeSize;

// Surface-followed / support logic
  SurfaceFollowed _surfaceFollowed = SurfaceFollowed.inside;
  SupportType _supportType = SupportType.surface;
  StrutSizeOption _strutSizeOption = StrutSizeOption.oneAndFiveEighths;
  // Radius-from-length lock state
  bool _radiusWasGeneratedFromLength = false;
  double? _lockedPipeLength;
  double? _lockedArcAngleDeg;
  bool _showPipeLengthHelper = false;
  // Controllers
  final measurement1Ctrl =
      TextEditingController(); // Stub Height / Arc Box-to-Box Length
  final measurement2Ctrl = TextEditingController(); // Number of Shots
  final measurement3Ctrl =
      TextEditingController(); // Finished outside leg length (optional)
  final customStandoffCtrl = TextEditingController();
  final radiusCtrl = TextEditingController();
  final boxToBoxCtrl =
      TextEditingController(); // Arc Only total run / box-to-box length
  final arcAngleCtrl = TextEditingController();

  // Radius-from-pipe-length popup controllers
  final pipeLengthRadiusCtrl = TextEditingController();
  final pipeLengthArcAngleCtrl = TextEditingController();
  // Output variables
  String markAOut = '';
  String markBOut = '';
  String markCOut = '';
  String spacingOut = '';
  String shotsOut = '';
  String anglePerShotOut = '';
  String? _layoutWarning;
  bending_data.Segmented90Layout? _stubLayout;
  bending_data.Segmented90Layout? _baseStubLayout;
  RigidConduitAllowances _allowances = const RigidConduitAllowances();

  bool get _canAdjustRigidStub => _selectedConduitType == BoxLayoutConduitType.grc &&
      _segmentedMode == SegmentedMode.stubbed90 && _baseStubLayout?.warning == null &&
      (_baseStubLayout?.cutLength ?? 0) > 0 && _baseStubLayout!.cutLength! <= 120;

  bool _validAllowances(RigidConduitAllowances value) {
    final layout = _baseStubLayout!;
    final cut = layout.cutLength!;
    return value.adjustCut(cut) <= 120 && value.fits(
      markA: layout.marks.first, markB: layout.marks.last, cut: cut,
      centerA: layout.midpoint - layout.developedLength / 2,
      centerB: layout.midpoint + layout.developedLength / 2);
  }

  Future<void> _editRigidAllowances() async {
    final value = await showRigidConduitAllowances(context, current: _allowances,
      pipeSize: _selectedPipeSize, ends: RigidAllowanceEnds.stubFromLeft,
      isValid: _validAllowances);
    if (!mounted || value == null) return;
    setState(() => _allowances = value);
    calculate();
  }
  bool _showAllMarks = false;
  bending_data.Bender? _referenceBender;
  List<bending_data.Bender> _customReferenceBenders = [];
  bending_data.BendingMethod _markMethod =
      bending_data.BendingMethod.centerline;
  bool _reverseEndShots = false;
  Map<String, dynamic>? _selectedArcLayout;

// Arc Only output variables
  String boxToBoxOut = '';
  String arcAngleOut = '';
  String recommendedBendAngleOut = '';
  String sticksRequiredOut = '';
  String firstOffsetOut = '';
  String bendsFirstStickOut = '';
  String lastBendFromEndOut = '';
  String finalStickCutOut = '';
  String option3Out = '';
  String option4Out = '';
  String option5Out = '';
  String option6Out = '';
  bool _showArcOptions = false;
  double? _selectedArcOptionDeg;

  Map<String, dynamic>? _arcOption3;
  Map<String, dynamic>? _arcOption4;
  Map<String, dynamic>? _arcOption5;
  Map<String, dynamic>? _arcOption6;
  Map<String, dynamic>? _arcCouplingAlternative;
  final _arcOptionsKey = GlobalKey();
  // Keypad state
  bool _isKeypadVisible = false;
  TextEditingController? _activeController;
  bool _isNameEntryMode = false;
  String _customBenderName = '';

  bool _hasViewedInfo = false;

  @override
  void initState() {
    super.initState();
    _loadRememberedReferenceSetup();
    _infoAnimCtrl = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();

    final allInputCtrls = [
      measurement1Ctrl,
      measurement2Ctrl,
      measurement3Ctrl,
      radiusCtrl,
      boxToBoxCtrl,
      arcAngleCtrl,
      customStandoffCtrl,
    ];
    for (var ctrl in allInputCtrls) {
      ctrl.addListener(_updateCalculateButtonState);
    }
  }

  @override
  void dispose() {
    _workflowScroll.dispose();
    _infoAnimCtrl.dispose();
    final allCtrls = [
      measurement1Ctrl,
      measurement2Ctrl,
      measurement3Ctrl,
      radiusCtrl,
      boxToBoxCtrl,
      arcAngleCtrl,
      pipeLengthRadiusCtrl,
      pipeLengthArcAngleCtrl,
      customStandoffCtrl,
    ];

    for (var ctrl in allCtrls) {
      ctrl.removeListener(_updateCalculateButtonState);
      ctrl.dispose();
    }

    super.dispose();
  }

  void _updateCalculateButtonState() {
    final bool hasRadius = radiusCtrl.text.isNotEmpty;
    final bool hasPipeSize = _selectedPipeSize != null;

    final bool isStubMode = _segmentedMode == SegmentedMode.stubbed90;

    final bool hasShots = _parseInches(measurement2Ctrl.text).round() > 0;
    final bool hasStub = _parseInches(measurement1Ctrl.text) > 0;

    final bool hasArcLength = boxToBoxCtrl.text.isNotEmpty;
    final bool hasArcAngle = arcAngleCtrl.text.isNotEmpty;

    final bool hasArcInput = _segmentedMode == SegmentedMode.arcOnly
        ? (_arcInputMode == ArcInputMode.boxToBox ? hasArcLength : hasArcAngle)
        : true;

    final bool isReady = hasRadius &&
        hasPipeSize &&
        (!isStubMode || (hasShots && hasStub)) &&
        (_segmentedMode != SegmentedMode.arcOnly || hasArcInput);

    if (isReady != _isCalculateReady) {
      setState(() {
        _isCalculateReady = isReady;
      });
    }
  }

  void _resetToStep(int step) {
    _hideKeypad();
    setState(() {
      _currentStep = step;
      _resultsOnly = false;
      _resultTip = null;
      _isBenderExpanded = step == 0;
      _isRadiusExpanded = step == 1;
      _isDetailsExpanded = step == 2;

      if (step < 4) {
        _isResultsExpanded = false;
        markAOut = '';
        markBOut = '';
        markCOut = '';
        spacingOut = '';
        shotsOut = '';
        anglePerShotOut = '';
        _layoutWarning = null;
      }
    });
  }

  void _startNewBend({bool clearSetup = false}) {
    final repeat = clearSetup ? null : currentBenderSetup;
    setState(() {
      clearActiveBenderSetup();
      _allowances = const RigidConduitAllowances();
      _baseStubLayout = null;
      _resultsOnly = false;
      _resultTip = null;
      _layoutWarning = null;
      measurement1Ctrl.clear();
      measurement2Ctrl.clear();
      measurement3Ctrl.clear();
      radiusCtrl.clear();
      customStandoffCtrl.clear();
      boxToBoxCtrl.clear();
      arcAngleCtrl.clear();
      pipeLengthRadiusCtrl.clear();
      pipeLengthArcAngleCtrl.clear();
      _showPipeLengthHelper = false;

      _selectedPipeSize = null;
      _selectedConduitType = BoxLayoutConduitType.emt;

      _surfaceFollowed = SurfaceFollowed.inside;
      _supportType = SupportType.surface;
      _strutSizeOption = StrutSizeOption.oneAndFiveEighths;
      _segmentedMode = SegmentedMode.stubbed90;
      _bendTypeConfirmed = false;
      _arcInputMode = ArcInputMode.boxToBox;

      markAOut = '';
      markBOut = '';
      markCOut = '';
      spacingOut = '';
      shotsOut = '';
      anglePerShotOut = '';

      recommendedBendAngleOut = '';
      option3Out = '';
      option4Out = '';
      option5Out = '';
      option6Out = '';

      boxToBoxOut = '';
      arcAngleOut = '';
      sticksRequiredOut = '';
      firstOffsetOut = '';
      bendsFirstStickOut = '';
      lastBendFromEndOut = '';
      finalStickCutOut = '';

      _isCalculateReady = false;
      _isResultsExpanded = false;
      _currentStep = 0;
      _isBenderExpanded = true;
      _isRadiusExpanded = false;
      _isDetailsExpanded = false;
      _showArcOptions = false;
      _selectedArcOptionDeg = null;
      _arcOption3 = null;
      _arcOption4 = null;
      _arcOption5 = null;
      _arcOption6 = null;
      _selectedArcLayout = null;
      _referenceBender = null;
      _markMethod = bending_data.BendingMethod.centerline;
      _reverseEndShots = false;
      _arcCouplingAlternative = null;
      _radiusWasGeneratedFromLength = false;
      _lockedPipeLength = null;
      _lockedArcAngleDeg = null;
      _activeController = null;
      _isKeypadVisible = false;
    });
    if (_workflowScroll.hasClients) _workflowScroll.jumpTo(0);
    if (repeat != null) _usePreviousSetup(repeat);
  }

  String fmtInches(double x, {bool addInchMark = true}) {
    if (x == 0) return addInchMark ? '0"' : '0';

    final sign = x < 0 ? -1 : 1;
    double ax = x.abs();
    int whole = ax.floor();
    double frac = ax - whole;
    int sixteenths = (frac * 16).round();

    if (sixteenths == 16) {
      whole += 1;
      sixteenths = 0;
    }

    String fracStr = '';
    if (sixteenths > 0) {
      int g = _gcd(sixteenths, 16);
      int num = sixteenths ~/ g;
      int den = 16 ~/ g;
      fracStr = '$num/$den';
    }

    final body = (whole == 0 && fracStr.isNotEmpty)
        ? fracStr
        : (fracStr.isNotEmpty ? '$whole $fracStr' : '$whole');

    return '${sign < 0 ? '-' : ''}$body${addInchMark ? '"' : ''}';
  }

  int _gcd(int a, int b) {
    while (b != 0) {
      final t = b;
      b = a % b;
      a = t;
    }
    return a.abs();
  }

  double _parseInches(String text) {
    if (text.isEmpty) return 0.0;

    try {
      text = text.replaceAll('"', '').trim();

      double total = 0.0;

      if (text.contains(' ')) {
        final parts = text.split(' ');
        total += double.tryParse(parts[0]) ?? 0.0;

        if (parts.length > 1 && parts[1].contains('/')) {
          final fracParts = parts[1].split('/');
          final num = double.tryParse(fracParts[0]) ?? 0.0;
          final den = double.tryParse(fracParts[1]) ?? 1.0;
          if (den != 0) total += num / den;
        }
      } else if (text.contains('/')) {
        final fracParts = text.split('/');
        final num = double.tryParse(fracParts[0]) ?? 0.0;
        final den = double.tryParse(fracParts[1]) ?? 1.0;
        if (den != 0) total += num / den;
      } else {
        total = double.tryParse(text) ?? 0.0;
      }

      return total;
    } catch (_) {
      return 0.0;
    }
  }

  double _parseDegrees(String text) {
    if (text.isEmpty) return 0.0;
    text = text.replaceAll('°', '').replaceAll('"', '').trim();
    return double.tryParse(text) ?? 0.0;
  }

  bool _isAngleController(TextEditingController controller) {
    return controller == arcAngleCtrl || controller == pipeLengthArcAngleCtrl;
  }

  String _formatDegrees(double value) {
    if (!value.isFinite) return '';
    if ((value - value.roundToDouble()).abs() < 0.0001) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
  }

  double _sanitizeArcAngle(double value) {
    if (!value.isFinite) return 0.0;
    return value.clamp(0.0, 360.0);
  }

  Map<String, String> _getFilteredPipeSizes() {
    return bending_data.pipeSizes;
  }

  double _currentPipeOD() {
    if (_selectedPipeSize == null) return 0.0;

    return (_selectedConduitType == BoxLayoutConduitType.emt
            ? bending_data.emtOD[_selectedPipeSize]
            : bending_data.grcOD[_selectedPipeSize]) ??
        0.0;
  }

  double _currentStandoff() {
    if (_supportType == SupportType.surface) return 0.0;

    switch (_strutSizeOption) {
      case StrutSizeOption.sevenEighths:
        return 0.875;
      case StrutSizeOption.oneAndFiveEighths:
        return 1.625;
      case StrutSizeOption.custom:
        return _parseInches(customStandoffCtrl.text);
    }
  }

  double? _computedAdjustedBendRadius() {
    final double measuredRadius = _parseInches(radiusCtrl.text);
    final double pipeOD = _currentPipeOD();
    final double standoff = _currentStandoff();

    if (measuredRadius <= 0 || pipeOD <= 0) return null;

    final double adjustedRadius = bending_data.segmentedCenterlineRadius(
            measuredRadius: measuredRadius,
            pipeOD: pipeOD,
            support: standoff,
            followsInside: _surfaceFollowed == SurfaceFollowed.inside) -
        pipeOD / 2;

    if (!adjustedRadius.isFinite || adjustedRadius <= 0) return null;
    return adjustedRadius;
  }

  double? _computedCenterlineRadius() {
    final double measuredRadius = _parseInches(radiusCtrl.text);
    final double pipeOD = _currentPipeOD();
    final double standoff = _currentStandoff();

    if (measuredRadius <= 0 || pipeOD <= 0) return null;

    final double clr = bending_data.segmentedCenterlineRadius(
        measuredRadius: measuredRadius,
        pipeOD: pipeOD,
        support: standoff,
        followsInside: _surfaceFollowed == SurfaceFollowed.inside);
    if (!clr.isFinite || clr <= 0) return null;
    return clr;
  }

  double? _radiusFromPipeLength({
    required double pipeLength,
    required double arcAngleDeg,
  }) {
    final double pipeOD = _currentPipeOD();
    final double standoff = _currentStandoff();

    if (pipeLength <= 0 || arcAngleDeg <= 0 || pipeOD <= 0) return null;

    final double denominator = (arcAngleDeg / 360.0) * (2 * math.pi);
    if (denominator <= 0) return null;

    // Step 1: Solve CENTERLINE radius
    final double clr =
        bending_data.segmentedRadiusFromLength(pipeLength, arcAngleDeg);

    // Return the measured surface radius: this must invert the conversion.
    final double adjustedRadius = bending_data.segmentedMeasuredRadius(
        centerlineRadius: clr,
        pipeOD: pipeOD,
        support: standoff,
        followsInside: _surfaceFollowed == SurfaceFollowed.inside);
    if (!adjustedRadius.isFinite || adjustedRadius <= 0) return null;

    return adjustedRadius;
  }

  void calculate() {
    if (!_isCalculateReady) return;

    final double? adjustedRadius = _computedCenterlineRadius();
    if (adjustedRadius == null ||
        adjustedRadius <= 0 ||
        _selectedPipeSize == null) {
      return;
    }

    final double radius = adjustedRadius;

    final double pipeOD = (_selectedConduitType == BoxLayoutConduitType.emt
            ? bending_data.emtOD[_selectedPipeSize]
            : bending_data.grcOD[_selectedPipeSize]) ??
        0.0;

    double markA = 0.0;
    double markB = 0.0;
    double markC = 0.0;
    _layoutWarning = null;
    _resultTip = null;
    _stubLayout = null;
    _baseStubLayout = null;
    _showAllMarks = false;

    // Clear arc-only outputs before reusing
    boxToBoxOut = '';
    arcAngleOut = '';
    recommendedBendAngleOut = '';
    sticksRequiredOut = '';
    firstOffsetOut = '';
    bendsFirstStickOut = '';
    lastBendFromEndOut = '';
    finalStickCutOut = '';
    option3Out = '';
    option4Out = '';
    option5Out = '';
    option6Out = '';

    if (_segmentedMode == SegmentedMode.arcOnly) {
      _allowances = const RigidConduitAllowances();
      final byAngle = _arcInputMode == ArcInputMode.arcAngle;
      final enteredAngle = _parseDegrees(arcAngleCtrl.text);
      final lockedLength = _lockedPipeLength;
      final lockedAngle = _lockedArcAngleDeg;
      final lockedRadius = _radiusWasGeneratedFromLength &&
              byAngle &&
              lockedLength != null &&
              lockedAngle != null &&
              _formatDegrees(lockedAngle) == arcAngleCtrl.text
          ? _radiusFromPipeLength(
              pipeLength: lockedLength, arcAngleDeg: lockedAngle)
          : null;
      final useLockedLength = lockedRadius != null &&
          fmtInches(lockedRadius, addInchMark: false) == radiusCtrl.text;
      final runLength = byAngle
          ? (useLockedLength
              ? lockedLength!
              : bending_data.segmentedDevelopedLength(radius, enteredAngle))
          : _parseInches(boxToBoxCtrl.text);
      if (!runLength.isFinite || runLength <= 0) return;

      final actualArcAngleDeg = byAngle
          ? (useLockedLength ? lockedAngle! : enteredAngle)
          : bending_data.segmentedAngleFromLength(radius, runLength);

      Map<String, dynamic> buildArcOption(double targetDeg) =>
          bending_data.calculateSegmentedArcOption(
              targetDeg: targetDeg,
              actualArcAngleDeg: actualArcAngleDeg,
              runLength: runLength);

      final option3 = buildArcOption(3.0);
      final option4 = buildArcOption(4.0);
      final option5 = buildArcOption(5.0);
      final option6 = buildArcOption(6.0);

      final options = [option3, option4, option5, option6];
      options.sort(
          (a, b) => (a['score'] as double).compareTo(b['score'] as double));

      final best = options.first;
      final alternative = best['hitsCoupling'] == true
          ? bending_data.findSegmentedArcCouplingAlternative(
              actualArcAngleDeg: actualArcAngleDeg, runLength: runLength)
          : null;

      setState(() {
        boxToBoxOut = fmtInches(runLength);
        arcAngleOut = '${_formatDegrees(actualArcAngleDeg)}°';

        _arcOption3 = option3;
        _arcOption4 = option4;
        _arcOption5 = option5;
        _arcOption6 = option6;
        _arcCouplingAlternative = alternative;

        _showArcOptions = false;
        _selectedArcOptionDeg = best['targetDeg'] as double;

        _currentStep = 4;
        _isResultsExpanded = true;
        _isBenderExpanded = false;
        _isRadiusExpanded = false;
        _isDetailsExpanded = false;
        _hideKeypad();
      });

      _applySelectedArcOption(alternative ?? best);
      _revealResults();
      return;
    } else {
      final int shots = _parseInches(measurement2Ctrl.text).round();
      if (shots <= 0) return;

      final double stubHeight = _parseInches(measurement1Ctrl.text);
      final double legLength = _parseInches(measurement3Ctrl.text);
      if (stubHeight <= 0) return;
      bending_data.Segmented90Layout layout;
      try {
        layout = bending_data.calculateSegmented90(
            centerlineRadius: radius,
            pipeOD: pipeOD,
            stubHeight: stubHeight,
            shots: shots,
            legLength: legLength > 0 ? legLength : null);
      } on ArgumentError catch (_) {
        setState(() {
          _layoutWarning = 'These inputs cannot produce usable marks. '
              'Check the radius, dimensions and shot count.';
          _currentStep = 4;
          _isResultsExpanded = true;
          _isDetailsExpanded = false;
        });
        _hideKeypad();
        _revealResults();
        return;
      }
      _baseStubLayout = layout;
      if (!_canAdjustRigidStub || (_allowances.isAdjusted && !_validAllowances(_allowances))) {
        if (_allowances.isAdjusted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Previous allowances do not fit this single-piece bend. Review and re-enter them.')));
        }
        _allowances = const RigidConduitAllowances();
      }
      if (_allowances.isAdjusted) {
        layout = bending_data.Segmented90Layout(centerlineRadius: layout.centerlineRadius,
          developedLength: layout.developedLength, midpoint: layout.midpoint + _allowances.start,
          spacing: layout.spacing, marks: layout.marks.map((mark) => mark + _allowances.start).toList(),
          anglePerShot: layout.anglePerShot, cutLength: _allowances.adjustCut(layout.cutLength!),
          warning: layout.warning);
      }
      final anglePerShot = layout.anglePerShot;
      markA = layout.marks.first;
      markB = layout.marks.last;
      markC = layout.cutLength ?? 0;
      setState(() {
        _stubLayout = layout;
        _layoutWarning = layout.warning;
        markAOut = fmtInches(markA);
        markBOut = fmtInches(markB);
        markCOut =
            layout.cutLength == null ? 'Enter leg length' : fmtInches(markC);
        spacingOut = fmtInches(layout.spacing);
        shotsOut = '$shots';
        anglePerShotOut = anglePerShot % 1 == 0
            ? '${anglePerShot.toStringAsFixed(0)}°'
            : '${anglePerShot.toStringAsFixed(1)}°';

        _currentStep = 4;
        _isResultsExpanded = true;
        _isBenderExpanded = false;
        _isRadiusExpanded = false;
        _isDetailsExpanded = false;
        _hideKeypad();
      });
      _revealResults();
    }
  }

  void _revealResults() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final results = _resultsKey.currentContext;
      if (!mounted || _currentStep != 4 || results == null) return;
      await Scrollable.ensureVisible(
        results,
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeInOutCubic,
      );
      if (!mounted || _currentStep != 4) return;
      setState(() => _resultsOnly = true);
      if (_workflowScroll.hasClients) _workflowScroll.jumpTo(0);
    });
  }

  void _applySelectedArcOption(Map<String, dynamic> option) {
    final double perBend = option['actualAnglePerBend'] as double;

    setState(() {
      _selectedArcOptionDeg = option['targetDeg'] as double;
      _selectedArcLayout = option;

      spacingOut = fmtInches(option['spacing'] as double);
      bendsFirstStickOut = '${option['bendMarks']}';

      recommendedBendAngleOut =
          '${_formatDegrees(option['targetDeg'] as double)}° target';

      anglePerShotOut = perBend % 1 == 0
          ? '${perBend.toStringAsFixed(0)}°'
          : '${perBend.toStringAsFixed(1)}°';

      markAOut = fmtInches(option['firstBendFromStart'] as double);
      markBOut = fmtInches(option['lastBendFromEnd'] as double);

      sticksRequiredOut = '${option['sticksRequired']}';
      finalStickCutOut = fmtInches(option['finalStickCut'] as double);

      lastBendFromEndOut =
          (option['hitsCoupling'] as bool) ? 'Warning: bend near coupling' : '';
    });
  }

  void _adjustArcShotCount(Map<String, dynamic> layout, int shots) {
    final totalAngle = (layout['actualAnglePerBend'] as double) *
        (layout['bendMarks'] as int);
    _applySelectedArcOption(bending_data.calculateSegmentedArcOption(
      targetDeg: totalAngle / shots,
      actualArcAngleDeg: totalAngle,
      runLength: layout['runLength'] as double,
    ));
  }

  Widget _buildArcOptionButton(double targetDeg, Map<String, dynamic>? option) {
    if (option == null) return const SizedBox.shrink();

    final bool isActive = _selectedArcOptionDeg == targetDeg;
    final bool hasCoupling = option['hitsCoupling'] as bool;

    return Expanded(
      child: _buildSilverButton(
        label: hasCoupling
            ? '${targetDeg.toStringAsFixed(0)}° *'
            : '${targetDeg.toStringAsFixed(0)}°',
        height: 38,
        fontSize: 14,
        isActive: isActive,
        onTap: () => _applySelectedArcOption(option),
      ),
    );
  }

  void _advanceKeypadFocus() {
    // Confirm only the field being edited; the user chooses the next step.
    _hideKeypad();
  }

  void _onKeypadTap(String value) {
    if (_activeController == null) return;

    final controller = _activeController!;
    final text = controller.text;
    final bool isAngleField = _isAngleController(controller);

    if (value == '⌫') {
      if (text.isNotEmpty) {
        controller.text = text.substring(0, text.length - 1);
      }
    } else if (value == '✔') {
      if (controller.text.isNotEmpty) {
        if (isAngleField) {
          final degreeValue = _sanitizeArcAngle(_parseDegrees(controller.text));
          controller.text = _formatDegrees(degreeValue);
        } else {
          final decimalValue = _parseInches(controller.text);
          controller.text = controller == measurement2Ctrl
              ? decimalValue.round().toString()
              : fmtInches(decimalValue, addInchMark: false);
        }
      }
      _advanceKeypadFocus();
      if (controller == pipeLengthArcAngleCtrl) _useRadiusFromLength();
    } else {
      if (!isAngleField &&
          value.contains('/') &&
          text.isNotEmpty &&
          !text.endsWith(' ')) {
        final lastChar = text.characters.last;
        if (lastChar != ' ' && int.tryParse(lastChar) != null) {
          controller.text += ' ';
        }
      }
      controller.text += value;
    }

    _updateCalculateButtonState();
    if (_currentStep == 1 &&
        (controller == radiusCtrl ||
            controller == customStandoffCtrl ||
            controller == pipeLengthRadiusCtrl ||
            controller == pipeLengthArcAngleCtrl) &&
        value != '✔') {
      setState(() {});
    }
    if (_currentStep == 1 &&
        controller == radiusCtrl &&
        text.isEmpty &&
        radiusCtrl.text.isNotEmpty) {
      _scrollToSection(_radiusBottomKey, alignment: 1);
    }
  }

  void _showKeypad(TextEditingController controller) {
    if (controller.text.isNotEmpty) {
      controller.clear();
    }
    setState(() {
      _activeController = controller;
      _isKeypadVisible = true;
    });
    if (_currentStep == 2) _scrollToSection(_detailsNextKey, alignment: 1);
    if (controller == customStandoffCtrl) {
      _scrollToSection(_radiusBottomKey, alignment: 1);
    }
  }

  void _scrollToSection(GlobalKey key, {double alignment = 0}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = key.currentContext;
      if (!mounted || target == null) return;
      Scrollable.ensureVisible(target,
          alignment: alignment,
          alignmentPolicy: alignment == 1 && key != _radiusBottomKey
              ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
              : ScrollPositionAlignmentPolicy.explicit,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic);
    });
  }

  void _hideKeypad() {
    setState(() {
      if (_activeController != null && _activeController!.text.isNotEmpty) {
        if (_isAngleController(_activeController!)) {
          final degreeValue =
              _sanitizeArcAngle(_parseDegrees(_activeController!.text));
          _activeController!.text = _formatDegrees(degreeValue);
        } else {
          final decimalValue = _parseInches(_activeController!.text);
          _activeController!.text = _activeController == measurement2Ctrl
              ? decimalValue.round().toString()
              : fmtInches(decimalValue, addInchMark: false);
        }
      }
      _activeController = null;
      _isKeypadVisible = false;
    });

    _updateCalculateButtonState();
  }

  Future<void> _openRadiusFinderScreen() async {
    final double? solvedRadius = await Navigator.push<double>(
      context,
      MaterialPageRoute(
        builder: (_) => const RadiusArcFinderScreen(returnRadiusToCaller: true),
      ),
    );

    if (!mounted || solvedRadius == null || solvedRadius <= 0) return;

    setState(() {
      radiusCtrl.text = fmtInches(solvedRadius, addInchMark: false);
    });

    _updateCalculateButtonState();
  }

  Future<void> _showPipeLengthRadiusDialog() async {
    pipeLengthRadiusCtrl.clear();
    pipeLengthArcAngleCtrl.clear();

    await showDialog(
      context: context,
      builder: (context) {
        TextEditingController? localActiveController;
        String resultText = '';

        String formatDegrees(double value) {
          if (value % 1 == 0) {
            return value.toStringAsFixed(0);
          }
          return value.toStringAsFixed(1);
        }

        return StatefulBuilder(
          builder: (context, setLocalState) {
            void solve() {
              final double pipeLength = _parseInches(pipeLengthRadiusCtrl.text);
              final double arcAngle =
                  _parseDegrees(pipeLengthArcAngleCtrl.text);

              final double? solvedRadius = _radiusFromPipeLength(
                pipeLength: pipeLength,
                arcAngleDeg: arcAngle,
              );

              setLocalState(() {
                resultText =
                    solvedRadius == null ? '' : fmtInches(solvedRadius);
              });
            }

            void localShowKeypad(TextEditingController controller) {
              setLocalState(() {
                localActiveController = controller;
              });
            }

            void localHideKeypad() {
              setLocalState(() {
                if (localActiveController == pipeLengthRadiusCtrl &&
                    localActiveController!.text.isNotEmpty) {
                  final decimalValue =
                      _parseInches(localActiveController!.text);
                  localActiveController!.text =
                      fmtInches(decimalValue, addInchMark: false);
                } else if (localActiveController == pipeLengthArcAngleCtrl &&
                    localActiveController!.text.isNotEmpty) {
                  final degreeValue =
                      _parseDegrees(localActiveController!.text);
                  localActiveController!.text = formatDegrees(degreeValue);
                }

                localActiveController = null;
              });

              solve();
            }

            void localOnKeypadTap(String value) {
              if (localActiveController == null) return;

              final controller = localActiveController!;
              final text = controller.text;

              if (value == '⌫') {
                if (text.isNotEmpty) {
                  controller.text = text.substring(0, text.length - 1);
                }
              } else if (value == '✔') {
                localHideKeypad();
                return;
              } else {
                if (controller == pipeLengthRadiusCtrl &&
                    value.contains('/') &&
                    text.isNotEmpty &&
                    !text.endsWith(' ')) {
                  final lastChar = text.characters.last;
                  if (lastChar != ' ' && int.tryParse(lastChar) != null) {
                    controller.text += ' ';
                  }
                }
                controller.text += value;
              }

              solve();
              setLocalState(() {});
            }

            Widget localField(
              String label,
              TextEditingController controller, {
              String? suffix,
            }) {
              final bool isActive = localActiveController == controller;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(fontSize: 16, color: kLight),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 140,
                      height: 48,
                      child: GestureDetector(
                        onTap: () => localShowKeypad(controller),
                        child: AbsorbPointer(
                          child: TextField(
                            controller: controller,
                            readOnly: true,
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 18, color: kLight),
                            decoration: InputDecoration(
                              suffixText: suffix,
                              suffixStyle:
                                  const TextStyle(fontSize: 18, color: kLight),
                              isDense: true,
                              filled: true,
                              fillColor: kBlack.withAlpha(128),
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(4),
                                borderSide: BorderSide(
                                  color:
                                      isActive ? kGreen : kGreen.withAlpha(100),
                                  width: isActive ? 2 : 1.5,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(4),
                                borderSide:
                                    const BorderSide(color: kGreen, width: 2),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            return AlertDialog(
              backgroundColor: const Color(0xFF212121),
              title: const Text(
                'Radius from Pipe Length',
                style: TextStyle(color: kLight),
              ),
              contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    localField('Pipe Length', pipeLengthRadiusCtrl),
                    const SizedBox(height: 8),
                    localField(
                      'Arc Angle (0–360°)',
                      pipeLengthArcAngleCtrl,
                      suffix: '°',
                    ),
                    const SizedBox(height: 14),
                    if (resultText.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: kBlack.withAlpha(128),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: kGreen, width: 1.5),
                        ),
                        child: Text(
                          'Radius: $resultText',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: kLight,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    NumericInputKeypad(onTap: localOnKeypadTap),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final double pipeLength =
                        _parseInches(pipeLengthRadiusCtrl.text);
                    final double arcAngle =
                        _parseDegrees(pipeLengthArcAngleCtrl.text);

                    final double? solvedRadius = _radiusFromPipeLength(
                      pipeLength: pipeLength,
                      arcAngleDeg: arcAngle,
                    );

                    if (solvedRadius == null) return;

                    setState(() {
                      radiusCtrl.text =
                          fmtInches(solvedRadius, addInchMark: false);

                      arcAngleCtrl.text =
                          _formatDegrees(_sanitizeArcAngle(arcAngle));

                      _arcInputMode = ArcInputMode.arcAngle;

                      _radiusWasGeneratedFromLength = true;
                      _lockedPipeLength = pipeLength;
                      _lockedArcAngleDeg = arcAngle;
                    });

                    _updateCalculateButtonState();
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    'Use This Radius',
                    style:
                        TextStyle(color: kGreen, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showHelpDialog() {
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
          'Segmented 90 Help',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 22,
          ),
        ),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _helpItem('Step 1: Conduit & Mode',
                    'Choose EMT or Rigid and a pipe size. Select Stub 90 for a full 90-degree bend with a specified stub height, or Arc Only for a curve. Then choose the mark reference in Bending Method.'),
                const SizedBox(height: 12),
                _helpItem('Step 2: Radius Setup',
                    'Enter your measured radius. Use "Find Radius" tool, or "From Length" if you only know the total pipe length.'),
                const SizedBox(height: 12),
                _helpItem('Step 3: Bending Details',
                    'Specify "shots" (number of bends) for the 90, or enter dimensions for the Arc.'),
                const SizedBox(height: 12),
                _helpItem('Step 4: Results',
                    'Marks are measured from the stub end. The 90-degree layout centers the shots around the bend midpoint and uses fractional repeat spacing. Show all marks lists the same layout for one tape pull. Rounded spacing gives approximate finished dimensions. Confirm that your bender supports the conduit and shot spacing; hydraulic ram-travel values are equipment-specific.'),
                const SizedBox(height: 16),
                const Text(
                  'Developed Length is automatically solved to ensure spacing is exact across the entire curve.',
                  style: TextStyle(
                      color: Colors.white60,
                      fontSize: 14,
                      fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
        ),
        actions: [HelpVideoActions(screen: 'Segmented 90 + Radius', onClose: () => Navigator.pop(context))],
      ),
    );
  }

  Widget _helpItem(String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: kGreen, fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 2),
          Text(desc,
              style: const TextStyle(color: Colors.white70, fontSize: 14)),
        ],
      ),
    );
  }

  void _setShotPreset(int shots) {
    _hideKeypad();
    setState(() {
      measurement2Ctrl.text = shots.toString();
    });
    _updateCalculateButtonState();
  }

  Future<void> _loadRememberedReferenceSetup() async {
    final custom = await bending_data.BenderStore.load();
    if (!mounted) return;
    setState(() => _customReferenceBenders = custom);
    await loadPreviousBenderSetup(custom);
  }

  void _usePreviousSetup(bending_data.Bender previous) {
    setState(() {
      _selectedPipeSize = previous.conduitSize;
      _selectedConduitType = previous.conduitType == bending_data.ConduitType.emt
          ? BoxLayoutConduitType.emt : BoxLayoutConduitType.grc;
    });
    _selectReferenceBender(previous);
  }

  void _updateBenderData() {
    final compatible = compatibleLastBender(brand: _referenceBender?.brand,
      size: _selectedPipeSize, type: _referenceConduitType, custom: _customReferenceBenders);
    if (compatible != null && _referenceBenders.contains(compatible)) {
      _selectReferenceBender(compatible);
    }
    if (_referenceBender != null &&
        !_referenceBenders.contains(_referenceBender)) {
      setState(() {
        _referenceBender = null;
        _markMethod = bending_data.BendingMethod.centerline;
        _reverseEndShots = false;
      });
    }
    _updateCalculateButtonState();
  }

  Widget _buildInfoBar() {
    String infoText = '';

    if (_currentStep == 0) {
      infoText = _bendTypeConfirmed && _selectedPipeSize != null
          ? _bendingMethodTips()
          : 'Select pipe type and size. Choose a bender if you want notch or hook '
              'marks, then select Stub 90 or Arc Only.';
      if (_bendTypeConfirmed && _segmentedMode == SegmentedMode.arcOnly &&
          _markMethod != bending_data.BendingMethod.centerline) {
        infoText += '\n\nUse reverse feed if you plan to turn the pipe end for '
            'end for the last shot on each piece.';
      }
    } else if (_currentStep == 1) {
      if (_showPipeLengthHelper) {
        infoText =
            'From Length: Enter your cut pipe length and desired arc angle. The tool will calculate the exact radius needed to fit that length.';
      } else if (radiusCtrl.text.isNotEmpty) {
        infoText =
            'Choose Surface & Support: Selecting Inside/Outside and Mount type solves for the Adjusted Radius by compensating for pipe thickness and standoff.';
      } else {
        infoText =
            'Enter a measured radius, or use the "Find Radius" tool. Choose "From Length" to solve radius based on a specific cut length of pipe.';
      }
    } else if (_currentStep == 2) {
      if (_segmentedMode == SegmentedMode.stubbed90) {
        infoText =
            'Stubbed 90: Enter your vertical Stub height and optional Leg. Shots determines how many small bends form the 90° turn.';
      } else {
        infoText =
            'Arc Angle uses degrees of sweep around the curve. Box-to-Box '
            'uses the developed length measured along the curve from one '
            'end to the other. Enter whichever measurement you have.';
      }
    } else if (_currentStep == 3) {
      infoText = 'Step 4: All inputs ready. Press CALCULATE to see results.';
    } else if (_currentStep == 4) {
      if (_segmentedMode == SegmentedMode.arcOnly) {
        infoText =
            'On a single piece with extra stock, center the developed arc '
            'on the pipe. Aim for 3″ or more beyond the end marks and check '
            'what your bender needs. You may need to reverse the feed near '
            'an end if your setup has room. Open Show all marks to lay out the shots.';
        if ((int.tryParse(sticksRequiredOut) ?? 0) > 1) {
          infoText += '\n\nStick estimates assume 10-foot stock. Check '
              'room at both ends of each piece, including at couplings. '
              'In More Options, a star flags a bend within 2″ of a planned joint.';
        }
      } else {
        infoText = 'Measure all marks from the stub end. Mark A and Mark B '
            'locate the first and last bend centers. Mark C is the cut length. '
            'Bend Angle is the angle for each shot.\n\n';
        infoText += _markMethod == bending_data.BendingMethod.centerline
            ? 'Start at Mark A and repeat the spacing, or open Show all marks '
                'to lay out the shots in one tape pull. Bender fit and '
                'springback depend on your equipment.'
            : 'Open Show all marks for the $_markReferenceLabel positions '
                'to align your bender.';
        if (_stubLayout != null) {
          infoText +=
              '\n\nBonus tip\nCut a scrap piece of conduit to $spacingOut, '
              'the spacing between bends. Start at the first mark for your '
              'chosen reference. Line up one end of '
              'the spacer with your last mark and mark at the other end. Repeat '
              'for each shot, then check against the last layout mark.';
        }
      }
    }

    if (_resultTip != null) infoText = _resultTip!;
    if (_currentStep == 4) {
      if (_layoutWarning != null) {
        infoText = _resultTip == null
            ? _layoutWarning!
            : '$_layoutWarning\n\n$infoText';
      }
    }
    if (_isKeypadVisible) {
      final field = _activeController == radiusCtrl
          ? 'radius'
          : _activeController == measurement2Ctrl
              ? 'shot count'
              : _activeController == measurement1Ctrl
                  ? 'stub height'
                  : _activeController == measurement3Ctrl
                      ? 'leg length'
                      : 'value';
      infoText =
          'Enter the $field, then tap the check mark to confirm and close the keypad. $infoText';
    }
    return CollapsibleTipsBar(
        key: ValueKey(_segmentedMode == SegmentedMode.arcOnly
            ? 'segmented-arc-tips-$_currentStep'
            : 'segmented-tips'),
        text: infoText,
        openRequest: _tipsOpenRequest,
        onCollapse: _currentStep == 4 && _resultTip != null
            ? () => setState(() => _resultTip = null)
            : null,
        highlightOnce: _currentStep == 1 && _isKeypadVisible,
        bottomMargin: _isKeypadVisible ? 2 : 8,
        large: true,
        horizontalMargin: 6);
  }

  Widget _buildGroupContainer({required Widget child, double inset = 4}) {
    return Container(
      padding: EdgeInsets.all(inset),
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC0C0C0), width: 1.5),
      ),
      child: child,
    );
  }

  Widget _buildSilverButton({
    required String label,
    VoidCallback? onTap,
    bool isActive = false,
    bool isApplied = false,
    bool isCheckmark = false,
    double height = 44,
    double fontSize = 15,
  }) {
    final bool isEnabled = onTap != null;

    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isApplied
              ? const [Color(0xFF20572C), Color(0xFF163B20)]
              : isActive
              ? const [Color(0xFF8A1010), Color(0xFFD12A2A)]
              : (isEnabled
                  ? const [Color(0xFF4E4E52), Color(0xFF2C3030)]
                  : [Colors.grey.shade800, Colors.grey.shade900]),
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isApplied ? kGreen : const Color(0xFF9E9E9E),
          width: 1.1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                    child: Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isEnabled ? Colors.white : Colors.grey.shade500,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w700,
                  ),
                )),
                if (isCheckmark) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.check_circle, color: kGreen, size: 24),
                ]
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _inlineField(
    String label,
    TextEditingController c, {
    VoidCallback? onTap,
    String? suffix,
  }) {
    final bool isActive = _activeController == c;
    final bool isReadOnly = onTap == null;
    final bool isEditable = !isReadOnly;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white70,
                  fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            key: ValueKey('segmented-field-$label'),
            onTap: isReadOnly ? null : () => _showKeypad(c),
            child: Container(
              width: 135,
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: kBlack.withAlpha(160),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isActive ? kGreen : Colors.white38,
                  width: isActive ? 1.8 : 1.2,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: AbsorbPointer(
                      child: TextField(
                        controller: c,
                        readOnly: true,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                            fontSize: 18,
                            color: kLight,
                            fontWeight: FontWeight.w800),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          suffixText: suffix,
                          suffixStyle: const TextStyle(
                              fontSize: 18,
                              color: kLight,
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _readOnlyValueField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white70,
                  fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 135,
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.centerRight,
            decoration: BoxDecoration(
              color: kBlack.withAlpha(160),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color:
                    value.isNotEmpty ? const Color(0xFFC0C0C0) : Colors.white38,
                width: 1.2,
              ),
            ),
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                  fontSize: 18, color: kLight, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _thinSectionDivider() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 14),
      height: 2,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Colors.transparent,
            Colors.white38,
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  Widget _buildPipeLengthHelper() {
    final double pipeLength = _parseInches(pipeLengthRadiusCtrl.text);
    final double arcAngle = _parseDegrees(pipeLengthArcAngleCtrl.text);

    final double? solvedRadius = _radiusFromPipeLength(
      pipeLength: pipeLength,
      arcAngleDeg: arcAngle,
    );

    final String resultText =
        solvedRadius == null ? '' : fmtInches(solvedRadius);

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: kBlack.withAlpha(90),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Radius from Pipe Length',
            style: TextStyle(
              color: kLight,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          _inlineField(
            'Pipe Length',
            pipeLengthRadiusCtrl,
            onTap: () => _showKeypad(pipeLengthRadiusCtrl),
            suffix: '"',
          ),
          const SizedBox(height: 8),
          _inlineField(
            'Arc Angle (0–360°)',
            pipeLengthArcAngleCtrl,
            onTap: () => _showKeypad(pipeLengthArcAngleCtrl),
            suffix: '°',
          ),
          const SizedBox(height: 10),
          _readOnlyValueField('Radius', resultText),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildSilverButton(
                  label: 'Cancel',
                  height: 38,
                  fontSize: 14,
                  onTap: () {
                    setState(() {
                      _showPipeLengthHelper = false;
                      pipeLengthRadiusCtrl.clear();
                      pipeLengthArcAngleCtrl.clear();
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSilverButton(
                  label: 'Use This Radius',
                  height: 38,
                  fontSize: 13,
                  onTap: solvedRadius == null
                      ? null
                      : _useRadiusFromLength,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _useRadiusFromLength() {
    final pipeLength = _parseInches(pipeLengthRadiusCtrl.text);
    final arcAngle = _sanitizeArcAngle(_parseDegrees(pipeLengthArcAngleCtrl.text));
    final solvedRadius =
        _radiusFromPipeLength(pipeLength: pipeLength, arcAngleDeg: arcAngle);
    if (solvedRadius == null) return;

    _hideKeypad();
    setState(() {
      radiusCtrl.text = fmtInches(solvedRadius, addInchMark: false);
      arcAngleCtrl.text = _formatDegrees(arcAngle);
      _arcInputMode = ArcInputMode.arcAngle;
      _radiusWasGeneratedFromLength = true;
      _lockedPipeLength = pipeLength;
      _lockedArcAngleDeg = arcAngle;
      _showPipeLengthHelper = false;
    });
    _updateCalculateButtonState();
    _scrollToSection(_radiusBottomKey, alignment: 1);
  }

  Widget _buildBenderSection() {
    return Column(children: [
      _buildGroupContainer(
        child: Column(children: [
          _buildSilverButton(
            label: '1. CONDUIT & MODE',
            fontSize: 19,
            height: 60,
            isActive: _currentStep == 0,
            onTap: () => _resetToStep(0),
          ),
          if (_isBenderExpanded)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                spacing: 6,
                children: [
                  _buildConduitTypeSelector(),
                  _buildPipeSizeSelector(),
                  if (_selectedPipeSize != null) _buildReferenceBender(),
                  if (previousBenderSetup case final previous? when
                      _selectedPipeSize == null && !bending_data.hydraulicBenderBrands.contains(previous.brand))
                    _buildSilverButton(
                      label: 'Use Previous',
                      height: 40,
                      onTap: () => _usePreviousSetup(previous),
                    ),
                  const Divider(height: 1, color: Colors.white24),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Text(
                        'Select Mode',
                        style: TextStyle(
                          color: Color(0xFFE0E0E0),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    spacing: 6,
                    children: [
                      Expanded(
                        child: _buildSilverButton(
                          label: 'Stub 90',
                          height: 40,
                          isActive: _segmentedMode == SegmentedMode.stubbed90,
                          onTap: () => _selectBendType(SegmentedMode.stubbed90),
                        ),
                      ),
                      Expanded(
                        child: _buildSilverButton(
                          label: 'Arc Only',
                          height: 40,
                          isActive: _segmentedMode == SegmentedMode.arcOnly,
                          onTap: () => _selectBendType(SegmentedMode.arcOnly),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ]),
      ),
      if (_isBenderExpanded && _bendTypeConfirmed && _selectedPipeSize != null) ...[
        const SizedBox(height: 6),
        _buildBendingMethodSection(),
      ],
    ]);
  }

  void _selectBendType(SegmentedMode mode) {
    setState(() {
      _segmentedMode = mode;
      _bendTypeConfirmed = true;
    });
    _updateCalculateButtonState();
  }

  Widget _buildRadiusSection() {
    final bool isEnabled = _currentStep >= 1;
    final double? adjustedRadius = _computedAdjustedBendRadius();
    final String adjustedRadiusText =
        adjustedRadius == null ? '' : fmtInches(adjustedRadius);
    final bool hasRadius = radiusCtrl.text.isNotEmpty;

    return _buildGroupContainer(
      child: Column(
        children: [
          _buildSilverButton(
            label: '2. RADIUS SETUP',
            fontSize: 19,
            height: 60,
            isActive: _currentStep == 1,
            onTap: isEnabled ? () => _resetToStep(1) : null,
          ),
          if (_isRadiusExpanded)
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!hasRadius) ...[
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: Text(
                          'Enter Radius',
                          style: TextStyle(
                            color: Color(0xFFE0E0E0),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _inlineField(
                      'Measured Radius',
                      radiusCtrl,
                      onTap: () => _showKeypad(radiusCtrl),
                      suffix: '"',
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: _buildSilverButton(
                            label: 'Find Radius',
                            height: 40,
                            fontSize: 14,
                            onTap: _openRadiusFinderScreen,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _buildSilverButton(
                            label: _showPipeLengthHelper
                                ? 'Hide Tool'
                                : 'From Length',
                            height: 40,
                            fontSize: 13,
                            isActive: _showPipeLengthHelper,
                            onTap: () {
                              setState(() {
                                _showPipeLengthHelper = !_showPipeLengthHelper;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    if (_showPipeLengthHelper) _buildPipeLengthHelper(),
                  ] else ...[
                    _inlineField(
                      'Radius',
                      radiusCtrl,
                      onTap: () => _showKeypad(radiusCtrl),
                      suffix: '"',
                    ),
                  ],
                  if (hasRadius) ...[
                    const SizedBox(height: 4),
                    _thinSectionDivider(),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: Text(
                          'Surface Followed',
                          style: TextStyle(
                            color: Color(0xFFE0E0E0),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: _buildSilverButton(
                            label: 'Inside Surface',
                            height: 40,
                            isActive:
                                _surfaceFollowed == SurfaceFollowed.inside,
                            onTap: () {
                              setState(() {
                                _surfaceFollowed = SurfaceFollowed.inside;
                              });
                              _updateCalculateButtonState();
                            },
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _buildSilverButton(
                            label: 'Outside Surface',
                            height: 40,
                            isActive:
                                _surfaceFollowed == SurfaceFollowed.outside,
                            onTap: () {
                              setState(() {
                                _surfaceFollowed = SurfaceFollowed.outside;
                              });
                              _updateCalculateButtonState();
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: Text(
                          'Support',
                          style: TextStyle(
                            color: Color(0xFFE0E0E0),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: _buildSilverButton(
                            label: 'Surface Mount',
                            height: 40,
                            isActive: _supportType == SupportType.surface,
                            onTap: () {
                              setState(() {
                                _supportType = SupportType.surface;
                              });
                              _updateCalculateButtonState();
                              if (_isKeypadVisible) {
                                _scrollToSection(_radiusBottomKey,
                                    alignment: 1);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _buildSilverButton(
                            label: 'Strut',
                            height: 40,
                            isActive: _supportType == SupportType.strut,
                            onTap: () {
                              setState(() {
                                _supportType = SupportType.strut;
                              });
                              _updateCalculateButtonState();
                              if (_isKeypadVisible) {
                                _scrollToSection(_radiusBottomKey,
                                    alignment: 1);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    if (_supportType == SupportType.strut) ...[
                      const SizedBox(height: 6),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: Text(
                            'Strut Size',
                            style: TextStyle(
                              color: Color(0xFFE0E0E0),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSilverButton(
                              label: '7/8"',
                              height: 40,
                              isActive: _strutSizeOption ==
                                  StrutSizeOption.sevenEighths,
                              onTap: () {
                                setState(() {
                                  _strutSizeOption =
                                      StrutSizeOption.sevenEighths;
                                });
                                _updateCalculateButtonState();
                              },
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _buildSilverButton(
                              label: '1-5/8"',
                              height: 40,
                              fontSize: 14,
                              isActive: _strutSizeOption ==
                                  StrutSizeOption.oneAndFiveEighths,
                              onTap: () {
                                setState(() {
                                  _strutSizeOption =
                                      StrutSizeOption.oneAndFiveEighths;
                                });
                                _updateCalculateButtonState();
                              },
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _buildSilverButton(
                              label: 'Custom',
                              height: 40,
                              isActive:
                                  _strutSizeOption == StrutSizeOption.custom,
                              onTap: () {
                                setState(() {
                                  _strutSizeOption = StrutSizeOption.custom;
                                });
                                _updateCalculateButtonState();
                                if (_isKeypadVisible) {
                                  _scrollToSection(_radiusBottomKey,
                                      alignment: 1);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      if (_strutSizeOption == StrutSizeOption.custom) ...[
                        const SizedBox(height: 4),
                        _inlineField(
                          'Custom Standoff',
                          customStandoffCtrl,
                          onTap: () => _showKeypad(customStandoffCtrl),
                          suffix: '"',
                        ),
                      ],
                    ],
                    const SizedBox(height: 6),
                    _readOnlyValueField('Adjusted Radius', adjustedRadiusText),
                    const SizedBox(height: 6),
                    _buildSilverButton(
                      label: 'Next',
                      height: 44,
                      isActive: true,
                      isCheckmark: true,
                      onTap: () => _resetToStep(2),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  bending_data.ConduitType get _referenceConduitType =>
      _selectedConduitType == BoxLayoutConduitType.emt
        ? bending_data.ConduitType.emt
        : bending_data.ConduitType.rigid;

  List<bending_data.Bender> get _referenceBenders {
    final size = _selectedPipeSize;
    if (size == null) return [];
    return bending_data.bendersForConduit(
      [...bending_data.benderDatabase, ..._customReferenceBenders],
      conduitSize: size,
      conduitType: _referenceConduitType,
    )
        .where((bender) =>
            !bending_data.hydraulicBenderBrands.contains(bender.brand))
        .toList();
  }

  String _referenceBenderName(bending_data.Bender bender) {
    if (_customReferenceBenders.contains(bender)) return bender.brand;
    final model = bender.model;
    return model == null || model.isEmpty || bender.brand.endsWith(' $model')
        ? bender.brand
        : '${bender.brand} $model';
  }

  bool _usesHook(bending_data.Bender bender) =>
      bending_data.mechanicalElectricBenderBrands.contains(bender.brand);

  bool _offersCustomHook(bending_data.Bender bender) =>
      !_usesHook(bender) && bender.deduct > 0 &&
      _customReferenceBenders.contains(bender);

  String _bendingMethodTips() {
    final bender = _referenceBender;
    return [
      if (bender != null && !_usesHook(bender))
        bendingMethodTip(bending_data.BendingMethod.notch),
      if (bender != null && (_usesHook(bender) || _offersCustomHook(bender)))
        bendingMethodTip(bending_data.BendingMethod.hook),
      bendingMethodTip(bending_data.BendingMethod.centerline),
      'Tap Next to set the radius.',
    ].join('\n\n');
  }

  void _selectReferenceBender(bending_data.Bender bender) {
    rememberBenderSetup(bender);
    setState(() {
      _referenceBender = bender;
      _markMethod = _customReferenceBenders.contains(bender)
          ? bending_data.BendingMethod.centerline
          : _usesHook(bender)
              ? bending_data.BendingMethod.hook
              : bending_data.BendingMethod.notch;
      _reverseEndShots = false;
    });
  }

  Future<void> _editCustomReferenceBender([bending_data.Bender? existing]) async {
    final saved = await Navigator.of(context).push<bending_data.Bender>(
      MaterialPageRoute(
        builder: (_) => BenderStartingPointScreen.customBender(
          conduitSize: _selectedPipeSize!,
          conduitType: _referenceConduitType,
          existing: existing,
        ),
      ),
    );
    if (!mounted || saved == null) return;
    _customReferenceBenders = [
      for (final bender in _customReferenceBenders)
        if (bender.brand != saved.brand ||
            bender.conduitSize != saved.conduitSize ||
            bender.conduitType != saved.conduitType)
          bender,
      saved,
    ];
    _selectReferenceBender(saved);
  }

  void _showReferenceBenderPicker() {
    final selected = _referenceBender;
    final builtIn = <String, bending_data.Bender>{};
    final custom = <String, bending_data.Bender>{};
    for (final bender in _referenceBenders) {
      final name = _referenceBenderName(bender);
      if (_customReferenceBenders.contains(bender)) {
        custom['$name (custom)'] = bender;
      } else {
        builtIn[name] = bender;
      }
    }
    final groups = bending_data.getGroupedBenderBrands(
      compatibleBenders: builtIn.values,
    );
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withAlpha(220),
      builder: (_) => BenderPickerDialog(
        onCreate: () => _editCustomReferenceBender(),
        allBrands: [
          for (final group in groups)
            if (group['type'] == 'header')
              group
            else
              for (final entry in builtIn.entries)
                if (entry.value.brand == group['name'])
                  {...group, 'name': entry.key, 'label': entry.key},
          if (custom.isNotEmpty) {'type': 'header', 'name': 'SAVED BENDERS'},
          for (final name in custom.keys) {'type': 'custom_bender', 'name': name},
          if (builtIn.isEmpty && custom.isEmpty)
            {'type': 'header', 'name': 'NO MATCHING BENDERS'},
        ],
        selectedBrand: selected == null
            ? null
            : custom.containsValue(selected)
                ? '${selected.brand} (custom)'
                : _referenceBenderName(selected),
        onSelected: (name) => _selectReferenceBender((custom[name] ?? builtIn[name])!),
        onEdit: (name) => _editCustomReferenceBender(custom[name]),
      ),
    );
  }

  String get _markReferenceLabel => switch (_markMethod) {
        bending_data.BendingMethod.centerline => 'Bend centers',
        bending_data.BendingMethod.notch => 'Saddle notch',
        bending_data.BendingMethod.hook => 'Front of hook',
      };

  Widget _buildReferenceBender() {
    final bender = _referenceBender;
    if (bender != null) {
      return CurrentBenderSetup(
        bender: bender,
        onChange: _showReferenceBenderPicker,
        margin: EdgeInsets.zero,
      );
    }
    return InkWell(
      onTap: _showReferenceBenderPicker,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFC0C0C0), width: 1.2),
        ),
        child: const Row(
          children: [
            Expanded(
              child: Text(
                'Select Bender Brand',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(Icons.arrow_drop_down, color: Colors.white54, size: 28),
          ],
        ),
      ),
    );
  }

  Widget _buildBendingMethodSection() {
    final bender = _referenceBender;
    final usesHook = bender != null && _usesHook(bender);
    final toolMethod = usesHook
        ? bending_data.BendingMethod.hook
        : bending_data.BendingMethod.notch;
    return _buildGroupContainer(
      child: Column(
        spacing: 6,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4),
            child: Text(
              'Bending Method',
              style: TextStyle(
                color: Color(0xFFE0E0E0),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Row(
            spacing: 6,
            children: [
              if (bender != null)
                Expanded(
                  child: _buildSilverButton(
                    label: usesHook ? 'Use hook' : 'Use notch',
                    isActive: _markMethod == toolMethod,
                    onTap: () => setState(() => _markMethod = toolMethod),
                  ),
                ),
              if (bender != null && _offersCustomHook(bender))
                Expanded(
                  child: _buildSilverButton(
                    label: 'Use hook',
                    isActive: _markMethod == bending_data.BendingMethod.hook,
                    onTap: () => setState(
                        () => _markMethod = bending_data.BendingMethod.hook),
                  ),
                ),
              Expanded(
                child: _buildSilverButton(
                  label: 'Use centerline',
                  isActive: _markMethod == bending_data.BendingMethod.centerline,
                  onTap: () => setState(() {
                    _markMethod = bending_data.BendingMethod.centerline;
                    _reverseEndShots = false;
                  }),
                ),
              ),
            ],
          ),
          if (_segmentedMode == SegmentedMode.arcOnly &&
              _markMethod != bending_data.BendingMethod.centerline)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Reverse feed for each piece’s last shot',
                  style: TextStyle(color: Colors.white)),
              value: _reverseEndShots,
              onChanged: (value) => setState(() => _reverseEndShots = value),
            ),
          _buildSilverButton(
            label: 'Next',
            isActive: true,
            isCheckmark: true,
            onTap: () => _resetToStep(1),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildShotMarkResults({
    required List<double> centers,
    required double shotAngle,
    required double? runLength,
    bool arcOnly = false,
  }) {
    final converted = _markMethod != bending_data.BendingMethod.centerline;
    final marks = bending_data.segmentedReferenceMarks(
      centers: centers,
      angleDeg: shotAngle,
      method: _markMethod,
      bender: _referenceBender,
      pipeOD: _currentPipeOD(),
      runLength: runLength,
      stickLength: arcOnly ? 120 : null,
      reverseEndShots: arcOnly && _reverseEndShots,
    );
    final needsEndRoom = arcOnly && runLength != null && marks.any((mark) {
      final pieceStart = (mark.piece - 1) * 120.0;
      final length = math.min(120.0, runLength - pieceStart);
      final center = centers[mark.shot - 1] - pieceStart;
      return math.min(center, mark.mark) < 3 ||
          length - math.max(center, mark.mark) < 3;
    });
    return [
      if (converted) _resultRow('Mark reference', _markReferenceLabel),
      if (converted && marks.any((mark) => mark.outside))
        const Text(
          'A reference mark falls beyond a finished end. Check the feed '
          'direction and allow extra stock before trimming.',
          style: TextStyle(color: Colors.amber, fontSize: 15),
        ),
      if (needsEndRoom)
        const Text(
          'Short end room. Aim for 3″ or more beyond the first and last '
          'marks. Check what your bender needs.',
          style: TextStyle(color: Colors.amber, fontSize: 15),
        ),
      _buildSilverButton(
        label: _showAllMarks ? 'Hide all marks' : 'Show all marks',
        onTap: () => setState(() => _showAllMarks = !_showAllMarks),
      ),
      if (_showAllMarks) ...[
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            arcOnly
                ? 'Measure from each piece’s finished start. If you have extra '
                    'stock on a single piece, center the developed arc on it and '
                    'mark the finished start before measuring. Keep that same '
                    'tape zero if you reverse the feed.'
                : 'Tape from the stub end — mark every position below. '
                    'Repeat spacing is rounded to 1/16 inch; finished dimensions are approximate.',
            style: const TextStyle(color: Colors.white, fontSize: 17),
          ),
        ),
        for (final mark in marks)
          _resultRow(
            '${arcOnly ? 'Piece ${mark.piece} · ' : ''}Shot ${mark.shot}'
            '${mark.reverse ? ' · Reverse' : ''}'
            '${mark.outside ? ' · Beyond end' : ''}',
            fmtInches(mark.mark),
          ),
      ],
    ];
  }

  Widget _buildDetailsSection() {
    final bool isEnabled = _currentStep >= 2;

    return _buildGroupContainer(
      child: Column(
        children: [
          _buildSilverButton(
            label: '3. BENDING DETAILS',
            fontSize: 19,
            height: 60,
            isActive: _currentStep == 2,
            onTap: isEnabled ? () => _resetToStep(2) : null,
          ),
          if (_isDetailsExpanded)
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_segmentedMode == SegmentedMode.stubbed90) ...[
                    _inlineField(
                      'Stub Height',
                      measurement1Ctrl,
                      onTap: () => _showKeypad(measurement1Ctrl),
                      suffix: '"',
                    ),
                    _inlineField(
                      'Leg Length (opt)',
                      measurement3Ctrl,
                      onTap: () => _showKeypad(measurement3Ctrl),
                      suffix: '"',
                    ),
                    const SizedBox(height: 6),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: Text(
                          'Shot Count',
                          style: TextStyle(
                            color: Color(0xFFE0E0E0),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: _buildSilverButton(
                            label: '15 / 6°',
                            height: 40,
                            isActive: measurement2Ctrl.text == '15',
                            onTap: () => _setShotPreset(15),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _buildSilverButton(
                            label: '18 / 5°',
                            height: 40,
                            isActive: measurement2Ctrl.text == '18',
                            onTap: () => _setShotPreset(18),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _buildSilverButton(
                            label: '30 / 3°',
                            height: 40,
                            isActive: measurement2Ctrl.text == '30',
                            onTap: () => _setShotPreset(30),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: ValueListenableBuilder<TextEditingValue>(
                            valueListenable: measurement2Ctrl,
                            builder: (context, value, child) {
                              final editing =
                                  _activeController == measurement2Ctrl;
                              final custom = editing ||
                                  (value.text.isNotEmpty &&
                                      !const ['15', '18', '30']
                                          .contains(value.text));
                              return _buildSilverButton(
                                label: custom && value.text.isNotEmpty
                                    ? 'Custom\n${value.text}'
                                    : 'Custom',
                                height: 40,
                                fontSize: 13,
                                isActive: custom,
                                onTap: () => _showKeypad(measurement2Ctrl),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: Text(
                          'Arc Input',
                          style: TextStyle(
                            color: Color(0xFFE0E0E0),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: _buildSilverButton(
                            label: 'Box-to-Box',
                            height: 40,
                            isActive: _arcInputMode == ArcInputMode.boxToBox,
                            onTap: () {
                              if (_arcInputMode == ArcInputMode.boxToBox)
                                return;
                              _hideKeypad();
                              setState(() {
                                _arcInputMode = ArcInputMode.boxToBox;
                                arcAngleCtrl.clear();
                              });
                              _updateCalculateButtonState();
                            },
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _buildSilverButton(
                            label: 'Arc Angle',
                            height: 40,
                            isActive: _arcInputMode == ArcInputMode.arcAngle,
                            onTap: () {
                              if (_arcInputMode == ArcInputMode.arcAngle)
                                return;
                              _hideKeypad();
                              setState(() {
                                _arcInputMode = ArcInputMode.arcAngle;
                                boxToBoxCtrl.clear();
                              });
                              _updateCalculateButtonState();
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _inlineField(
                      _arcInputMode == ArcInputMode.boxToBox
                          ? 'Run Length'
                          : 'Arc Angle',
                      _arcInputMode == ArcInputMode.boxToBox
                          ? boxToBoxCtrl
                          : arcAngleCtrl,
                      onTap: () => _showKeypad(
                        _arcInputMode == ArcInputMode.boxToBox
                            ? boxToBoxCtrl
                            : arcAngleCtrl,
                      ),
                      suffix:
                          _arcInputMode == ArcInputMode.arcAngle ? '°' : '"',
                    ),
                  ],
                  const SizedBox(height: 6),
                  if (!_isCalculateReady)
                    Text(
                      _segmentedMode == SegmentedMode.stubbed90
                          ? 'Enter a stub height and choose a shot count.'
                          : 'Enter the arc measurement to continue.',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  KeyedSubtree(
                    key: _detailsNextKey,
                    child: _buildSilverButton(
                      label: 'Next',
                      height: 44,
                      isActive: _isCalculateReady,
                      isCheckmark: _isCalculateReady,
                      onTap: _isCalculateReady
                          ? () {
                              _resetToStep(3);
                              _scrollToSection(_calculateKey);
                            }
                          : null,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCalculateSection() {
    final stubbed = _segmentedMode == SegmentedMode.stubbed90;
    final shots = _parseInches(measurement2Ctrl.text).round();
    final leg = _parseInches(measurement3Ctrl.text);
    final radius = _computedCenterlineRadius();
    return KeyedSubtree(
      key: _calculateKey,
      child: _buildGroupContainer(
        child: Column(
          spacing: 6,
          children: [
            if (_currentStep == 3) ...[
              const Text('Review your bend',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              _resultRow('Conduit',
                  '${bending_data.pipeSizes[_selectedPipeSize] ?? ""} ${_selectedConduitType.name.toUpperCase()}'),
              if (_markMethod != bending_data.BendingMethod.centerline)
                _resultRow('Mark reference', _markReferenceLabel),
              if (radius != null)
                _resultRow('Centerline Radius', fmtInches(radius),
                    tip: _centerlineRadiusTip()),
              if (stubbed) ...[
                _resultRow('Stub Height',
                    fmtInches(_parseInches(measurement1Ctrl.text))),
                _resultRow(
                    'Leg Length', leg > 0 ? fmtInches(leg) : 'Not entered'),
                if (shots > 0)
                  _resultRow('Shots / Angle',
                      '$shots / ${_formatDegrees(90 / shots)}°'),
              ] else if (_arcInputMode == ArcInputMode.boxToBox)
                _resultRow('Box-to-Box Length',
                    fmtInches(_parseInches(boxToBoxCtrl.text)))
              else
                _resultRow('Arc Angle', '${arcAngleCtrl.text}°'),
            ],
            _buildSilverButton(
              label: '4. CALCULATE',
              isActive: _currentStep == 3 && _isCalculateReady,
              isCheckmark: _isCalculateReady,
              height: 60,
              fontSize: 19,
              onTap: _currentStep == 3 && _isCalculateReady ? calculate : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsSection() {
    final bool isEnabled = _currentStep >= 4;
    final double? adjustedRadius = _computedAdjustedBendRadius();
    final String radiusText =
        adjustedRadius == null ? '' : fmtInches(adjustedRadius);

    return _buildGroupContainer(
      // The 1.5-pixel border contributes to the 6-pixel visible gap.
      inset: 4.5,
      child: Column(
        children: [
          _buildSilverButton(
            label: '5. RESULTS',
            fontSize: 19,
            height: 60,
            isActive: _currentStep == 4,
            onTap: isEnabled
                ? () => setState(() => _isResultsExpanded = !_isResultsExpanded)
                : null,
          ),
          if (_isResultsExpanded)
            Padding(
              padding: const EdgeInsets.only(top: 6.0),
              child: Column(
                spacing: 6,
                children: [
                  if (_segmentedMode == SegmentedMode.arcOnly) ...[
                    if ((int.tryParse(sticksRequiredOut) ?? 0) > 1)
                      _resultRow('Sticks Required', sticksRequiredOut),
                    _resultRow('Bend Center From Each Arc End', markAOut),
                    _resultRow('Spacing Between Bends', spacingOut),
                    _resultRow('Total Bend Marks', bendsFirstStickOut),
                    _resultRow('Actual Angle Per Bend', anglePerShotOut),
                    if (_selectedArcLayout case final layout?) ...[
                      Row(
                        spacing: 6,
                        children: [
                          Expanded(
                            child: _buildSilverButton(
                              label: 'Fewer shots',
                              onTap: (layout['bendMarks'] as int) > 2
                                  ? () => _adjustArcShotCount(
                                      layout, (layout['bendMarks'] as int) - 1)
                                  : null,
                            ),
                          ),
                          Expanded(
                            child: _buildSilverButton(
                              label: 'More shots',
                              onTap: (layout['bendMarks'] as int) < 120
                                  ? () => _adjustArcShotCount(
                                      layout, (layout['bendMarks'] as int) + 1)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if ((int.tryParse(sticksRequiredOut) ?? 0) > 1)
                      _resultRow('Final Stick Cut Length', finalStickCutOut),
                    if (_computedCenterlineRadius() case final centerline?)
                      _resultRow('Centerline Radius', fmtInches(centerline),
                          tip: _centerlineRadiusTip()),
                    _resultRow(
                      _arcInputMode == ArcInputMode.boxToBox
                          ? 'Box-to-Box Length'
                          : 'Calculated Arc Length',
                      boxToBoxOut,
                    ),
                    _resultRow('Actual Arc Angle', arcAngleOut),
                    if (_selectedArcLayout case final layout?)
                      ..._buildShotMarkResults(
                        centers: layout['marks'] as List<double>,
                        shotAngle: layout['actualAnglePerBend'] as double,
                        runLength: layout['runLength'] as double,
                        arcOnly: true,
                      ),
                    if (lastBendFromEndOut.isNotEmpty) ...[
                      _resultRow('Coupling Warning', lastBendFromEndOut),
                    ],
                    _buildSilverButton(
                      label: _showArcOptions
                          ? 'Hide More Options'
                          : 'More Options',
                      height: 40,
                      onTap: () {
                        setState(() {
                          _showArcOptions = !_showArcOptions;
                        });
                        if (_showArcOptions) {
                          _scrollToSection(_arcOptionsKey, alignment: 1);
                        }
                      },
                    ),
                    if (_showArcOptions) ...[
                      _resultRow(
                          'Selected Bend Angle', recommendedBendAngleOut),
                      Row(
                        children: [
                          _buildArcOptionButton(3.0, _arcOption3),
                          const SizedBox(width: 4),
                          _buildArcOptionButton(4.0, _arcOption4),
                          const SizedBox(width: 4),
                          _buildArcOptionButton(5.0, _arcOption5),
                          const SizedBox(width: 4),
                          _buildArcOptionButton(6.0, _arcOption6),
                        ],
                      ),
                      if (_arcCouplingAlternative case final alternative?)
                        _buildSilverButton(
                          label: "${alternative['bendMarks']} shots / "
                              "${_formatDegrees(alternative['actualAnglePerBend'] as double)}° "
                              '· Clears coupling buffer',
                          isActive:
                              _selectedArcOptionDeg == alternative['targetDeg'],
                          onTap: () => _applySelectedArcOption(alternative),
                        ),
                      Text(
                        '* indicates option may place a bend near a coupling.',
                        key: _arcOptionsKey,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ] else ...[
                    if (_layoutWarning != null)
                      Container(
                          key: const ValueKey('segmented-layout-warning'),
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: const Color(0xFF3D2B10),
                              border: Border.all(color: Colors.amber),
                              borderRadius: BorderRadius.circular(8)),
                          child: Text(_layoutWarning!,
                              style: const TextStyle(
                                  color: Colors.amber,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600))),
                    _resultRow('Radius', radiusText),
                    _resultRow('Mark A — First Bend Center', markAOut),
                    _resultRow('Mark B — Last Bend Center', markBOut),
                    _resultRow('Mark C — Cut Length', markCOut),
                    if (_stubLayout != null)
                      _resultRow('Bend Midpoint (approx.)',
                          fmtInches(_stubLayout!.midpoint),
                          tip: 'Bend Midpoint is measured from the stub end. '
                              'The shots are centered around it. An odd count has '
                              'a shot at the midpoint. An even count puts it '
                              'between the two middle shots.'),
                    _resultRow('Number of Shots', shotsOut),
                    _resultRow('Spacing Between Bends', spacingOut),
                    _resultRow('Bend Angle', anglePerShotOut),
                    if (_stubLayout != null) ...[
                      _resultRow('Centerline Radius',
                          fmtInches(_stubLayout!.centerlineRadius),
                          tip: _centerlineRadiusTip()),
                      ..._buildShotMarkResults(
                        centers: _stubLayout!.marks,
                        shotAngle: _stubLayout!.anglePerShot,
                        runLength: _stubLayout!.cutLength,
                      ),
                    ],
                  ],
                  if (_canAdjustRigidStub) ...[
                    const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 18), SizedBox(width: 6),
                      Expanded(child: Text(rigidCutLengthWarning, style: TextStyle(color: Colors.amber, fontSize: 13))),
                    ]),
                    _buildSilverButton(label: _allowances.isAdjusted ? 'Rigid allowances applied · Edit' : 'Rigid cut length adjustments',
                      isApplied: _allowances.isAdjusted, onTap: _editRigidAllowances),
                  ],
                  Row(
                    spacing: 6,
                    children: [
                      Expanded(
                        child: _buildSilverButton(
                          label: 'Edit bending details',
                          onTap: () {
                            _resetToStep(2);
                            _workflowScroll.jumpTo(0);
                          },
                        ),
                      ),
                      Expanded(
                        child: _buildSilverButton(
                          label: 'Start New Bend',
                          onTap: _startNewBend,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _centerlineRadiusTip() {
    final inside = _surfaceFollowed == SurfaceFollowed.inside;
    final operation = inside ? 'subtracted' : 'added';
    final support = _currentStandoff();
    final halfOD = fmtInches(_currentPipeOD() / 2);
    final measured = fmtInches(_parseInches(radiusCtrl.text));
    final supportNote =
        support > 0 ? 'the ${fmtInches(support)} strut thickness and ' : '';
    return 'The centerline radius runs through the middle of the conduit. '
        'For the selected ${inside ? "inside" : "outside"} surface, '
        'the app already $operation $supportNote$halfOD '
        '(half the conduit’s outside diameter, rounded for display) '
        '${inside ? "from" : "to"} the measured radius of $measured. The app uses the resulting '
        'centerline radius to lay out the bend marks.';
  }

  Widget _resultRow(String label, String value, {String? tip}) {
    final card = Container(
      padding: EdgeInsets.fromLTRB(
        12,
        _currentStep == 4 ? 6 : 8,
        8,
        _currentStep == 4 ? 6 : 8,
      ),
      decoration: BoxDecoration(
          color: kBlack.withAlpha(160),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFC8C8C8), width: 1.1)),
      child: Row(
        children: [
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 15,
                      color: Colors.white70,
                      fontWeight: FontWeight.w600))),
          if (tip != null)
            const Icon(Icons.info_outline, size: 18, color: Colors.white70),
          const SizedBox(width: 12),
          Container(
            width: 132,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF8A1010), Color(0xFFD12A2A)]),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFB0B0B0), width: 1)),
            child: Text(
              value.isEmpty ? '—' : value,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 19,
                  color: value.startsWith('-') ? Colors.amber : Colors.white,
                  fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    if (tip == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() {
          _resultTip = _resultTip == tip ? null : tip;
          _tipsOpenRequest++;
        }),
        child: card,
      ),
    );
  }

  Widget _buildConduitTypeSelector() {
    return Row(
      children: [
        Expanded(
          child: _buildSilverButton(
            label: 'EMT',
            height: 40,
            isActive: _selectedConduitType == BoxLayoutConduitType.emt,
            onTap: () {
              setState(() { _selectedConduitType = BoxLayoutConduitType.emt; _allowances = const RigidConduitAllowances(); });
              _updateBenderData();
            },
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _buildSilverButton(
            label: 'Rigid',
            height: 40,
            isActive: _selectedConduitType == BoxLayoutConduitType.grc,
            onTap: () {
              setState(() => _selectedConduitType = BoxLayoutConduitType.grc);
              _updateBenderData();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPipeSizeSelector() {
    final bool needsPipeSize = _selectedPipeSize == null;

    return Theme(
      data: Theme.of(context).copyWith(
        hoverColor: Colors.transparent,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
      ),
      child: PopupMenuButton<String>(
        offset: const Offset(0, 50),
        color: const Color(0xFF151515),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFFC8C8C8), width: 1.5),
        ),
        onSelected: (newValue) {
          setState(() { _selectedPipeSize = newValue; _allowances = const RigidConduitAllowances(); });
          _updateBenderData();
        },
        itemBuilder: (context) {
          return _getFilteredPipeSizes().keys.map((String value) {
            final bool selected = value == _selectedPipeSize;
            return PopupMenuItem<String>(
              value: value,
              height: 44,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: selected
                        ? [const Color(0xFF8A1010), const Color(0xFFD12A2A)]
                        : [const Color(0xFF3A3A3A), const Color(0xFF1E1E1E)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white24, width: 1),
                ),
                child: Text(
                  bending_data.pipeSizes[value]!,
                  style: const TextStyle(
                      color: kLight, fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
            );
          }).toList();
        },
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF111111),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: needsPipeSize ? kGreen : const Color(0xFFC0C0C0),
              width: needsPipeSize ? 2.0 : 1.2,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _selectedPipeSize == null
                      ? 'Select Pipe Size'
                      : (bending_data.pipeSizes[_selectedPipeSize] ?? ''),
                  style: TextStyle(
                    color: _selectedPipeSize == null ? Colors.white70 : kLight,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(Icons.arrow_drop_down,
                  color: needsPipeSize ? kGreen : Colors.white54, size: 28),
            ],
          ),
        ),
      ),
    );
  }

  void _toggleEditMode() {
    setState(() {});
  }

  Future<void> _saveCustomBender() async {}
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBlack,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F1F1F),
        foregroundColor: kLight,
        centerTitle: true,
        leadingWidth: 150,
        leading: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.home),
              onPressed: () => Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const MainMenuScreen()),
                (route) => false,
              ),
            ),
            IconButton(
              icon: const RotatedBox(
                quarterTurns: 2,
                child: Text(
                  "➜",
                  style: TextStyle(
                    color: kLight,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              onPressed: () {
                _hideKeypad();
                if (_currentStep > 0) {
                  _resetToStep(_currentStep - 1);
                } else {
                  Navigator.of(context).pop();
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.refresh, color: kLight),
              tooltip: 'Reset bend and clear bender',
              onPressed: () => _startNewBend(clearSetup: true),
            ),
          ],
        ),
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Segmented 90',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        actions: [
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
                icon: const Icon(Icons.info_outline, color: kLight),
                onPressed: () {
                  setState(() => _hasViewedInfo = true);
                  _showHelpDialog();
                },
              ),
            ],
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CodeScreen(
                  initialCategory: CodeCategory.raceways,
                ),
              ),
            ),
            child: const Text(
              'NEC',
              style: TextStyle(
                color: kLight,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: tabletToolBody(context, SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, viewport) => Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                  child: LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      controller: _workflowScroll,
                      child: Column(
                        children: [
                          if (!_resultsOnly) ...[
                            _buildBenderSection(),
                            const SizedBox(height: 6),
                            _buildRadiusSection(),
                            SizedBox(key: _radiusBottomKey, height: 6),
                            _buildDetailsSection(),
                            const SizedBox(height: 6),
                            _buildCalculateSection(),
                            const SizedBox(height: 6),
                          ],
                          ConstrainedBox(
                            key: _resultsKey,
                            constraints: BoxConstraints(
                              minHeight:
                                  _currentStep == 4 ? constraints.maxHeight : 0,
                            ),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _buildResultsSection(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (!_isNameEntryMode) _buildInfoBar(),
              if (_isKeypadVisible)
                NumericInputKeypad(
                  onTap: _onKeypadTap,
                  padHeight: math.min(250.0, viewport.maxHeight * .34),
                ),
            ],
          ),
        ),
      )),
    );
  }
}
