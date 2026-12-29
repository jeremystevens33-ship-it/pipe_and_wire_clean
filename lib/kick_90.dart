import 'help_video_actions.dart';
import 'collapsible_tips_bar.dart';
import 'bending_method_guidance.dart';
import 'kick_rack_handoff.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:collection/collection.dart';
import 'package:pipe_and_wire_clean/keypad_5.dart';
import 'package:pipe_and_wire_clean/bending_data.dart' as bending_data;
import 'bender_fit.dart' as fit;
import 'bender_fit_notice.dart';
import 'kick_angle_options.dart';
import 'kick_angle_preview.dart';
import 'package:flutter/services.dart';
import 'code_screen.dart';
import 'package:pipe_and_wire_clean/keypad_6.dart';
import 'package:pipe_and_wire_clean/rack_builder_11.dart';
import 'package:provider/provider.dart';
import 'package:pipe_and_wire_clean/rack_state.dart';
import 'main_menu_screen.dart';
import 'bender_picker_dialog.dart';
import 'remembered_bender_setup.dart';
import 'rigid_conduit_allowances.dart';
import 'triangle_calculator.dart' show KickTriangleInput, TriangleCalculator;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Kick90Screen(),
    ),
  );
}

// ===== THEME =====
const kRed = Color(0xFFE53935);
const kBlack = Colors.black;
const kLight = Colors.white;
const kGreen = Color(0xFF4CAF50);


enum BoxLayoutConduitType { emt, grc } // Local enum for UI selection


class Kick90Screen extends StatefulWidget {
  const Kick90Screen({super.key});

  @override
  State<Kick90Screen> createState() => _Kick90ScreenState();
}

class _Kick90ScreenState extends State<Kick90Screen> with TickerProviderStateMixin, RemembersBenderSetup<Kick90Screen> {
  // State management for workflow
  int _currentStep = 0;
  bool _isBenderExpanded = true;
  bool _isMeasurementsExpanded = false;
  bool _isResultsExpanded = false;
  bool _showBendingMethodCard = false;
  bool _bendingMethodCardExpanded = false;
  bool _isCalculateReady = false;
  bool get _isBenderSetupComplete => _resolvedBender != null;
  static const double _bottomMeasurementGraphicHeight = 126.0;
  static const double _measurementGraphicLift = 20.0;

  late final AnimationController _infoAnimCtrl;
  bool _hasViewedInfo = false;

  // Bender & Conduit State
  BoxLayoutConduitType _selectedConduitType = BoxLayoutConduitType.emt;
  String? _selectedPipeSize;
  String? _selectedBrand;
  bending_data.Bender? _resolvedBender;
  bending_data.BendingMethod _bendingMethod = bending_data.BendingMethod.notch; // Uses BendingMethod from bending_data.dart

  // --- NEW: Custom Bender State ---
  bool _isEditMode = false;
  bool _isNewBender = false; // Flag to distinguish between Creating and Editing
  final List<bending_data.Bender> _customBenders = []; // Uses Bender from bending_data.dart

  // Controllers
  final stubCtrl = TextEditingController();
  final kickCtrl = TextEditingController();
  final angleCtrl = TextEditingController();
  final legCtrl = TextEditingController();
  final travelCtrl = TextEditingController(); // Added travel controller
  final takeUpCtrl = TextEditingController();
  final gainCtrl = TextEditingController();
  final radiusCtrl = TextEditingController();
  final setbackCtrl = TextEditingController();


  // Output variables
  String markAOut = '';
  String markBOut = '';
  String markCOut = '';


  // Raw values
  double _rawMarkA = 0.0;
  double _rawMarkB = 0.0;
  double _rawCut = 0.0;
  double _rawGain = 0.0;
  RigidConduitAllowances _allowances = const RigidConduitAllowances();
  double _curveStart = 0;
  double _curveEnd = 0;

  bool get _isRigid => _selectedConduitType == BoxLayoutConduitType.grc;

  bool _validAllowances(RigidConduitAllowances value) => value.fits(
      markA: _rawMarkA, markB: _rawMarkB, cut: _rawCut,
      centerA: _curveStart, centerB: _curveEnd);

  Future<void> _editRigidAllowances() async {
    final result = await showRigidConduitAllowances(context,
      current: _allowances, pipeSize: _selectedPipeSize,
      ends: RigidAllowanceEnds.stubFromLeft, isValid: _validAllowances);
    if (!mounted || result == null) return;
    setState(() => _allowances = result);
    calculate();
  }


  String? _clearanceWarning;
  KickRackHandoff? _completedKick;
  bool _showParallelSetup = false;
  bool _parallelSpacingIsC2C = true;
  final _parallelCountCtrl = TextEditingController();
  final _parallelSpacingCtrl = TextEditingController();

  // Keypad State
  bool _isKeypadVisible = false;
  TextEditingController? _activeController;
  bool _isNameEntryMode = false;
  String _customBenderName = '';

  // Conditional Travel Field Visibility
  bool _showTravelField = false;


  @override
  void initState() {
    super.initState();
    _loadCustomBenders();


    final allInputCtrls = [
      stubCtrl,
      kickCtrl,
      angleCtrl,
      legCtrl,
      travelCtrl,
      takeUpCtrl,
      gainCtrl,
      radiusCtrl,
    ];
    for (var ctrl in allInputCtrls) {
      ctrl.addListener(_updateCalculateButtonState);
    }
    takeUpCtrl.addListener(_updateSetback);
    gainCtrl.addListener(_updateSetback);
    gainCtrl.addListener(_updateRadiusFromGain);
    radiusCtrl.addListener(_updateGainFromRadius);

    _infoAnimCtrl = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();
  }

  void _updateGainFromRadius() {
    if (!_isEditMode || _activeController != radiusCtrl) return;

    final radiusText = radiusCtrl.text.trim();
    if (radiusText.isEmpty || _selectedPipeSize == null) {
      gainCtrl.text = '';
      return;
    }

    final radius = _parseInches(radiusText);
    final double pipeOD = (_selectedConduitType == BoxLayoutConduitType.emt
        ? bending_data.emtOD[_getNumericalStringPipeSize(_selectedPipeSize!)]
        : bending_data.grcOD[_getNumericalStringPipeSize(_selectedPipeSize!)]) ?? 0.0;

    if (pipeOD <= 0 || radius <= 0) return;

    final gain = bending_data.calculateGain90(radius, pipeOD);
    gainCtrl.text = fmtInches(gain, addInchMark: false);

    // Also update travel
    travelCtrl.text = fmtInches((math.pi * radius) / 2, addInchMark: false);
  }

  void _updateRadiusFromGain() {
    if (!_isEditMode || _activeController != gainCtrl) return;

    final gainText = gainCtrl.text.trim();
    if (gainText.isEmpty || _selectedPipeSize == null) {
      radiusCtrl.text = '';
      return;
    }

    final gain = _parseInches(gainText);

    final double pipeOD = (_selectedConduitType == BoxLayoutConduitType.emt
        ? bending_data.emtOD[_getNumericalStringPipeSize(_selectedPipeSize!)]
        : bending_data.grcOD[_getNumericalStringPipeSize(_selectedPipeSize!)]) ?? 0.0;

    if (pipeOD <= 0 || gain <= pipeOD) {
      radiusCtrl.text = '';
      return;
    }

    final clr = bending_data.calculateCLRFromGain(gain, pipeOD);
    radiusCtrl.text = fmtInches(clr, addInchMark: false);

    // Also update travel
    travelCtrl.text = fmtInches((math.pi * clr) / 2, addInchMark: false);
  }

  @override
  void dispose() {
    _infoAnimCtrl.dispose();
    _parallelCountCtrl.dispose();
    _parallelSpacingCtrl.dispose();
    final allCtrls = [
      stubCtrl,
      kickCtrl,
      angleCtrl,
      legCtrl,
      travelCtrl,
      takeUpCtrl,
      gainCtrl,
      radiusCtrl,
      setbackCtrl,
    ];

    for (var ctrl in allCtrls) {
      ctrl.removeListener(_updateCalculateButtonState);
      ctrl.removeListener(_updateSetback);
    }

    gainCtrl.removeListener(_updateRadiusFromGain);
    radiusCtrl.removeListener(_updateGainFromRadius);

    for (var ctrl in allCtrls) {
      ctrl.dispose();
    }

    super.dispose();
  }

  void _updateCalculateButtonState() {
    final bool isReady = stubCtrl.text.isNotEmpty &&
        kickCtrl.text.isNotEmpty &&
        angleCtrl.text.isNotEmpty &&
        legCtrl.text.isNotEmpty &&
        _isBenderSetupComplete;
    if (isReady != _isCalculateReady) {
      setState(() {
        _isCalculateReady = isReady;
      });
    }
  }

  void _updateSetback() {
    final takeUpText = takeUpCtrl.text.trim();
    final gainText = gainCtrl.text.trim();

    if (takeUpText.isEmpty || gainText.isEmpty) {
      setbackCtrl.text = '';
      return;
    }

    final takeUp = _parseInches(takeUpText);
    final gain = _parseInches(gainText);
    final setback = takeUp - gain;

    setbackCtrl.text = fmtInches(setback, addInchMark: false);
  }

  String _getNumericalStringPipeSize(String pipeSizeDisplayString) {
    if (pipeSizeDisplayString.isEmpty) return '';
    final double numericalValue = _parseInches(pipeSizeDisplayString);
    return numericalValue.toString();
  }

  bending_data.BendingMethod get _primaryBendingMethod =>
      bending_data.mechanicalElectricBenderBrands.contains(_selectedBrand)
          ? bending_data.BendingMethod.hook
          : bending_data.BendingMethod.notch;

  void _updateBenderData() {
    if (!_isEditMode) {
      currentBenderSetup = null;
      _selectedBrand = compatibleLastBender(brand: _selectedBrand, size: _selectedPipeSize,
        type: _selectedConduitType == BoxLayoutConduitType.emt ? bending_data.ConduitType.emt : bending_data.ConduitType.rigid, custom: _customBenders)?.brand;
    }
    if (_isEditMode) return; // Prevent clearing fields while user is typing in Edit Mode

    final brand = _selectedBrand;
    final size = _selectedPipeSize;
    if (brand == null || size == null) {
      setState(() {
        _resolvedBender = null;
        travelCtrl.text = '';
        takeUpCtrl.text = '';
        gainCtrl.text = '';
        radiusCtrl.text = '';
        _showTravelField = false;
        _isBenderExpanded = true;
      });
      _updateCalculateButtonState();
      return;
    }

    final type = _selectedConduitType == BoxLayoutConduitType.emt
        ? bending_data.ConduitType.emt
        : bending_data.ConduitType.rigid;
    final bender = _customBenders.firstWhereOrNull((b) =>
            b.brand == brand && b.conduitSize == size && b.conduitType == type) ??
        bending_data.matchingBenderModels(
          brand: brand, conduitSize: size, conduitType: type,
        ).singleOrNull;

    double calculatedGain = 0.0;
    double calculatedTravel = 0.0; // Declare calculatedTravel
    if (bender != null) {
      rememberBenderSetup(bender);
      final double pipeOD = (_selectedConduitType == BoxLayoutConduitType.emt
          ? bending_data.emtOD[_getNumericalStringPipeSize(_selectedPipeSize!)] // Uses emtOD from bending_data.dart
          : bending_data.grcOD[_getNumericalStringPipeSize(_selectedPipeSize!)]) ?? 0.0; // Uses grcOD from bending_data.dart

      if (bender.clr > 0 && pipeOD > 0) {
        calculatedGain = bending_data.calculateGain90(bender.clr, pipeOD); // Uses calculateGain90 from bending_data.dart
      }
      calculatedTravel = (math.pi * bender.clr) / 2; // Calculate 90° Travel
    }

    setState(() {
      _resolvedBender = bender;
      if (_bendingMethod != bending_data.BendingMethod.centerline) {
        _bendingMethod = _primaryBendingMethod;
      }
      _rawGain = calculatedGain;

      travelCtrl.text = bender != null ? fmtInches(calculatedTravel, addInchMark: false) : ''; // Display 90° Travel
      takeUpCtrl.text = bender != null ? fmtInches(bender.deduct, addInchMark: false) : '';
      gainCtrl.text = bender != null
          ? fmtInches(calculatedGain, addInchMark: false)
          : '';
      radiusCtrl.text = bender != null ? fmtInches(bender.clr, addInchMark: false) : '';

      _showTravelField = bending_data.mechanicalElectricBenderBrands.contains(bender?.brand ?? '');
      _isBenderExpanded = true;
      _updateSetback();
      if (_isEditMode) {
        _isEditMode = false;
        _hideKeypad();
      }
    });
    _updateCalculateButtonState();
  }

  void _resetToStep(int step) {
    setState(() {
      _currentStep = step;

      _isBenderExpanded = step == 0;
      _isMeasurementsExpanded = step == 1;
      _isResultsExpanded = step == 3;

      if (step < 3) {
        markAOut = '';
        markBOut = '';
        markCOut = '';
      }
    });
  }

  void _startNewBend({bool clearSetup = false}) {
    final repeat = clearSetup ? null : currentBenderSetup;
    setState(() {
      clearActiveBenderSetup();
      _showBendingMethodCard = false;
      _bendingMethodCardExpanded = false;
      _clearanceWarning = null;
      _isNameEntryMode = false;
      _allowances = const RigidConduitAllowances();
      _completedKick = null;
      _showParallelSetup = false;
      _parallelCountCtrl.clear();
      _parallelSpacingCtrl.clear();
      stubCtrl.clear();
      kickCtrl.clear();
      angleCtrl.clear();
      legCtrl.clear();

      travelCtrl.clear();
      takeUpCtrl.clear();
      gainCtrl.clear();
      radiusCtrl.clear();
      setbackCtrl.clear();

      _selectedBrand = null;
      _resolvedBender = null;
      _selectedPipeSize = null;
      _selectedConduitType = BoxLayoutConduitType.emt;
      _bendingMethod = bending_data.BendingMethod.notch;

      markAOut = '';
      markBOut = '';
      markCOut = '';
      _rawMarkA = 0.0;
      _rawMarkB = 0.0;
      _rawCut = 0.0;

      _isCalculateReady = false;
      _isEditMode = false;
      _isNewBender = false;
      _showTravelField = false;
      _customBenderName = '';

      _currentStep = 0;
      _isBenderExpanded = true;
      _isMeasurementsExpanded = false;
      _isResultsExpanded = false;
    });

    _hideKeypad();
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
      text = text.replaceAll('"', '').replaceAll('°', '').trim(); // Remove degree symbol too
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
    } catch (e) {
      return 0.0;
    }
  }
  double _csc(double degrees) {
    final radians = degrees * math.pi / 180.0;
    final s = math.sin(radians);
    if (s == 0) return 0.0;
    return 1.0 / s;
  }

  double _tanHalf(double degrees) {
    final radians = degrees * math.pi / 180.0;
    return math.tan(radians / 2.0);
  }

  double _hookCenterFor(double thetaDeg) {
    final r = _parseInches(radiusCtrl.text);
    final angleOnArc = thetaDeg / 2.0;
    return (math.pi * r * angleOnArc) / 180.0;
  }
  String _formatKickAngle(double angle) =>
      ((angle * 10).round() / 10).toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');

  double _parseAngle(String text) {
    final cleaned = text
        .replaceAll('°', '')
        .replaceAll('"', '')
        .trim();

    if (cleaned.isEmpty) return 0.0;

    return _parseInches(cleaned);
  }
  void calculate() {
    final bender = _resolvedBender;
    if (!_isCalculateReady || bender == null) return;

    final stub = _parseInches(stubCtrl.text);
    final kickHeight = _parseInches(kickCtrl.text);
    final angleDeg = _parseAngle(angleCtrl.text);
    final leg = _parseInches(legCtrl.text);

    final takeUp = bender.deduct;
    final gain90 = _rawGain;

    final pipeOD = (_selectedConduitType == BoxLayoutConduitType.emt
        ? bending_data.emtOD[_getNumericalStringPipeSize(_selectedPipeSize!)]
        : bending_data.grcOD[_getNumericalStringPipeSize(_selectedPipeSize!)]) ??
        0.0;

    if (stub == 0 || kickHeight == 0 || angleDeg == 0 || pipeOD == 0) return;

    final clr = bender.clr;

    final markA = bending_data.calculateKick90MarkA(
      stub: stub,
      takeUp: takeUp,
    );

    final markB = bending_data.calculateKick90MarkB(
      stub: stub,
      kickHeight: kickHeight,
      angleDeg: angleDeg,
      gain90: gain90,
      pipeOD: pipeOD,
      clr: clr,
      deduct: takeUp,
      method: _bendingMethod,
    );

    final olVal = bending_data.calculateKick90CutLength(
      stub: stub,
      leg: leg,
      kickHeight: kickHeight,
      angleDeg: angleDeg,
      gain90: gain90,
    );

    final centerMark = bending_data.calculateKick90MarkB(
      stub: stub, kickHeight: kickHeight, angleDeg: angleDeg, gain90: gain90,
      pipeOD: pipeOD, clr: clr, deduct: takeUp,
      method: bending_data.BendingMethod.centerline);
    _rawMarkA = markA;
    _rawMarkB = markB;
    _rawCut = olVal;
    _curveStart = stub - clr - pipeOD / 2;
    _curveEnd = centerMark + bending_data.calculateRadiusAdjustment(clr: clr, angleDeg: angleDeg);
    if (!_isRigid) {
      _allowances = const RigidConduitAllowances();
    } else if (_allowances.isAdjusted && !_validAllowances(_allowances)) {
      _allowances = const RigidConduitAllowances();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Previous allowances do not fit these measurements. Review and re-enter them.')));
    }
    String? warningFor(RigidConduitAllowances allowances) {
      final adjustedStub = stub + allowances.start;
      final adjustedCenter = centerMark + allowances.start;
      final fitFindings = fit.checkKickBenderFit(bender: bender,
        stub: adjustedStub, pipeOD: pipeOD, angle: angleDeg,
        center: adjustedCenter, pieceLength: allowances.adjustCut(olVal));
      final overlaps90 = fitFindings.any((finding) => finding.code == 'curveOverlap');
      final warnings = <String>[
        if (fit.benderFitText(fitFindings) case final text?) text,
        if (overlaps90) 'A shallower kick angle moves the kick farther from the 90.',
        if (!overlaps90 && bending_data.needsKickClearanceAdvisory(
          centerMark: adjustedCenter, stub: adjustedStub, clr: clr, pipeOD: pipeOD,
          deduct: takeUp, angleDeg: angleDeg)) bending_data.kickClearanceAdvisory,
      ];
      return warnings.isEmpty ? null : warnings.join('\n');
    }
    final warning = warningFor(_allowances);
    setState(() {
      markAOut = fmtInches(markA + _allowances.start);
      markBOut = fmtInches(markB + _allowances.start);
      markCOut = fmtInches(_allowances.adjustCut(olVal));

      _clearanceWarning = warning;
      _completedKick = KickRackHandoff(
        stub: stub, height: kickHeight, angle: angleDeg, leg: leg,
        markA: markA, markB: markB, cut: olVal, method: _bendingMethod,
        clearanceWarning: _allowances.isAdjusted ? warningFor(const RigidConduitAllowances()) : warning,
        bender: bending_data.Bender(
          brand: bender.brand, model: bender.model,
          conduitSize: bender.conduitSize,
          conduitType: bender.conduitType,
          clr: clr, deduct: takeUp, gain: gain90),
      );

      _currentStep = 3;
      _isResultsExpanded = true;
      _isMeasurementsExpanded = false;
      _isBenderExpanded = false;
    });

    _hideKeypad();
  }


  void _advanceKeypadFocus() {
    if (_activeController == _parallelCountCtrl) {
      _showKeypad(_parallelSpacingCtrl);
      return;
    }
    if (_activeController == stubCtrl) {
      _showKeypad(kickCtrl);
      return;
    }
    if (_activeController == kickCtrl) {
      _showKeypad(angleCtrl);
      return;
    }
    if (_activeController == angleCtrl) {
      _showKeypad(legCtrl);
      return;
    }
    if (_activeController == legCtrl) {
      _hideKeypad(); // Closes the keypad
      setState(() {
        _isMeasurementsExpanded = false; // Collapses Step 2
        _showBendingMethodCard = true; // Reveals Method choice
        _bendingMethodCardExpanded = true;
      });
      return;
    }

    if (_activeController == travelCtrl) {
      _showKeypad(takeUpCtrl);
      return;
    }
    if (_activeController == takeUpCtrl) {
      _showKeypad(gainCtrl);
      return;
    }
    if (_activeController == gainCtrl) {
      _hideKeypad();
      return;
    }
    if (_activeController == radiusCtrl) {
      _hideKeypad();
      return;
    }

    _hideKeypad();
  }

  Widget _buildParallelSetup() => Container(
    margin: const EdgeInsets.only(top: 2),
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
    decoration: BoxDecoration(
      color: Colors.black.withAlpha(180),
      border: Border.all(color: const Color(0xFFC8C8C8), width: 1.5),
      borderRadius: BorderRadius.circular(8)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Parallel Setup', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      _inlineField('Pipe Count', _parallelCountCtrl, suffix: null,
        onTap: () => _showKeypad(_parallelCountCtrl)),
      const SizedBox(height: 4),
      _inlineField('Spacing', _parallelSpacingCtrl, suffix: '"',
        onTap: () => _showKeypad(_parallelSpacingCtrl)),
      const SizedBox(height: 4),
      Row(children: [
        Expanded(child: _parallelSpacingButton(
          label: 'Space Between', selected: !_parallelSpacingIsC2C,
          onTap: () => setState(() => _parallelSpacingIsC2C = false))),
        const SizedBox(width: 4),
        Expanded(child: _parallelSpacingButton(
          label: 'Center to Center', selected: _parallelSpacingIsC2C,
          onTap: () => setState(() => _parallelSpacingIsC2C = true))),
      ]),
      const SizedBox(height: 12),
      const Text('Choose your Kick type and direction in Rack Builder. Your bend measurements and bender will be filled in.',
        style: TextStyle(color: Colors.white70)),
      const SizedBox(height: 12),
      _buildSilverButton(label: 'Continue to Rack Builder', height: 52,
        isActive: true, onTap: _openParallelRack),
      const SizedBox(height: 8),
      _buildSilverButton(label: 'Back to Results', height: 44,
        onTap: _closeParallelSetup),
    ]),
  );

  Widget _parallelSpacingButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) => Semantics(
    button: true,
    selected: selected,
    child: Container(
      height: 44,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: selected
              ? const [Color(0xFF8A1010), Color(0xFFE53935)]
              : const [Color(0xFF3A3A3D), Color(0xFF1F1F21)],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: selected ? const Color(0xFFE53935) : const Color(0xFF9E9E9E),
          width: selected ? 2 : 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Center(child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: const TextStyle(
                color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
            )),
          ),
        ),
      ),
    ),
  );

  void _beginParallelSetup() {
    _hideKeypad();
    setState(() {
      _parallelCountCtrl.clear();
      _parallelSpacingCtrl.clear();
      _showParallelSetup = true;
    });
  }

  void _closeParallelSetup() {
    _hideKeypad();
    setState(() => _showParallelSetup = false);
  }

  Future<void> _openParallelRack() async {
    final handoff = _completedKick;
    if (handoff == null) return;
    final countValue = _parseInches(_parallelCountCtrl.text);
    final spacing = _parseInches(_parallelSpacingCtrl.text);
    if (!countValue.isFinite || countValue < 1 || countValue > 24 ||
        countValue != countValue.roundToDouble() || !spacing.isFinite || spacing <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Enter a whole pipe count from 1 to 24 and spacing greater than zero.')));
      return;
    }
    final count = countValue.toInt();
    _hideKeypad();
    if (_allowances.isAdjusted) {
      final open = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
        title: const Text('Open Parallel Kick 90?'),
        content: const Text('Parallel uses the original measurements. Your applied rigid allowances stay on this Kick 90 result when you return.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Open Parallel')),
        ],
      ));
      if (!mounted || open != true) return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider(
      create: (_) => RackState(),
      child: RackBuilderScreen(
        initialKick: handoff, initialPipeCount: count, initialSpacing: spacing,
        initialSpacingIsC2C: _parallelSpacingIsC2C,
        initialPipeSizes: List.filled(count, bending_data.pipeSizes[handoff.bender.conduitSize] ?? handoff.bender.conduitSize),
        boxLayoutConduitType: handoff.bender.conduitType == bending_data.ConduitType.emt ? 'EMT' : 'RMC',
        initialBender: handoff.bender, initialBendingMethod: handoff.method,
        initialIsArrowMethod: false, initialBenderDirectionReversed: false,
      ),
    )));
  }

  void _onKeypadTap(String value) {
    if (_activeController == null) return;
    final controller = _activeController!;
    final text = controller.text;

    setState(() { // Added setState to keep symbols in sync live
      if (value == '⌫') {
        if (text.isNotEmpty) {
          controller.text = text.substring(0, text.length - 1);
        }
      } else if (value == '✔') {
        if (controller.text.isNotEmpty) {
          final decimalValue = _parseInches(controller.text);
          controller.text = controller == angleCtrl
              ? _formatKickAngle(decimalValue)
              : fmtInches(decimalValue, addInchMark: false);
        }
        _advanceKeypadFocus();
      } else {
        if (value.contains('/') && text.isNotEmpty && !text.endsWith(' ')) {
          final lastChar = text.characters.last;
          if (lastChar != ' ' && int.tryParse(lastChar) != null) {
            controller.text += ' ';
          }
        }
        controller.text += value;
      }
    });
  }
  void _onNameKeyTap(String value) {
    if (value == '⌫') {
      if (_customBenderName.isNotEmpty) {
        setState(() {
          _customBenderName =
              _customBenderName.substring(0, _customBenderName.length - 1);
        });
      }
      return;
    }

    if (value == 'CLEAR') {
      setState(() {
        _customBenderName = '';
      });
      return;
    }

    if (value == '✔') {
      _finishSaveCustomBender();
      return;
    }

    if (_customBenderName.length < 24) {
      setState(() {
        _customBenderName += value;
      });
    }
  }


  Future<void> _loadCustomBenders() async {
    final benders = await bending_data.BenderStore.load();
    if (!mounted) return;
    setState(() {
      _customBenders.clear();
      _customBenders.addAll(benders);
    });
    await loadPreviousBenderSetup(_customBenders);
  }

  void _usePreviousSetup(bending_data.Bender previous) {
    setState(() {
      _selectedPipeSize = previous.conduitSize;
      _selectedBrand = previous.brand;
      _selectedConduitType = previous.conduitType == bending_data.ConduitType.emt ? BoxLayoutConduitType.emt : BoxLayoutConduitType.grc;
    });
    _updateBenderData();
  }


  void _finishSaveCustomBender() {
    final name = _customBenderName.trim();
    if (name.isEmpty) return;

    final newBender = bending_data.Bender(
      brand: name,
      model: name,
      conduitSize: _selectedPipeSize ?? 'N/A',
      conduitType: _selectedConduitType == BoxLayoutConduitType.emt
          ? bending_data.ConduitType.emt
          : bending_data.ConduitType.rigid,
      clr: _parseInches(radiusCtrl.text),
      deduct: _parseInches(takeUpCtrl.text),
      gain: _parseInches(gainCtrl.text),
    );

    setState(() {
      // Centralized store handles overwrite logic
      _customBenders.removeWhere((b) =>
      b.brand == name &&
          b.conduitSize == newBender.conduitSize &&
          b.conduitType == newBender.conduitType
      );

      _customBenders.add(newBender);
      bending_data.BenderStore.save(newBender);
      _selectedBrand = newBender.brand;

      _isEditMode = false;
      _isNameEntryMode = false;
      _customBenderName = '';
    });

    _updateBenderData();
    _hideKeypad();
  }


  void _showKeypad(TextEditingController controller) {
    if (controller.text.isNotEmpty) {
      controller.clear();
    }
    setState(() {
      _activeController = controller;
      _isKeypadVisible = true;
    });
  }

  void _hideKeypad() {
    setState(() {
      if (_activeController != null &&
          _activeController!.text.isNotEmpty) {
        final decimalValue = _parseInches(_activeController!.text);
        _activeController!.text = _activeController == angleCtrl
            ? _formatKickAngle(decimalValue)
            : fmtInches(decimalValue, addInchMark: false);
      }
      _activeController = null;
      _isKeypadVisible = false;
    });
  }

  void _toggleEditMode() {
    if (_isEditMode) {
      setState(() {
        _isEditMode = false;
      });
      _hideKeypad();
      return;
    }

    setState(() {
      _isEditMode = true;
      _isNewBender = true;
      _selectedBrand = null; // Ensure brand is null to show "Editing: [Name]" correctly
      _resolvedBender = null;
      _customBenderName = ''; // Reset name so it says "Custom" when creating new

      travelCtrl.clear();
      takeUpCtrl.clear();
      gainCtrl.clear();
      setbackCtrl.clear();
      radiusCtrl.clear();
    });

    if (_selectedPipeSize != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_showTravelField) {
          _showKeypad(travelCtrl);
        } else {
          _showKeypad(takeUpCtrl);
        }
      });
    }
  }
  void _cancelEditMode() {
    setState(() {
      _isEditMode = false;
    });

    _hideKeypad();
    _updateBenderData();
  }


  @override
  Widget build(BuildContext context) {

    return PopScope(
      canPop: !_showParallelSetup,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _showParallelSetup) _closeParallelSetup();
      },
      child: Scaffold(
      backgroundColor: kBlack,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F1F1F),
        foregroundColor: kLight,
        centerTitle: true,
        leadingWidth: 160,
        // Balanced for Home + Back Arrow + Reset
        leading: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.home),
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const MainMenuScreen()),
                      (route) => false,
                );
              },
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
                if (_showParallelSetup) {
                  _closeParallelSetup();
                  return;
                }
                _hideKeypad();
                if (_currentStep > 0) {
                  setState(() {
                    _currentStep -= 1;
                    _isBenderExpanded = _currentStep == 0;
                    _isMeasurementsExpanded = _currentStep == 1;
                    _isResultsExpanded = _currentStep == 3;
                    _showBendingMethodCard = false;
                  });
                } else {
                  // Furthest back: Clears the vendor/screen instead of exiting
                  _startNewBend();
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
            'Kick 90',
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
                              kLight.withValues(alpha: 0.2 +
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
                  _showHelpDialog(context);
                },
              ),
            ],
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const CodeScreen(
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
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
              child: ListView(
                key: ValueKey(_showParallelSetup),
                children: _showParallelSetup ? [_buildParallelSetup()] : [
                  if (!_isResultsExpanded) ...[
                    _buildBenderSection(),
                    const SizedBox(height: 4),

                    _buildMeasurementsSection(),
                    const SizedBox(height: 4),
                    if (_showBendingMethodCard) ...[
                      _buildBendingMethodCard(),
                      const SizedBox(height: 4),
                    ],

                    _buildCalculateSection(),
                    const SizedBox(height: 4),
                  ],

                  _buildResultsSection(),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),

          if (!_isKeypadVisible && !_isNameEntryMode)
            _buildInfoBar(),

          if (_isNameEntryMode)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: BoxDecoration(
                      color: kBlack.withAlpha(180),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFC0C0C0),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Save Custom Bender',
                          style: TextStyle(
                            color: kLight,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          height: 52,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: kBlack,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white54, width: 1.2),
                          ),
                          child: Text(
                            _customBenderName.isEmpty
                                ? 'Enter a nickname'
                                : _customBenderName,
                            style: TextStyle(
                              color: _customBenderName.isEmpty
                                  ? Colors.white38
                                  : kLight,
                              fontSize: 18,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _buildSilverButton(
                                label: 'Cancel',
                                height: 40,
                                onTap: () {
                                  setState(() {
                                    _isNameEntryMode = false;
                                    _customBenderName = '';
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildSilverButton(
                                label: 'Save',
                                height: 40,
                                isActive: true,
                                onTap: _customBenderName.trim().isEmpty
                                    ? null
                                    : _finishSaveCustomBender,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                SafeArea(top: false, child: AlphaInputKeypad(onTap: _onNameKeyTap)),
              ],
            ),

          if (_isKeypadVisible)
            SafeArea(top: false, child: NumericInputKeypad(onTap: _onKeypadTap)),
        ],
      ),
      ),
    );
  }
  Widget _sectionCard({
    required String title,
    bool isActive = false,
    Widget? child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white54,
          width: 1.6,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: LinearGradient(
                  colors: isActive
                      ? const [Color(0xFF8A1010), Color(0xFFD12A2A)]
                      : const [Color(0xFF5A5A5F), Color(0xFF232626)],
                ),
                border: Border.all(
                  color: Colors.white38,
                  width: 1.3,
                ),
              ),
              child: Center(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (isActive && child != null) ...[
              const SizedBox(height: 10),
              child,
            ],
          ],
        ),
      ),
    );
  }
  Widget _actionButton(String label, {bool selected = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
        gradient: LinearGradient(
          colors: selected
              ? const [Color(0xFF7D1111), Color(0xFFB02020)]
              : const [Color(0xFF3A3A3A), Color(0xFF1E1E1E)],
        ),
      ),
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
  Widget _fullButton(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
        gradient: const LinearGradient(
          colors: [Color(0xFF3A3A3A), Color(0xFF1E1E1E)],
        ),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
  Widget _inputRow(String label) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 15),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 120,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.green.withAlpha(180), width: 2),
          ),
        ),
      ],
    );
  }
  Widget _dropdownField(String hint) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(hint, style: const TextStyle(color: Colors.white54)),
          const Icon(Icons.arrow_drop_down, color: Colors.white54),
        ],
      ),
    );
  }
  Widget _infoBar(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(color: Colors.white70),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildBenderSection() {
    return _buildGroupContainer(
      child: Column(
        children: [
          _buildSilverButton(
            label: '1. BENDER & CONDUIT',
            fontSize: 19,
            height: 60,
            isActive: _currentStep == 0,
            onTap: () {
              setState(() {
                _currentStep = 0;
                _isBenderExpanded = !_isBenderExpanded;
                if (_isBenderExpanded) {
                  _isMeasurementsExpanded = false;
                  _isResultsExpanded = false;
                }
              });
            },
          ),
          if (_isBenderExpanded)
            Padding(
              padding: const EdgeInsets.only(top: 6.0),
              child: Column(
                children: [
                  _buildConduitTypeSelector(),
                  const SizedBox(height: 6),

                  _buildPipeSizeSelector(),
                  const SizedBox(height: 6),
                  _buildBrandSelector(),
                  const SizedBox(height: 5),
                  if (previousBenderSetup case final previous? when _selectedPipeSize == null && !_isEditMode)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: _buildSilverButton(
                        label: 'Use Previous',
                        height: 40,
                        onTap: () => _usePreviousSetup(previous),
                      ),
                    ),

                  // MODIFIED: This button now disappears once a bender is selected
                  // It only shows if NO selection is made, or if we are actively editing
                  if (!_isEditMode && !_isBenderSetupComplete)
                    _buildSilverButton(
                        label: 'Create / Edit Custom Bender',
                        height: 40,
                        onTap: _toggleEditMode
                    ),

                  if (_isBenderSetupComplete || _isEditMode) ...[

                    if (_showTravelField)
                      _inlineField('90° Travel', travelCtrl, suffix: '"'),

                    _inlineField('Take Up', takeUpCtrl, onTap: _isEditMode
                        ? () => _showKeypad(takeUpCtrl)
                        : null, suffix: '"'),
                    _inlineField('Gain90', gainCtrl,
                        onTap: _isEditMode ? () => _showKeypad(gainCtrl) : null,
                        suffix: '"'),
                    _inlineField('Setback', setbackCtrl, suffix: '"'),
                    _inlineField('Radius / CLR', radiusCtrl, onTap: _isEditMode
                        ? () => _showKeypad(radiusCtrl) : null, suffix: '"'),

                    const SizedBox(height: 10),

                    if (_isEditMode)
                      Row(
                        children: [
                          Expanded(
                            child: _buildSilverButton(
                              label: 'Save Custom Bender',
                              height: 40,
                              isActive: true,
                              onTap: () {
                                setState(() {
                                  _isNameEntryMode = true;
                                  _customBenderName = '';
                                  _isKeypadVisible = false;
                                  _activeController = null;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _buildSilverButton(label: 'Cancel',
                                height: 40,
                                onTap: _cancelEditMode),
                          ),
                        ],
                      )
                    else
                      _buildSilverButton(
                        label: 'Done',
                        height: 40,
                        isActive: true,
                        isCheckmark: true,
                        onTap: () {
                          setState(() {
                            _isBenderExpanded = false;
                            _currentStep = 1;
                            _isMeasurementsExpanded = true;
                          });
                        },
                      ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMeasurementsSection() {
    final bool canOpen = _isBenderSetupComplete;

    return _buildGroupContainer(
      child: Column(
        children: [
          _buildSilverButton(
            label: '2. MEASUREMENTS',
            fontSize: 19,
            height: 60,
            isActive: _isMeasurementsExpanded,
            // Turns gray immediately when collapsed
            onTap: canOpen
                ? () {
              setState(() {
                _currentStep = 1;
                _isMeasurementsExpanded = !_isMeasurementsExpanded;

                if (_isMeasurementsExpanded) {
                  _isBenderExpanded = false;
                  _isResultsExpanded = false;
                  _showBendingMethodCard =
                  false; // Hide Method choice if re-opening data
                }
              });
            }
                : null,
          ),
          if (_isMeasurementsExpanded)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Column(
                children: [
                  _inlineField('Stub Height', stubCtrl,
                      onTap: () => _showKeypad(stubCtrl), suffix: '"'),
                  _inlineField('Kick Height', kickCtrl,
                      onTap: () => _showKeypad(kickCtrl), suffix: '"'),
                  _inlineField('Kick Angle', angleCtrl,
                      onTap: () => _showKeypad(angleCtrl), suffix: '°'),
                  _inlineField(
                      'Leg Length', legCtrl, onTap: () => _showKeypad(legCtrl),
                      suffix: '"'),

                  if (_kickTriangleInput != null) ...[
                    const SizedBox(height: 6),
                    _buildKickTriangleButton(fromResults: false),
                  ],

                  if (_isCalculateReady) ...[
                    const SizedBox(height: 6),
                    _buildSilverButton(
                      label: 'Continue',
                      height: 40,
                      isActive: true,
                      onTap: () {
                        _hideKeypad();
                        setState(() {
                          _isMeasurementsExpanded = false; // Collapses Step 2
                          _showBendingMethodCard =
                          true; // Reveals Method choice
                          _bendingMethodCardExpanded = true;
                        });
                      },
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBendingMethodCard() {
    final primaryMethod = _primaryBendingMethod;
    final isHook = primaryMethod == bending_data.BendingMethod.hook;

    return _buildGroupContainer(
      child: Column(
        children: [
          GestureDetector(
            onTap: () {
              setState(() {
                _bendingMethodCardExpanded = !_bendingMethodCardExpanded;
              });
            },
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'BENDING METHOD',
                      style: TextStyle(
                        color: kLight,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    _bendingMethodCardExpanded ? '⌃' : '⌄',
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
          if (_bendingMethodCardExpanded) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _buildSilverButton(
                    label: isHook ? 'USE HOOK' : 'USE NOTCH',
                    height: 40,
                    isActive: _bendingMethod == primaryMethod,
                    onTap: () {
                      setState(() {
                        _bendingMethod = primaryMethod;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildSilverButton(
                    label: 'USE CENTERLINE',
                    height: 40,
                    isActive: _bendingMethod ==
                        bending_data.BendingMethod.centerline,
                    onTap: () {
                      setState(() {
                        _bendingMethod =
                            bending_data.BendingMethod.centerline;
                      });
                    },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }


  Widget _buildCalculateSection() {
    return _buildGroupContainer(
      child: _buildSilverButton(
        label: '3. CALCULATE',
        isActive: _showBendingMethodCard,
        // ONLY turns red when the transition happens
        isCheckmark: _showBendingMethodCard,
        height: 60,
        fontSize: 20,
        onTap: _showBendingMethodCard
            ? () {
          _hideKeypad();
          setState(() {
            _currentStep = 3;
            _showBendingMethodCard = false;
            _bendingMethodCardExpanded = false;
          });
          calculate();
        }
            : null,
      ),
    );
  }

  KickTriangleInput? get _kickTriangleInput {
    final rise = _parseInches(kickCtrl.text);
    final angle = _parseAngle(angleCtrl.text);
    if (!rise.isFinite || !angle.isFinite || rise <= 0 || angle <= 0 || angle >= 90) {
      return null;
    }
    return (rise: rise, angle: angle);
  }

  double _kickTriangleRun(KickTriangleInput input) {
    final diagonal = bending_data.calculateKickDistanceBetweenBends(
      kickHeight: input.rise,
      angleDeg: input.angle,
    );
    return diagonal * math.cos(input.angle * math.pi / 180);
  }

  Widget _buildKickTriangleButton({required bool fromResults}) {
    final input = _kickTriangleInput;
    if (input == null) return const SizedBox.shrink();
    return _buildSilverButton(
      key: const ValueKey('kick-view-triangle'),
      label: 'View Triangle · Run ${fmtInches(_kickTriangleRun(input))}',
      height: 40,
      onTap: () => _openKickTriangle(input, fromResults: fromResults),
    );
  }

  Future<void> _openKickTriangle(
    KickTriangleInput original, {
    required bool fromResults,
  }) async {
    final edited = await Navigator.of(context).push<KickTriangleInput>(
      MaterialPageRoute(builder: (_) => TriangleCalculator(kickInput: original)),
    );
    if (!mounted || edited == null || edited == original) return;

    String transferValue(double value) {
      final text = value.toStringAsPrecision(8);
      return text.contains('.') && !text.contains('e')
          ? text.replaceFirst(RegExp(r'\.?0+$'), '')
          : text;
    }

    final riseText = transferValue(edited.rise);
    final angleText = _formatKickAngle(edited.angle);
    final next = (
      rise: edited.rise == original.rise ? original.rise : double.parse(riseText),
      angle: double.parse(angleText),
    );

    final bender = _resolvedBender;
    final stub = _parseInches(stubCtrl.text);
    final leg = _parseInches(legCtrl.text);
    final od = bender == null
        ? 0.0
        : (bender.conduitType == bending_data.ConduitType.emt
            ? bending_data.emtOD
            : bending_data.grcOD)[bender.conduitSize] ?? 0.0;
    final preview = fromResults && bender != null && stub > 0 && leg > 0 && od > 0
        ? evaluateKickAngle(
            bender: bender,
            stub: stub,
            kickHeight: next.rise,
            leg: leg,
            od: od,
            gain: _rawGain,
            method: _bendingMethod,
            angle: next.angle,
            startAllowance: _allowances.start,
            endAllowance: _allowances.end,
          )
        : null;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        title: const Text('Review Kick Triangle',
            style: TextStyle(color: Colors.white)),
        contentTextStyle: const TextStyle(color: Colors.white70, fontSize: 16),

        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kick height  ${fmtInches(next.rise)}'),
              Text('Kick angle  $angleText°'),
              Text('Run  ${fmtInches(_kickTriangleRun(next))}'),
              if (preview != null) ...[
                const SizedBox(height: 10),
                Text('Mark B  ${fmtInches(preview.markB)}'),
                Text('Cut length  ${fmtInches(preview.cutLength)}'),
                if (preview.reason case final reason?) ...[
                  const SizedBox(height: 8),
                  Text(reason),
                ],
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            style: TextButton.styleFrom(foregroundColor: Colors.white70),

            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('kick-triangle-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF9E2020),
              foregroundColor: Colors.white,
            ),

            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (!mounted || accepted != true) return;

    setState(() {
      _isKeypadVisible = false;
      _activeController = null;
      if (edited.rise != original.rise) kickCtrl.text = riseText;
      if (next.angle != original.angle) angleCtrl.text = '$angleText°';
      if (preview == null) {
        _completedKick = null;
        _clearanceWarning = null;
      }
    });
    if (preview != null) {
      calculate();
    } else {
      _resetToStep(1);
    }
  }

  Widget _buildAnglePreview() {
    final run = _completedKick;
    if (run == null) return const SizedBox.shrink();
    final bender = _resolvedBender;
    if (_parseInches(stubCtrl.text) != run.stub ||
        _parseInches(kickCtrl.text) != run.height ||
        _parseAngle(angleCtrl.text) != run.angle ||
        _parseInches(legCtrl.text) != run.leg || _bendingMethod != run.method ||
        bender?.brand != run.bender.brand || bender?.model != run.bender.model ||
        bender?.conduitSize != run.bender.conduitSize ||
        bender?.conduitType != run.bender.conduitType ||
        bender?.clr != run.bender.clr || bender?.deduct != run.bender.deduct ||
        _rawGain != run.bender.gain) {
      return const Text('Inputs changed. Calculate again before previewing angles.',
          style: TextStyle(color: Colors.amber));
    }
    final od = (run.bender.conduitType == bending_data.ConduitType.emt
        ? bending_data.emtOD : bending_data.grcOD)[run.bender.conduitSize] ?? 0.0;
    return KickAnglePreview(
        key: ValueKey(run), currentAngle: run.angle, formatLength: fmtInches,
        options: kickAngleOptions(bender: run.bender, stub: run.stub,
            kickHeight: run.height, leg: run.leg, pipeOD: od,
            gain90: run.bender.gain, method: run.method,
            startAllowance: _allowances.start, endAllowance: _allowances.end),
        onApply: (option) {
          angleCtrl.text = '${option.angle == option.angle.roundToDouble() ? option.angle.toInt() : option.angle}°';
          calculate();
        });
  }

  Widget _buildResultsSection() {
    final bool canOpen =
        _currentStep >= 3 ||
            markAOut.isNotEmpty ||
            markBOut.isNotEmpty ||
            markCOut.isNotEmpty;

    return _buildGroupContainer(
      child: Column(
        children: [
          _buildSilverButton(
            label: '4. RESULTS',
            fontSize: 20,
            height: 60,
            isActive: _currentStep == 3,
            onTap: canOpen
                ? () {
              setState(() {
                _currentStep = 3;
                _isResultsExpanded = !_isResultsExpanded;

                if (_isResultsExpanded) {
                  _isBenderExpanded = false;
                  _isMeasurementsExpanded = false;
                }
              });
            }
                : null,
          ),

          if (_isResultsExpanded)
            Padding(
              padding: const EdgeInsets.only(top: 6.0),
              child: Column(
                children: [
                  if (_clearanceWarning != null)
                    BenderFitNotice(
                        message: '$_clearanceWarning\nTap ‘Results’ to review your inputs, or try another angle here:',
                        anglePreview: _buildAnglePreview(),
                        onReview: () => setState(() {
                          _isResultsExpanded = false;
                          _isMeasurementsExpanded = true;
                          _isBenderExpanded = false;
                          _showBendingMethodCard = false;
                          _currentStep = 1;
                        })),
                  _resultRow('Mark A — Stub', markAOut),
                  _resultRow('Mark B — Kick', markBOut),
                  _resultRow('Mark C — Cut length', markCOut),
                  const SizedBox(height: 6),
                  _buildKickTriangleButton(fromResults: true),

                  const SizedBox(height: 6),

                  Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 12),
                          child: Transform.translate(
                            offset: const Offset(-10, 0),
                            child: Image.asset(
                              'assets/images/bends/kick_90.png',
                              width: double.infinity,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                            ),
                          ),
                        ),

                        SizedBox(
                          height: _bottomMeasurementGraphicHeight - _measurementGraphicLift +
                              MediaQuery.textScalerOf(context).scale(24) - 24,
                          child: OverflowBox(
                            alignment: Alignment.topCenter,
                            minHeight: _bottomMeasurementGraphicHeight +
                                MediaQuery.textScalerOf(context).scale(24) - 24,
                            maxHeight: _bottomMeasurementGraphicHeight +
                                MediaQuery.textScalerOf(context).scale(24) - 24,
                            child: Transform.translate(
                              offset: const Offset(0, -_measurementGraphicLift),
                              child: _StarterResultGraphic(
                                markA: markAOut,
                                markB: markBOut,
                                markC: markCOut,
                              ),
                            ),
                          ),
                        ),
                      ],
                  ),
                  if (_isRigid && _completedKick != null) ...[
                    const SizedBox(height: 8),
                    const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 18), SizedBox(width: 6),
                      Expanded(child: Text(rigidCutLengthWarning, style: TextStyle(color: Colors.amber, fontSize: 13))),
                    ]),
                    const SizedBox(height: 6),
                    _buildSilverButton(label: _allowances.isAdjusted ? 'Rigid allowances applied · Edit' : 'Rigid cut length adjustments',
                      isApplied: _allowances.isAdjusted,
                      height: 44, fontSize: 15, onTap: _editRigidAllowances),
                  ],
                  const SizedBox(height: 6),
                  _buildResultActions(),
                ],
              ),
            ),
        ],
      ),
    );
  }
  Widget _buildResultActions() => Row(
    children: [
      Expanded(
        child: _buildSilverButton(
          label: 'Start New Bend',
          height: 44,
          onTap: _startNewBend,
        ),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: _buildSilverButton(
          label: 'Parallel',
          height: 44,
          isActive: _showParallelSetup,
          onTap: _beginParallelSetup,
        ),
      ),
    ],
  );

  Widget _buildResultModeButtons() {
    final bool useNotch =
        _bendingMethod == bending_data.BendingMethod.notch;

    return Row(
      children: [
        Expanded(
          child: _buildSilverButton(
            label: 'Use Notch',
            height: 40,
            isActive: useNotch,
            onTap: () {
              setState(() {
                _bendingMethod = bending_data.BendingMethod.notch;
              });

              if (_isCalculateReady) calculate();
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildSilverButton(
            label: 'Use Centerline',
            height: 40,
            isActive: !useNotch,
            onTap: () {
              setState(() {
                _bendingMethod = bending_data.BendingMethod.centerline;
              });

              if (_isCalculateReady) calculate();
            },
          ),
        ),
      ],
    );
  }
  Widget _resultRow(String label, String value) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(145),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFC0C0C0), width: 1.1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 132,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF8A1010), Color(0xFFD12A2A)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFB0B0B0), width: 1),
                ),
                child: Text(
                  value.isEmpty ? '—' : value,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 19,
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildBenderSetupFields() {
    return Padding(
      padding: const EdgeInsets.only(top: 12.0),
      child: Column(
        children: [
          _buildConduitTypeSelector(),
          const SizedBox(height: 12),
          _buildPipeSizeSelector(),
          const SizedBox(height: 12),
          _buildBrandSelector(),


          const SizedBox(height: 12),
          if (_showTravelField) // Conditionally display the travel field
            _inlineField('90° Travel', travelCtrl, suffix: '"'),
          _inlineField('Take Up', takeUpCtrl,
              onTap: _isEditMode ? () => _showKeypad(takeUpCtrl) : null, suffix: '"'),
          _inlineField('Gain90', gainCtrl,
              onTap: _isEditMode ? () => _showKeypad(gainCtrl) : null, suffix: '"'),
          _inlineField('Radius / CLR', radiusCtrl,
              onTap: _isEditMode ? () => _showKeypad(radiusCtrl) : null, suffix: '"'),
          const SizedBox(height: 12),
          if (_isEditMode) ...[
            Row(
              children: [
                Expanded(
                  child: _buildSilverButton(
                    label: 'Save Custom Bender',
                    height: 44,
                    isActive: true,
                    onTap: () {
                      setState(() {
                        _isNameEntryMode = true;
                        _customBenderName = '';
                        _isKeypadVisible = false;
                        _activeController = null;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildSilverButton(
                    label: 'Cancel',
                    height: 44,
                    onTap: _cancelEditMode,
                  ),
                ),
              ],
            ),
          ] else ...[
            _buildSilverButton(
              label: 'Create / Edit Custom Bender',
              height: 44,
              onTap: _toggleEditMode,
            ),
          ],
        ],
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
              if (_selectedConduitType == BoxLayoutConduitType.emt) return;
              setState(() {
                _selectedConduitType = BoxLayoutConduitType.emt;
                _allowances = const RigidConduitAllowances();
                _selectedBrand = null;
              });
              _updateBenderData();
            },
          ),
        ),
        const SizedBox(width: 6.0), // Center gap now matches border gap
        Expanded(
          child: _buildSilverButton(
            label: 'Rigid',
            height: 40,
            isActive: _selectedConduitType == BoxLayoutConduitType.grc,
            onTap: () {
              if (_selectedConduitType == BoxLayoutConduitType.grc) return;
              setState(() {
                _selectedConduitType = BoxLayoutConduitType.grc;
                _selectedBrand = null;
              });
              _updateBenderData();
            },
          ),
        ),
      ],
    );
  }


  void _showBrandPicker() {
    final size = _selectedPipeSize;
    if (size == null) return;
    final type = _selectedConduitType == BoxLayoutConduitType.emt
        ? bending_data.ConduitType.emt
        : bending_data.ConduitType.rigid;
    final customBenders = bending_data.bendersForConduit(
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
          conduitSize: size, conduitType: type, customBenders: customBenders),
        selectedBrand: _selectedBrand,
        onSelected: (name) {
          setState(() => _selectedBrand = name);
          _updateBenderData();
        },
        onDelete: (name) {
          setState(() {
            _customBenders.removeWhere((b) => b.brand == name);
            bending_data.BenderStore.delete(name);
            forgetDeletedBender(name);
            if (_selectedBrand == name) {
              _selectedBrand = null;
              _updateBenderData();
            }
          });
        },
        onEdit: (name) {
          final bender = customBenders.firstWhereOrNull((b) => b.brand == name);
          if (bender != null) {
            setState(() {
              _isEditMode = true;
              _isNewBender = false;
              _selectedBrand = null; // Clear selection to show fields
              _resolvedBender = null;
              _selectedPipeSize = bender.conduitSize;
              _allowances = const RigidConduitAllowances();
              _selectedConduitType = bender.conduitType == bending_data.ConduitType.emt
                  ? BoxLayoutConduitType.emt
                  : BoxLayoutConduitType.grc;

              takeUpCtrl.text = fmtInches(bender.deduct, addInchMark: false);
              gainCtrl.text = fmtInches(bender.gain, addInchMark: false);
              radiusCtrl.text = fmtInches(bender.clr, addInchMark: false);
              
              // Force Setback calculation immediately
              final setback = bender.deduct - bender.gain;
              setbackCtrl.text = fmtInches(setback, addInchMark: false);

              _customBenderName = bender.brand;
            });
            // Focus on takeup to start editing
            _showKeypad(takeUpCtrl);
          }
        },
      ),
    );
  }

  Widget _buildBrandSelector() {
    if (currentBenderSetup case final setup? when !_isEditMode) {
      return CurrentBenderSetup(
        bender: setup,
        onChange: _showBrandPicker,
        margin: EdgeInsets.zero,
      );
    }
    return GestureDetector(
      onTap: _selectedPipeSize == null ? null : _showBrandPicker,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFC0C0C0), // Changed to stay silver
            width: 1.2,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _isEditMode
                    ? (_isNewBender ? 'Custom' : 'Editing: $_customBenderName')
                    : (_selectedBrand ?? 'Select Bender Brand'),
                style: TextStyle(
                  color: (_selectedBrand == null && !_isEditMode)
                      ? Colors.white70
                      : kLight,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: Colors.white54, size: 28),
          ],
        ),
      ),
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
          if (_selectedPipeSize == newValue && !_isEditMode) return;
          setState(() {
            _selectedPipeSize = newValue;
            _allowances = const RigidConduitAllowances();
            _selectedBrand = null;
          });
          _updateBenderData();
          if (_isEditMode) {
            _showKeypad(takeUpCtrl);
          }
        },
        itemBuilder: (context) {
          return bending_data.pipeSizes.keys.map((String value) {
            final bool selected = value == _selectedPipeSize;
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
              Icon(
                  Icons.arrow_drop_down, color: needsPipeSize ? kGreen : Colors.white54, size: 28),
            ],
          ),
        ),
      ),
    );
  }

  void _showHelpDialog(BuildContext context) {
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
          'Kick 90 Help',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: const SingleChildScrollView(
            child: ListBody(
              children: [
                Text(
                  '1. Take your measurements',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19),
                ),
                SizedBox(height: 4),
                Text(
                  'Enter the stub height, kick height, and kick angle. For leg length, measure from the free end of the leg to the back of the 90, before the kick is made.',
                  style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 16),
                Text(
                  '2. Lay out the marks and bend',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19),
                ),
                SizedBox(height: 4),
                Text(
                  'Lay out Marks A and B and cut Mark C in one pull of the tape, all from the same end of the straight conduit. '
                  'Make the 90 first. On a hand bender, line up Mark A with the arrow. On a machine bender, use its standard 90° reference. '
                  'For the kick, line up Mark B using the bending method you selected below.',
                  style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 16),
                Text(
                  'Use Notch:',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19),
                ),
                SizedBox(height: 4),
                Text(
                  notchBendingGuidance,
                  style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 16),
                Text(
                  'Use Hook:',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19),
                ),
                SizedBox(height: 4),
                Text(
                  hookBendingGuidance,
                  style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 16),
                Text(
                  'Use Centerline:',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19),
                ),
                SizedBox(height: 4),
                Text(
                  centerlineBendingGuidance,
                  style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 16),
                Text(
                  'Parallel:',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19),
                ),
                SizedBox(height: 4),
                Text(
                  'Sends your results into Rack Builder so you can build multiple parallel kicks and keep them aligned.',
                  style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.4),
                ),
              ],
            ),
          ),
        ),
        actions: [HelpVideoActions(screen: 'Kick 90', onClose: () => Navigator.pop(context))],
      ),
    );
  }

  Widget _buildInfoBar() {
    String message;

    if (_showParallelSetup) {
      message = 'Enter the pipe count and spacing for your parallel rack.\n'
          'Continue to choose the Kick type and direction in Rack Builder.';
    } else if (_isResultsExpanded) {
      message =
      'Marks are measured from one end before bending. Tap Results to review your inputs.\n'
          'Tap Parallel to send results to Rack Builder for aligned runs.';
    } else if (_showBendingMethodCard && _bendingMethodCardExpanded) {
      message = [
        bendingMethodTip(_primaryBendingMethod),
        bendingMethodTip(bending_data.BendingMethod.centerline),
      ].join('\n\n');
    } else if (_isBenderExpanded) {
      message =
      'Choose conduit type and pipe size, then select your bender.\nYou can also create and save your own custom bender.';
    } else if (_isMeasurementsExpanded) {
      message = 'Enter stub height, kick height and kick angle.\n'
          'Leg length: measure from the free end of the leg to the back of the 90 before making the kick.';
    } else if (_currentStep == 2) {
      message = 'Tap Calculate to generate your Kick 90 marks.';
    } else {
      message = 'Start with your bender and conduit setup.';
    }

    return CollapsibleTipsBar(text: message, large: true);

  }

  Widget _buildGroupContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(6.0), // Uniform 6px gap to the border
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC0C0C0), width: 1.5),
      ),
      child: child,
    );
  }

  Widget _buildSilverButton(
      {Key? key, required String label, VoidCallback? onTap, bool isActive = false, bool isApplied = false, bool isCheckmark = false, double height = 44, double fontSize = 15}) {
    final bool isEnabled = onTap != null;
    return Container(
      key: key,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: isApplied
              ? [const Color(0xFF20572C), const Color(0xFF163B20)]
              : isActive
              ? [const Color(0xFF8A1010), const Color(0xFFD12A2A)]
              : (isEnabled
              ? [const Color(0xFF4E4E52), const Color(0xFF2C3030)]
              : [Colors.grey.shade800, Colors.grey.shade900]),
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isApplied ? kGreen : const Color(0xFF9E9E9E), width: 1.1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap, borderRadius: BorderRadius.circular(12),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label, style: TextStyle(
                      color: isEnabled ? Colors.white : Colors.grey.shade500,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w700)),
                  if (isCheckmark) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.check_circle, color: kGreen, size: 24)
                  ]
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _inlineField(String label, TextEditingController c,
      {VoidCallback? onTap, String? suffix}) {
    final bool isActive = _activeController == c;
    final bool isReadOnly = onTap == null;

    // NEW: Logic to prevent double symbols (°) or (")
    // If the controller already has the symbol, we hide the suffix logic.
    final String? cleanSuffix = (suffix != null && c.text.contains(suffix))
        ? null
        : suffix;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          Expanded(
              child: Text(
                  label,
                  style: const TextStyle(fontSize: 16,
                      color: Colors.white70,
                      fontWeight: FontWeight.w600)
              )
          ),
          const SizedBox(width: 12),
          GestureDetector(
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
                        style: const TextStyle(fontSize: 18,
                            color: kLight,
                            fontWeight: FontWeight.w800),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          suffixText: cleanSuffix,
                          // Use the smart suffix here
                          suffixStyle: const TextStyle(fontSize: 18,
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
} // END of _Kick90ScreenState

class _StarterResultGraphic extends StatelessWidget {
  static const double _resultMeasureTextBottomOffset = 2.0;

  const _StarterResultGraphic({
    required this.markA,
    required this.markB,
    required this.markC,
  });

  final String markA;
  final String markB;
  final String markC;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;

      return Stack(
        alignment: Alignment.topLeft,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            bottom: MediaQuery.textScalerOf(context).scale(24) + 8,
            left: 6,
            right: 6,
            child: Image.asset(
              'assets/conduits/emt/pipe_5_ol.png',
              key: const ValueKey('kick-result-straight-pipe'),
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
          ),
          _downMark(width * 0.11, 3, 'A', markA),
          _downMark(width * 0.4, 3, 'B', markB),
          _downMark(width * 0.78, 3, 'C', markC),
          Positioned(
            bottom: _resultMeasureTextBottomOffset,
            left: 0,
            right: 0,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
              key: const ValueKey('kick-result-measuring-end'),
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.arrow_back, color: kLight, size: 24),
                const SizedBox(width: 8),
                const Text(
                  'Measure from this end',
                  style: TextStyle(
                    color: kLight,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ],
            )),
          ),
        ],
      );
    });
  }

  Widget _downMark(double x, double top, String label, String value) {
    return Positioned(
      left: x - 40,
      top: top + 15,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(191),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white24),
            ),
            child: Text(
              '$label: ${value.isEmpty ? "—" : value}',
              style: const TextStyle(
                color: kLight,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ),
          const RotatedBox(
            quarterTurns: 1,
            child: Text(
              "➜",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BeveledButton extends StatelessWidget {
  const _BeveledButton(
      {this.active = false, required this.onTap, required this.child});

  final bool active;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Container(
      height: 46,
      decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: active
                  ? [const Color(0xFF8A1010), const Color(0xFFD12A2A)]
                  : enabled
                  ? [const Color(0xFF4E4E52), const Color(0xFF2C3030)]
                  : [Colors.grey.shade800, Colors.grey.shade900]
          ),
          borderRadius: BorderRadius.circular(12), // Standardized Roundness
          border: Border.all(color: const Color(0xFF9E9E9E), width: 1.1)
      ),
      child: Material(
          color: Colors.transparent,
          child: InkWell(
              borderRadius: BorderRadius.circular(12), // Standardized Roundness
              onTap: onTap,
              child: Center(child: child)
          )
      ),
    );
  }
}
