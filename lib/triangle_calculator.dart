import 'help_video_actions.dart';
import 'tablet_tool_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'package:fraction/fraction.dart';
import 'main_menu_screen.dart';
import 'keypad_5.dart' show bendAngleKeyRows;

class TriangleCalculatorScreen extends StatelessWidget {
  const TriangleCalculatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TriangleCalculator();
  }
}

// ===========================================================================
// BEGIN SECTION: Triangle Diagram — Visual Foundation
// ===========================================================================
//
//  Purpose:
//  The drawing and hit targets share the animated triangle geometry.
//
//  Scope:
//  - TriangleDiagram Widget: The public-facing widget that can be placed in
//    the UI.
//  - _TriangleDiagramPainter: The CustomPainter that handles all the actual
//    drawing logic on the canvas.
//  - Geometry, positioning, colors, and static text labels.
//
//  Out of Scope:
//  - User interaction or state changes (handled by the main calculator).
//
// ===========================================================================

class TriangleDiagram extends StatelessWidget {
  const TriangleDiagram({
    super.key,
    this.selectedField,
    this.height = 200,
    this.adjValue,
    this.oppValue,
    this.hypValue,
    this.angleValue,
    this.riseOverRun,
    this.drawingScale = 1,
    this.fitSideLabelsInside = false,
    this.onFieldTap,
  });

  final TriangleField? selectedField;
  final String? adjValue;
  final String? oppValue;
  final String? hypValue;
  final String? angleValue;
  final double? riseOverRun;
  final double drawingScale;
  final bool fitSideLabelsInside;
  final ValueChanged<TriangleField>? onFieldTap;

  final double height;
  static ({Offset adj, Offset opp, Offset hyp, Offset angle}) _labels(
      Rect bounds, double? insideOppositeWidth) => (
        adj: Offset(bounds.center.dx, bounds.bottom + 8),
        opp: insideOppositeWidth == null
            ? Offset(bounds.right + 12, bounds.center.dy - 8)
            : Offset(
                bounds.right - 10,
                bounds.center.dy +
                    (insideOppositeWidth + 10) * bounds.height / bounds.width / 2 - 7.5,
              ),
        // Both HYP lines end at the midpoint x of the slope. The slope
        // descends to their left, keeping even a wide fraction clear of it.
        hyp: Offset(bounds.center.dx, bounds.center.dy - 34),
        angle: Offset(math.max(34, bounds.left - 20), bounds.bottom - 19),
      );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          double labelWidth(String text) => TextPainter.computeWidth(
                text: TextSpan(text: text, style: _TriangleDiagramPainter.labelStyle),
                textDirection: TextDirection.ltr,
              );
          final oppositeWidth = math.max(labelWidth('OPP'), labelWidth(oppValue ?? ''));
          final adjacentWidth = math.max(labelWidth('ADJ'), labelWidth(adjValue ?? ''));
          final thirtyDegreeSlope = math.tan(math.pi / 6);
          return TweenAnimationBuilder<Offset>(
            tween: Tween(end: Offset(riseOverRun ?? thirtyDegreeSlope, drawingScale)),
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOut,
            builder: (context, dimensions, _) {
              final ratio = dimensions.dx;
              final scale = dimensions.dy;
              const innerInset = 14.0;
              final oppositeGutter = (oppositeWidth + 24).clamp(55.0, 104.0).toDouble();
              final drawingWidth = math.max(1.0, size.width - oppositeGutter * 2);
              // Keep the same drawing clearance before and during entry.
              const insideClearance = 38.0;
              final insideWidth = scale * math.min(math.max(1.0, size.width - innerInset * 2),
                  math.max(1.0, size.height - insideClearance) / ratio);
              // Check the height at the left edge of the two-line label,
              // where it is closest to the sloped side.
              final oppositeInside = ratio <= thirtyDegreeSlope + 1e-9 &&
                  (insideWidth - oppositeWidth - 10) * ratio >= 42;
              double? insideOppositeWidth = oppositeInside ? oppositeWidth : null;
              final width = oppositeInside ? insideWidth : scale * math.min(drawingWidth,
                  math.max(1.0, size.height - 68) / ratio);
              final insideOffset = fitSideLabelsInside ? 12.0 : 11.0;
              var bounds = Rect.fromCenter(
                  center: Offset(size.width / 2,
                      size.height / 2 - (oppositeInside ? insideOffset : 0)),
                  width: width, height: width * ratio);
              const inset = 8.0;
              const lineHeight = 16.0;
              double slopeY(double x) =>
                  bounds.bottom - (x - bounds.left) * ratio;
              final adjLeft = bounds.center.dx - adjacentWidth / 2;
              final adjRight = bounds.center.dx + adjacentWidth / 2;
              final adjacentInside = adjRight <= bounds.right - inset &&
                  bounds.bottom - inset - lineHeight * 2 >= slopeY(adjLeft) + inset;
              if (adjacentInside) {
                bounds = bounds.shift(Offset(
                    0, math.min(12.0, size.height - bounds.bottom - inset)));
              }
              final adjTop = bounds.bottom - inset - lineHeight * 2;
              Offset? compactOpposite;
              if (fitSideLabelsInside) {

                final oppRight = bounds.right - inset;
                final oppLeft = oppRight - oppositeWidth;
                final oppHeight = oppValue?.isNotEmpty == true
                    ? lineHeight * 2
                    : lineHeight;
                final oppBottom = adjacentInside && oppLeft < adjRight + inset
                    ? adjTop - inset
                    : bounds.bottom - inset;
                final oppTop = slopeY(oppLeft) + inset;
                final canFitOpposite = oppBottom - oppTop >= oppHeight;
                insideOppositeWidth = canFitOpposite ? oppositeWidth : null;

                if (canFitOpposite) {
                  compactOpposite = Offset(oppRight,
                      (oppTop + oppBottom - oppHeight + lineHeight) / 2);
                }
              }
              final baseLabels = _labels(bounds, insideOppositeWidth);
              final labels = (
                adj: adjacentInside
                    ? Offset(bounds.center.dx, adjTop + lineHeight / 2)
                    : baseLabels.adj,
                opp: compactOpposite ?? baseLabels.opp,
                hyp: baseLabels.hyp,
                angle: fitSideLabelsInside
                    ? baseLabels.angle - const Offset(0, 8)
                    : baseLabels.angle,
              );
              return Stack(children: [
                Positioned.fill(
                  child: DecoratedBox(
                    key: const ValueKey('triangle-diagram-frame'),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF341310), Color(0xFF171417)],
                      ),
                      border: Border.all(color: const Color(0xFF52484A)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                CustomPaint(
                  size: size,
                  painter: _TriangleDiagramPainter(
                    selectedField: selectedField,
                    bounds: bounds,
                    insideOppositeWidth: insideOppositeWidth,
                    labelPositions: labels,
                    adjValue: adjValue,
                    oppValue: oppValue,
                    hypValue: hypValue,
                    angleValue: angleValue,
                  ),
                ),
                _buildHitArea(labels.adj + const Offset(0, 9), TriangleField.adj),
                _buildHitArea(
                    labels.opp + Offset(insideOppositeWidth != null ? -oppositeWidth / 2 : 24, 7),
                    TriangleField.opp),
                _buildHitArea(labels.hyp + const Offset(-18, 7), TriangleField.hyp),
                _buildHitArea(labels.angle, TriangleField.angle),
              ]);
            },
          );
        },
      ),
    );
  }

  Widget _buildHitArea(Offset pos, TriangleField field) {
    const double size = 60; // generous hit area
    return Positioned(
      left: pos.dx - size / 2,
      top: pos.dy - size / 2,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onFieldTap?.call(field);
        },
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: size,
          height: size,
          color: Colors.transparent,
        ),
      ),
    );
  }
}

class _TriangleDiagramPainter extends CustomPainter {
  static const labelStyle = TextStyle(
    color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700,
  );
  _TriangleDiagramPainter({
    required this.selectedField,
    required this.bounds,
    this.insideOppositeWidth,
    required this.labelPositions,
    this.adjValue,
    this.oppValue,
    this.hypValue,
    this.angleValue,
  });

  final TriangleField? selectedField;
  final Rect bounds;
  final double? insideOppositeWidth;
  final String? adjValue;
  final String? oppValue;
  final String? hypValue;
  final String? angleValue;
  final ({Offset adj, Offset opp, Offset hyp, Offset angle}) labelPositions;
  ({Offset adj, Offset opp, Offset hyp, Offset angle}) get labels => labelPositions;

  @override
  void paint(Canvas canvas, Size size) {
    final paintFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF5A5A5E), // button-style gray
          Color(0xFF2E2E32),
        ],
      ).createShader(Offset.zero & size);

    final paintStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.white;

    final A = bounds.bottomRight;
    final B = bounds.bottomLeft;
    final C = bounds.topRight;

    final path = Path()
      ..moveTo(A.dx, A.dy)
      ..lineTo(B.dx, B.dy)
      ..lineTo(C.dx, C.dy)
      ..close();

    canvas.drawPath(path, paintFill);
    canvas.drawPath(path, paintStroke);

    // --- Active Highlight Glow ---
    if (selectedField != null) {
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..color = const Color(0xFFFF3B30).withAlpha(150)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);

      final glowPath = Path();
      switch (selectedField!) {
        case TriangleField.adj:
          glowPath.moveTo(A.dx, A.dy);
          glowPath.lineTo(B.dx, B.dy);
          break;
        case TriangleField.opp:
          glowPath.moveTo(A.dx, A.dy);
          glowPath.lineTo(C.dx, C.dy);
          break;
        case TriangleField.hyp:
          glowPath.moveTo(B.dx, B.dy);
          glowPath.lineTo(C.dx, C.dy);
          break;
        case TriangleField.angle:
          // Just draw a small arc or glow at the angle corner (B)
          canvas.drawCircle(B + const Offset(15, -10), 12, glowPaint);
          break;
      }
      if (selectedField != TriangleField.angle) {
        canvas.drawPath(glowPath, glowPaint);
      }
    }

    // --- Labels & Values (linked for easy adjustment) ---
    // Note: Adjust the 'basePosition' line for each group to move them together.

    final adjBasePos = labels.adj;
    _drawLabel(canvas, 'ADJ', adjBasePos); // The Label
    if (adjValue != null && adjValue!.isNotEmpty) {
      _drawLabel(canvas, adjValue!,
          adjBasePos + const Offset(0, 15)); // The Value
    }

    final oppBasePos = labels.opp;
    final oppWidth = insideOppositeWidth ?? math.max(1.0, size.width - oppBasePos.dx - 8);
    final oppAlignment = insideOppositeWidth == null ? 0.0 : 1.0;
    _drawLabel(canvas, 'OPP', oppBasePos, alignment: oppAlignment, maxWidth: oppWidth);
    if (oppValue != null && oppValue!.isNotEmpty) {
      _drawLabel(canvas, oppValue!, oppBasePos + const Offset(0, 15),
          alignment: oppAlignment, maxWidth: oppWidth);
    }

    final hypBasePos = labels.hyp;
    final hypWidth = math.max(1.0, hypBasePos.dx - 8);
    _drawLabel(canvas, 'HYP', hypBasePos, alignment: 1, maxWidth: hypWidth);
    if (hypValue != null && hypValue!.isNotEmpty) {
      _drawLabel(canvas, hypValue!, hypBasePos + const Offset(0, 15),
          alignment: 1, maxWidth: hypWidth);
    }

    final angleBasePos = labels.angle;
    if (angleValue != null && angleValue!.isNotEmpty) {
      _drawLabel(canvas, angleValue!, angleBasePos);
    } else {
      _drawLabel(canvas, '∠θ', angleBasePos);
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset pos,
      {double alignment = .5, double maxWidth = double.infinity}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: labelStyle,
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )
      ..layout(maxWidth: maxWidth);
    tp.paint(canvas, pos - Offset(tp.width * alignment, tp.height / 2));
  }


  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ===========================================================================
// END SECTION: Triangle Diagram — Visual Foundation
// ===========================================================================

class _TriangleHistoryItem {
  final Map<TriangleField, double> values;
  final List<TriangleField> inputs;
  final double? referenceHypotenuse;
  final String? triAngleStr, triOppStr, triAdjStr, triHypStr, triShrinkStr;
  final String? adjDiagram, oppDiagram, hypDiagram, angleDiagram;

  _TriangleHistoryItem({
    required this.values,
    required this.inputs,
    required this.referenceHypotenuse,
    this.triAngleStr,
    this.triOppStr,
    this.triAdjStr,
    this.triHypStr,
    this.triShrinkStr,
    this.adjDiagram,
    this.oppDiagram,
    this.hypDiagram,
    this.angleDiagram,
  });
}

enum TriangleField { angle, opp, adj, hyp }

typedef KickTriangleInput = ({double rise, double angle});

class TriangleCalculator extends StatefulWidget {
  const TriangleCalculator({super.key, this.kickInput, this.forOffset = false});

  final KickTriangleInput? kickInput;
  final bool forOffset;

  @override
  State<TriangleCalculator> createState() => _TriangleCalculatorState();
}

class _TriangleCalculatorState extends State<TriangleCalculator> with TickerProviderStateMixin {
  final GlobalKey<_RulerPadState> _padKey = GlobalKey<_RulerPadState>();

  late final AnimationController _infoAnimCtrl;
  bool _hasViewedInfo = false;

  List<String> _highlightedKeys = [];
  bool _flashTriangleResult = false;
  bool _isShowingAnswer = false;
  bool _isCheckmarkGreen = false;

  String _triDisplay = 'Select a field to begin';
  String _triCurrentInput = '';
  TriangleField? _selectedField;
  final Map<TriangleField, double> _triValues = {};
  double? _referenceHypotenuse;
  final List<TriangleField> _inputHistory = [];
  TriangleField? _heldField;
  bool _isEditingResult = false;
  String? _triAngleStr, _triOppStr, _triAdjStr, _triHypStr, _triShrinkStr;

  // New state variables for diagram display
  String? _adjForDiagram, _oppForDiagram, _hypForDiagram, _angleForDiagram;

  // Memory Recall (MR) state variables
  final List<_TriangleHistoryItem> _calcHistory = [];
  int _historyIndex = -1;
  String? _mrBadge;

  int _gcd(int a, int b) {
    while (b != 0) {
      final t = b;
      b = a % b;
      a = t;
    }
    return a.abs();
  }

  void _triggerTriangleResultFlash() {
    setState(() => _flashTriangleResult = true);
    Future.delayed(const Duration(milliseconds: 280), () {
      if (mounted) setState(() => _flashTriangleResult = false);
    });
  }

  @override
  void initState() {
    super.initState();
    _infoAnimCtrl = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();
    final kick = widget.kickInput;
    if (kick != null) {
      _triValues[TriangleField.opp] = kick.rise;
      _triValues[TriangleField.angle] = kick.angle;
      _inputHistory.addAll([TriangleField.opp, TriangleField.angle]);
      _calculateTriangle();
    }
  }

  @override
  void dispose() {
    _infoAnimCtrl.dispose();
    super.dispose();
  }

  String _angleInput(double angle) =>
      angle.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

  String _formatAngleValue(double angle) {
    if (widget.kickInput != null) {
      return '${_angleInput((angle * 10).round() / 10)}°';
    }
    if ((angle - angle.floor() - .5).abs() < 1e-9) {
      return '${angle.floor()} ½°';
    }
    return '${_angleInput(angle)}°';
  }

  String _formatTriangleResultValue(double value) {
    if (value.isNaN || value.isInfinite) return "Error";

    // Handle cases that result in a whole number
    if ((value - value.round()).abs() < 1e-9) {
      return '${value.round()}"';
    }

    final whole = value.floor();
    final decimal = value - whole;

    int sixteenths = (decimal * 16).round();

    // Handle cases where rounding decimal part results in a whole number
    if (sixteenths == 0) return '$whole"';
    if (sixteenths == 16) return '${whole + 1}"';

    // Handle the fractional part
    int num = sixteenths;
    int den = 16;
    final common = _gcd(num, den);
    num ~/= common;
    den ~/= common;

    if (whole == 0) return '$num/$den"';
    return '$whole $num/$den"';
  }

  Fraction _parseToFraction(String input) {
    final s = input.trim();
    if (s.isEmpty) return Fraction(0);

    if (s.contains(' ')) {
      final parts = s.split(' ');
      final whole = int.tryParse(parts[0]) ?? 0;
      final fracPart = parts.length > 1 ? parts[1] : '';
      if (fracPart.contains('/')) {
        final f = fracPart.split('/');
        final num = int.tryParse(f[0]) ?? 0;
        final den = int.tryParse(f[1]) ?? 1;
        final totalNum = whole.sign * (whole.abs() * den + num);
        return Fraction(totalNum, den);
      }
      return Fraction(whole);
    }

    if (s.contains('/')) {
      final f = s.split('/');
      return Fraction(int.tryParse(f[0]) ?? 0, int.tryParse(f[1]) ?? 1);
    }

    return Fraction.fromDouble(double.tryParse(s) ?? 0);
  }

  void _clearTriangleState() {
    setState(() {
      _triDisplay = 'Select a field to begin';
      _triCurrentInput = '';
      _selectedField = null;
      _triValues.clear();
      _referenceHypotenuse = null;
      _inputHistory.clear();
      _heldField = null;
      _isEditingResult = false;
      _highlightedKeys = [];
      _padKey.currentState?.clearSelection();
      _triAngleStr = null;
      _triOppStr = null;
      _triAdjStr = null;
      _triHypStr = null;
      _triShrinkStr = null;
      _adjForDiagram = null;
      _oppForDiagram = null;
      _hypForDiagram = null;
      _angleForDiagram = null;
      _isCheckmarkGreen = false;
      _isShowingAnswer = false;
      _historyIndex = -1;
      _mrBadge = null;
    });
  }

  void _handleMRPress() {
    if (_calcHistory.isEmpty) {
      setState(() {
        _triDisplay = 'No saved triangles in memory';
      });
      return;
    }

    setState(() {
      _historyIndex = (_historyIndex + 1) % _calcHistory.length;
      final item = _calcHistory[_historyIndex];

      _mrBadge = 'MR ${_historyIndex + 1}';
      _triValues.clear();
      _triValues.addAll(item.values);
      _referenceHypotenuse = item.referenceHypotenuse;
      _inputHistory
        ..clear()
        ..addAll(item.inputs);
      _heldField = null;
      _isEditingResult = false;

      _triAngleStr = item.triAngleStr;
      _triOppStr = item.triOppStr;
      _triAdjStr = item.triAdjStr;
      _triHypStr = item.triHypStr;
      _triShrinkStr = item.triShrinkStr;

      _adjForDiagram = item.adjDiagram;
      _oppForDiagram = item.oppDiagram;
      _hypForDiagram = item.hypDiagram;
      _angleForDiagram = item.angleDiagram;

      _isShowingAnswer = true;
      _triDisplay = 'Recalled MR ${_historyIndex + 1} of ${_calcHistory.length}';
      _triCurrentInput = '';
      _selectedField = null;
      _highlightedKeys.clear();
      _padKey.currentState?.clearSelection();
      _triggerTriangleResultFlash();
    });
  }

  void _handleKeyPress(String label) {
    _onTriangleKeyPress(label);
  }

  bool _commitCurrentFieldInput() {
    final field = _selectedField;
    if (field != null && _triCurrentInput.trim().isNotEmpty) {
      double val;
      if (_triCurrentInput == '22 1/2') {
        val = 22.5;
      } else {
        val = _parseToFraction(_triCurrentInput).toDouble();
      }

      if (val > 0) {
        _triValues[field] = val;
        final held = _heldField;
        if (held != null) {
          _inputHistory
            ..clear()
            ..addAll([held, field]);
        } else {
          _inputHistory.remove(field);
          _inputHistory.add(field);
          if (_inputHistory.length > 2) _inputHistory.removeAt(0);
        }
        final formattedValue = _selectedField == TriangleField.angle
            ? _formatAngleValue(val)
            : _formatTriangleResultValue(val);
        _updateDiagramWithFinalValue(_selectedField!, formattedValue);
        return true;
      }
    }
    return false;
  }

  void _onTriangleFieldSelect(TriangleField field) {
    if (_selectedField == field) return;
    setState(() {
      // The initial entry still supports tapping the next field to confirm.
      if (!_isEditingResult && _selectedField != null &&
          _commitCurrentFieldInput() && _inputHistory.length == 2) {
        _calculateTriangle();
      }

      if (_isShowingAnswer && _triHypStr?.isNotEmpty == true) {
        _isShowingAnswer = false;
        _isEditingResult = true;
      }

      if (_isEditingResult && _selectedField != null && _heldField == null) {
        if (_triValues.containsKey(field)) {
          _heldField = field;
          _triDisplay = 'Enter value for ${_selectedField!.name.toUpperCase()}';
        }
        return;
      }

      // Tapping the lock again lets you choose a different fixed measurement.
      if (_isEditingResult && field == _heldField) {
        if (_triCurrentInput.isNotEmpty) return;
        _heldField = null;
        _triDisplay = 'Lock another value to continue';
        return;
      }

      if (_selectedField case final previous?) {
        final value = _triValues[previous];
        if (value != null) {
          _updateDiagramWithFinalValue(previous, previous == TriangleField.angle
              ? _formatAngleValue(value) : _formatTriangleResultValue(value));
        }
      }
      _selectedField = null;
      _triCurrentInput = '';
      _highlightedKeys.clear();
      _padKey.currentState?.clearSelection();
      _isCheckmarkGreen = false;
      _isShowingAnswer = false;

      _selectedField = field;
      _triDisplay = _isEditingResult && _heldField == null
          ? 'Lock another value to continue'
          : 'Enter value for ${field.name.toUpperCase()}';
    });
  }

  void _updateDiagramWithInputValue(String input) {
    if (_selectedField == null) return;
    final value = input.trim().isEmpty ? null : (input.trim() + (_selectedField == TriangleField.angle ? '°' : '"'));
    setState(() {
      switch (_selectedField!) {
        case TriangleField.adj:
          _adjForDiagram = value;
          break;
        case TriangleField.opp:
          _oppForDiagram = value;
          break;
        case TriangleField.hyp:
          _hypForDiagram = value;
          break;
        case TriangleField.angle:
          _angleForDiagram = input.trim().isEmpty ? null : '${input.trim()}°';
          break;
      }
    });
  }

  void _onTriangleKeyPress(String label) {
    if (label == 'MR') {
      _handleMRPress();
      return;
    }
    if (_isEditingResult && (_selectedField == null || _heldField == null)) return;
    if (_selectedField == TriangleField.angle) {
      if (label == '22 ½') {
        final formattedAngle = _formatAngleValue(22.5);
        _triCurrentInput = '22 1/2';
        _highlightedKeys = ['22 1/2'];
        _isCheckmarkGreen = true;
        _padKey.currentState?.setSelection(_highlightedKeys);
        _updateDiagramWithFinalValue(TriangleField.angle, formattedAngle);
        _triDisplay = 'ANGLE = $formattedAngle  (tap ✓)';
        return;
      }
      if (label == '30' || label == '45' || label == '60') {
        _triCurrentInput = label;
        _highlightedKeys = [label];
        _isCheckmarkGreen = true;
        _padKey.currentState?.setSelection(_highlightedKeys);
        _updateDiagramWithInputValue(_triCurrentInput);
        _triDisplay = 'ANGLE = $label°  (tap ✓)';
        return;
      }
    }

    if (label == '+' || label == '-' || label == '×' || label == '÷') {
      return;
    }

    setState(() {
      if (label == '✓' || label == '=') {
        if (_isEditingResult && _triCurrentInput.trim().isEmpty) return;
        final committed = _commitCurrentFieldInput();
        if (!committed && _triCurrentInput.trim().isNotEmpty) {
          _triDisplay = 'Enter a measurement greater than zero';
          _isCheckmarkGreen = false;
          return;
        }
        _triCurrentInput = '';
        _selectedField = null;
        _highlightedKeys.clear();
        _padKey.currentState?.clearSelection();

        if (committed && _inputHistory.length >= 2) {
          _calculateTriangle();
        } else {
          _triDisplay = 'Select next field';
          _isCheckmarkGreen = false;
        }
        return;
      }

      if (label == '←') {
        if (_triCurrentInput.isNotEmpty) {
          final lastKey = _highlightedKeys.isNotEmpty
              ? _highlightedKeys.last
              : '';
          if (lastKey.isNotEmpty && _triCurrentInput.endsWith(lastKey)) {
            _triCurrentInput = _triCurrentInput
                .substring(0, _triCurrentInput.length - lastKey.length)
                .trim();
          } else {
            _triCurrentInput =
                _triCurrentInput
                    .substring(0, _triCurrentInput.length - 1)
                    .trim();
          }
          if (_highlightedKeys.isNotEmpty) _highlightedKeys.removeLast();
          _padKey.currentState?.setSelection(_highlightedKeys);
        }
        _updateDiagramWithInputValue(_triCurrentInput);
        _isCheckmarkGreen = _triCurrentInput.isNotEmpty;
      } else {
        if (_selectedField == null) {
          _triDisplay = "Select a field first";
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted && _triDisplay == "Select a field first") {
              setState(() {
                _triDisplay = 'Select a field to begin';
              });
            }
          });
          return;
        }

        final isFraction = label.contains('/');
        if (isFraction) {
          _highlightedKeys.removeWhere((key) => key.contains('/'));
          if (_triCurrentInput.contains('/')) {
            final lastSpace = _triCurrentInput.lastIndexOf(' ');
            _triCurrentInput =
            (lastSpace != -1) ? _triCurrentInput.substring(0, lastSpace) : '';
          }
          _triCurrentInput =
          _triCurrentInput.isEmpty ? label : "${_triCurrentInput
              .trim()} $label";
        } else {
          _triCurrentInput += label;
        }
        if (!_highlightedKeys.contains(label)) _highlightedKeys.add(label);
        _padKey.currentState?.setSelection(_highlightedKeys);
        _updateDiagramWithInputValue(_triCurrentInput);
        _isCheckmarkGreen = _triCurrentInput.isNotEmpty;
      }

      if (_selectedField != null) {
        if (_triCurrentInput.isNotEmpty) {
          final unit = _selectedField == TriangleField.angle ? '°' : '"';
          _triDisplay = '${_selectedField!.name.toUpperCase()} = $_triCurrentInput$unit  (tap ✓)';
        } else {
          _triDisplay = 'Enter value for ${_selectedField!.name.toUpperCase()}';
        }
      }
    });
  }

  void _updateDiagramWithFinalValue(TriangleField field, String formattedValue) {
    setState(() {
      switch (field) {
        case TriangleField.adj:
          _adjForDiagram = formattedValue;
          break;
        case TriangleField.opp:
          _oppForDiagram = formattedValue;
          break;
        case TriangleField.hyp:
          _hypForDiagram = formattedValue;
          break;
        case TriangleField.angle:
          _angleForDiagram = formattedValue;
          break;
      }
    });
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
          'Triangle Solver Help',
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
                  'Solve any right triangle by entering any two known values.',
                  style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 16),
                const Text(
                  'How to use:',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19),
                ),
                SizedBox(height: 4),
                const Text(
                  '1. Tap a field in the table or touch a part of the Triangle diagram directly.\n'
                  '2. Enter the measurement using the keypad.\n'
                  '3. Tap the checkmark (✔) to confirm.\n'
                  '4. After confirming two values, the calculator solves the remaining sides and angle.',
                  style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 16),
                Text(
                  'Try a different measurement',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19),
                ),
                SizedBox(height: 4),
                Text(
                  'After you get a result, tap the field you want to change. The other three fields turn orange. Tap the one whose measurement should stay the same. A lock icon marks that field.\n\n'
                  'Enter the new measurement and tap ✓. The calculator uses your new entry and the locked measurement to update the other two values.\n\n'
                  'For example, to try a 30° angle without changing a 12″ adjacent side, tap Angle, tap Adj to lock 12″, then enter 30° and tap ✓.',
                  style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 16),
                const Text(
                  'Memory Recall (MR):',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19),
                ),
                SizedBox(height: 4),
                const Text(
                  'The calculator automatically saves your last 5 solved triangles.\n'
                  '• Tap MR to cycle through your saved calculations (MR 1, MR 2, etc.).\n'
                  '• Tap C to clear the current measurements and start a new triangle.',
                  style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.4),
                ),
                SizedBox(height: 16),
                const Text(
                  'Visual Guide:',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 19),
                ),
                SizedBox(height: 4),
                const Text(
                  'The diagram updates live to show which part you are entering. The active selection is highlighted with a red glow.',
                  style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.4),
                ),
              ],
            ),
          ),
        ),
        actions: [HelpVideoActions(screen: 'Triangle + Shrink', onClose: () => Navigator.pop(context))],
      ),
    );
  }

  void _calculateTriangle() {
    if (_inputHistory.length >= 2) {
      final keysToKeep = _inputHistory.toSet();
      final keysToRemove = _triValues.keys.where((k) => !keysToKeep.contains(k)).toList();
      for (final key in keysToRemove) {
        _triValues.remove(key);
        switch (key) {
          case TriangleField.adj: _adjForDiagram = null; break;
          case TriangleField.opp: _oppForDiagram = null; break;
          case TriangleField.hyp: _hypForDiagram = null; break;
          case TriangleField.angle: _angleForDiagram = null; break;
        }
      }
    }

    if (_triValues.length < 2) {
      setState(() {
        _triDisplay = 'Enter at least two values';
      });
      return;
    }

    double? opp = _triValues[TriangleField.opp];
    double? adj = _triValues[TriangleField.adj];
    double? hyp = _triValues[TriangleField.hyp];
    double? angle = _triValues[TriangleField.angle];

    String? error;
    if (angle != null && angle >= 90) {
      error = "Angle must be < 90°";
    } else if ((opp != null && opp <= 0) ||
        (adj != null && adj <= 0) ||
        (hyp != null && hyp <= 0) ||
        (angle != null && angle <= 0)) {
      error = "Values must be positive";
    } else if (opp != null && hyp != null && hyp <= opp) {
      error = "HYP must be > OPP";
    } else if (adj != null && hyp != null && hyp <= adj) {
      error = "HYP must be > ADJ";
    }

    if (error != null) {
      final errorMessage = error;
      setState(() {
        _triDisplay = errorMessage;
        _isShowingAnswer = true;
        _isCheckmarkGreen = false;
        _triAngleStr = '';
        _triOppStr = '';
        _triAdjStr = '';
        _triHypStr = '';
        _triShrinkStr = null;
      });
      return;
    }

    try {
      if (opp != null && adj != null) {
        hyp ??= math.sqrt(opp * opp + adj * adj);
      } else if (opp != null && hyp != null) {
        adj ??= math.sqrt(hyp * hyp - opp * opp);
      } else if (adj != null && hyp != null) {
        opp ??= math.sqrt(hyp * hyp - adj * adj);
      }

      if (angle != null) {
        final rad = angle * (math.pi / 180.0);
        if (hyp != null) {
          opp ??= hyp * math.sin(rad);
          adj ??= hyp * math.cos(rad);
        } else if (opp != null) {
          hyp ??= opp / math.sin(rad);
          adj ??= opp / math.tan(rad);
        } else if (adj != null) {
          hyp ??= adj / math.cos(rad);
          opp ??= adj * math.tan(rad);
        }
      } else {
        if (opp != null && adj != null) {
          angle = math.atan(opp / adj) * (180.0 / math.pi);
        } else if (opp != null && hyp != null) {
          angle = math.asin(opp / hyp) * (180.0 / math.pi);
        } else if (adj != null && hyp != null) {
          angle = math.acos(adj / hyp) * (180.0 / math.pi);
        }
      }
    } catch (e) {
      setState(() {
        _triDisplay = "Calculation error";
        _isShowingAnswer = true;
        _isCheckmarkGreen = false;
        _triAngleStr = '';
        _triOppStr = '';
        _triAdjStr = '';
        _triHypStr = '';
        _triShrinkStr = null;
      });
      return;
    }

    if (opp != null) _triValues[TriangleField.opp] = opp;
    if (adj != null) _triValues[TriangleField.adj] = adj;
    if (hyp != null) _triValues[TriangleField.hyp] = hyp;
    if (angle != null) _triValues[TriangleField.angle] = angle;

    String? shrinkStr;
    if (angle != null && opp != null) {
      final shrink = opp * math.tan(angle * (math.pi / 180.0) / 2.0);
      shrinkStr = 'Shrink = ${_formatTriangleResultValue(shrink)}';
    }

    _referenceHypotenuse ??= hyp;
    final historyItem = _TriangleHistoryItem(
      values: Map.from(_triValues),
      inputs: List.of(_inputHistory),
      referenceHypotenuse: _referenceHypotenuse,
      triAngleStr: angle != null ? 'ANG = ${_formatAngleValue(angle)}' : '',
      triOppStr: opp != null ? 'OPP = ${_formatTriangleResultValue(opp)}' : '',
      triAdjStr: adj != null ? 'ADJ = ${_formatTriangleResultValue(adj)}' : '',
      triHypStr: hyp != null ? 'HYP = ${_formatTriangleResultValue(hyp)}' : '',
      triShrinkStr: shrinkStr,
      adjDiagram: adj != null ? _formatTriangleResultValue(adj) : null,
      oppDiagram: opp != null ? _formatTriangleResultValue(opp) : null,
      hypDiagram: hyp != null ? _formatTriangleResultValue(hyp) : null,
      angleDiagram: angle != null ? _formatAngleValue(angle) : null,
    );

    setState(() {
      _triAngleStr = historyItem.triAngleStr;
      _triOppStr = historyItem.triOppStr;
      _triAdjStr = historyItem.triAdjStr;
      _triHypStr = historyItem.triHypStr;

      _angleForDiagram = historyItem.angleDiagram;
      _oppForDiagram = historyItem.oppDiagram;
      _adjForDiagram = historyItem.adjDiagram;
      _hypForDiagram = historyItem.hypDiagram;

      _triShrinkStr = shrinkStr;
      _triDisplay = '';
      _isShowingAnswer = true;
      _isEditingResult = false;
      _heldField = null;
      _isCheckmarkGreen = false;

      _calcHistory.insert(0, historyItem);
      if (_calcHistory.length > 5) {
        _calcHistory.removeLast();
      }
      _historyIndex = -1;
      _mrBadge = null;

      _triggerTriangleResultFlash();
    });
  }

  @override
  Widget build(BuildContext context) {
    final fromKick = widget.kickInput != null;
    final rise = _triValues[TriangleField.opp] ?? 0.0;
    final angle = _triValues[TriangleField.angle] ?? 0.0;
    final canApply = _isShowingAnswer && _triHypStr?.isNotEmpty == true &&
        rise.isFinite && rise > 0 && angle >= 0.05 && angle < 89.95;

    final bool isTriangleResult = _isShowingAnswer;
    final ratio = _triHypStr?.isNotEmpty == true
        ? _triValues[TriangleField.opp]! / _triValues[TriangleField.adj]!
        : null;
    final hypotenuse = _triValues[TriangleField.hyp];
    final reference = _referenceHypotenuse;
    // The first solve fills the same space as the input preview. Later edits
    // use that hypotenuse as the size reference within the available space.
    final drawingScale = ratio == null || hypotenuse == null || reference == null
        ? 1.0
        : math.min(1.0, (.5 + .5 / (1 + .25 * reference / hypotenuse)) / .9);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F1F1F),
        foregroundColor: Colors.white,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(fromKick ? (widget.forOffset ? 'Offset Triangle' : 'Kick Triangle') : 'Triangle Calculator'),
        ),
        centerTitle: true,
        leading: fromKick ? const BackButton() : IconButton(
          icon: const Icon(Icons.home),
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const MainMenuScreen()),
                  (route) => false,
            );
          },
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
                              Colors.white.withValues(alpha: 0.0),
                              Colors.white.withValues(alpha: 0.2 +
                                  (0.7 *
                                      (0.5 +
                                          0.5 *
                                              math.sin(_infoAnimCtrl.value *
                                                  2 *
                                                  math.pi)))),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 0.5, 1.0],
                          ).createShader(rect);
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.0),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.info_outline),
                onPressed: () {
                  setState(() => _hasViewedInfo = true);
                  _showHelpDialog();
                },
              ),
            ],
          ),
        ],
      ),
      body: tabletToolBody(context, SafeArea(
        child: LayoutBuilder(builder: (context, viewport) {
          const regularControlsHeight = 550.0;
          const regularSpacing = 22.0;
          const compactControlsHeight = 458.0;
          const compactSpacing = 20.0;
          // Keep the taller layout when the full controls leave room for a
          // 200-point diagram. Otherwise keep a stable diagram and slim display.
          final regularDiagramHeight =
              viewport.maxHeight - regularControlsHeight - regularSpacing;
          final compactLayout = regularDiagramHeight < 200.0;
          final diagramHeight = (compactLayout
                  ? viewport.maxHeight - compactControlsHeight - compactSpacing
                  : regularDiagramHeight)
              .clamp(145.0, compactLayout ? 320.0 : 240.0)
              .toDouble();
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TriangleDiagram(
                  height: diagramHeight,
                  selectedField: _selectedField,
                  adjValue: _adjForDiagram,
                  oppValue: _oppForDiagram,
                  hypValue: _hypForDiagram,
                  angleValue: _angleForDiagram,
                  riseOverRun: ratio,
                  fitSideLabelsInside: compactLayout,
                  drawingScale: drawingScale,
                  onFieldTap: _onTriangleFieldSelect,
                ),

                const SizedBox(height: 8),

              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0x88FF3B30),
                    width: 2,
                  ),
                ),
                clipBehavior: Clip.hardEdge,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 6),
                    _TriangleTopBar(
                      onFieldSelected: _onTriangleFieldSelect,
                      selectedField: _selectedField,
                      heldField: _heldField,
                      choosingHeldField: _isEditingResult && _heldField == null,
                    ),
                    const SizedBox(height: 6),
                    if (!isTriangleResult) ...[
                      RulerPad(key: _padKey, onKey: _handleKeyPress),
                      const SizedBox(height: 6),
                      _OperatorBar(
                        onKey: _handleKeyPress,
                        onClear: _clearTriangleState,
                        isCheckmarkGreen: _isCheckmarkGreen,
                      ),
                      const SizedBox(height: 6),
                    ],
                    _BottomDisplayBar(
                      value: _triDisplay,
                      compactPrompt: compactLayout || isTriangleResult,
                      editStatus: _isEditingResult
                          ? (_heldField == null
                              ? 'Edit mode'
                              : 'Edit mode · ${_heldField!.name.toUpperCase()} locked')
                          : null,
                      isTriangleResult: isTriangleResult,
                      triAngle: _triAngleStr,
                      triOpp: _triOppStr,
                      triAdj: _triAdjStr,
                      triHyp: _triHypStr,
                      triShrink: _triShrinkStr,
                      mrBadge: _mrBadge,
                      flashResult: _flashTriangleResult,
                    ),
                    if (isTriangleResult) ...[
                      const SizedBox(height: 6),
                      _OperatorBar(
                        onKey: _handleKeyPress,
                        onClear: _clearTriangleState,
                        resultsOnly: true,
                      ),
                      const SizedBox(height: 6),
                      _BottomDisplayBar(
                        value: fromKick
                            ? 'Adj = run · Opp = ${widget.forOffset ? 'offset' : 'kick'} height · Hyp = distance between bends'
                            : 'Tap a field to edit',
                        compactPrompt: true,
                        showKickTips: fromKick,
                        offsetTips: widget.forOffset,
                      ),
                      if (fromKick) ...[
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: SizedBox(
                            width: double.infinity,
                            child: _OperatorBar._opBtn(
                              child: Text(
                                widget.forOffset ? 'Apply to Offset' : 'Apply to Kick 90',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              isConfirm: canApply,
                              onTap: canApply
                                  ? () => Navigator.pop<KickTriangleInput>(
                                        context,
                                        (rise: rise, angle: angle),
                                      )
                                  : null,
                            ),
                          ),
                        ),
                      ],

                    ],
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ],
          ),
        );
        }),
      ), maxHeight: 820),
    );
  }
}

class _TriangleTopBar extends StatelessWidget {
  const _TriangleTopBar({super.key, this.onFieldSelected, this.selectedField,
    this.heldField, this.choosingHeldField = false});

  final ValueChanged<TriangleField>? onFieldSelected;
  final TriangleField? selectedField;
  final TriangleField? heldField;
  final bool choosingHeldField;

  Widget _buildButton(String label, TriangleField field) {
    final held = heldField == field;
    final active = selectedField == field;
    final lockOption = choosingHeldField && !active;
    const style = TextStyle(
        color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700);
    return Expanded(
      child: Container(
        key: ValueKey('triangle-field-${field.name}'),
        height: 44,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: active
                ? [const Color(0xFFE24E47), const Color(0xFFD43D37)]
                : held
                    ? [const Color(0xFF74531B), const Color(0xFF4D3410)]
                    : lockOption
                        ? [const Color(0xFF7D3809), const Color(0xFF5A2607)]
                        : [const Color(0xFF4E4E52), const Color(0xFF2C2C30)],
          ),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
              color: held ? Colors.amberAccent
                  : lockOption ? Colors.orangeAccent : const Color(0xFF9E9E9E),
              width: 1.1),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => onFieldSelected?.call(field),
            borderRadius: BorderRadius.circular(6),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (held) ...[
                      const Icon(Icons.lock_outline, size: 14, color: Colors.amberAccent,
                          semanticLabel: 'Fixed'),
                      const SizedBox(width: 4),
                    ],
                    Text(label, style: style),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const double kOuterPad = 6;
    const double kInnerPad = 6;
    const double kGridSpacing = 6;
    const double kRadius = 6;

    final buttons = [
      _buildButton('Angle', TriangleField.angle),
      _buildButton('Opp', TriangleField.opp),
      _buildButton('Adj', TriangleField.adj),
      _buildButton('Hyp', TriangleField.hyp),
    ];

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
            for (int i = 0; i < buttons.length; i++) ...[
              buttons[i],
              if (i < buttons.length - 1) const SizedBox(width: kGridSpacing),
            ]
          ],
        ),
      ),
    );
  }
}

class _OperatorBar extends StatelessWidget {
  const _OperatorBar({
    this.onKey,
    this.onClear,
    this.isCheckmarkGreen = false,
    this.resultsOnly = false,
  });

  final ValueChanged<String>? onKey;
  final VoidCallback? onClear;
  final bool isCheckmarkGreen;
  final bool resultsOnly;

  static Widget _opBtn({
    required Widget child,
    VoidCallback? onTap,
    bool isConfirm = false,
  }) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isConfirm
              ? [const Color(0xFF3DDC84), const Color(0xFF1E8E5A)]
              : [const Color(0xFF4E4E52), const Color(0xFF2C2C30)],
        ),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF9E9E9E), width: 1.1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Center(child: child),
        ),
      ),
    );
  }

  Widget _emptyBtn() {
    return _opBtn(child: const SizedBox.shrink());
  }

  @override
  Widget build(BuildContext context) {
    const kOuterPad = 6.0;
    const kInnerPad = 6.0;
    const kGridSpacing = 6.0;
    const kRadius = 6.0;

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

    if (resultsOnly) {
      const labelStyle = TextStyle(
          color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: kOuterPad),
        child: Row(
          children: [
            Expanded(
              child: _opBtn(
                child: const Text('Memory Recall', style: labelStyle),
                onTap: () => onKey?.call('MR'),
              ),
            ),
            const SizedBox(width: kGridSpacing),
            Expanded(
              child: _opBtn(
                child: const Text('Clear', style: labelStyle),
                onTap: onClear,
              ),
            ),
          ],
        ),
      );
    }

    const textStyle =
        TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700);

    final left = [
      _opBtn(
        child: const Text('✓', style: textStyle),
        isConfirm: isCheckmarkGreen,
        onTap: () => onKey?.call('✓'),
      ),
      _opBtn(
        child: const Text('MR', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
        onTap: () => onKey?.call('MR'),
      ),
      _emptyBtn(),
    ];
    final right = [
      _emptyBtn(),
      _opBtn(
        child: const Text('C', style: textStyle),
        onTap: () => onClear?.call(),
      ),
      _opBtn(
        child: const Icon(Icons.backspace, size: 20, color: Colors.white),
        onTap: () => onKey?.call('←'),
      ),
    ];

    return LayoutBuilder(builder: (context, c) {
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
    });
  }
}

class _BottomDisplayBar extends StatelessWidget {
  const _BottomDisplayBar({
    this.value,
    this.editStatus,
    this.isTriangleResult = false,
    this.triAngle,
    this.triOpp,
    this.triAdj,
    this.triHyp,
    this.triShrink,
    this.mrBadge,
    this.flashResult = false,
    this.compactPrompt = false,
    this.showKickTips = false,
    this.offsetTips = false,
  });

  final String? editStatus;

  final String? value;
  final bool isTriangleResult;
  final String? triAngle;
  final String? triOpp;
  final String? triAdj;
  final String? triHyp;
  final String? triShrink;
  final String? mrBadge;
  final bool flashResult;
  final bool compactPrompt;
  final bool showKickTips;
  final bool offsetTips;

  BoxDecoration _resultTileDecoration() {
    final hasBadge = mrBadge?.isNotEmpty == true;
    return BoxDecoration(
      color: flashResult
          ? const Color(0xFF3DDC84)
          : (hasBadge ? const Color(0xFF1A1A1A) : const Color(0xFF1E8E5A)),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(
        color: hasBadge ? const Color(0xFF3DDC84) : const Color(0xFF444444),
        width: hasBadge ? 1.8 : 1.2,
      ),
    );
  }

  Widget _buildTriangleResult(BuildContext context) {
    Widget buildResultRow(String text) {
      if (text.isEmpty) return const SizedBox(height: 24);

      final parts = text.split('=');
      final label = parts.length > 1 ? parts[0].trim() : '';
      final valueText = parts.length > 1 ? parts[1].trim() : text;

      return SizedBox(
        height: 24,
        child: Row(
          children: [
            SizedBox(
              width: 45,
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Text('=',
                style: TextStyle(color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                valueText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      );
    }

    Widget buildResultColumn(String? top, String? bottom) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          buildResultRow(top ?? ''),
          const SizedBox(height: 4),
          buildResultRow(bottom ?? ''),
        ],
      );
    }

    final decoration = _resultTileDecoration();
    return Row(
      children: [
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            height: 62,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: decoration,
            child: buildResultColumn(triAngle, triOpp),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            height: 62,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: decoration,
            child: buildResultColumn(triAdj, triHyp),
          ),
        ),
      ],
    );
  }

  Widget _buildShrinkResult() {
    final hasShrink = triShrink != null && triShrink!.isNotEmpty;
    final hasBadge = mrBadge != null && mrBadge!.isNotEmpty;
    if (!hasShrink && !hasBadge) return const SizedBox.shrink();

    String displayText = '';
    if (hasBadge && hasShrink) {
      displayText = '$mrBadge  |  $triShrink';
    } else if (hasBadge) {
      displayText = mrBadge!;
    } else {
      displayText = triShrink!;
    }

    return AnimatedContainer(
      duration: compactPrompt ? const Duration(milliseconds: 400) : Duration.zero,
      height: 38,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: compactPrompt && hasShrink
          ? _resultTileDecoration()
          : BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: hasBadge ? const Color(0xFF3DDC84) : const Color(0xFF9E9E9E),
                width: 1.5,
              ),
            ),
      child: Center(
        child: Text(
          displayText,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    Widget child;
    final bool hasTriangleData = (triAngle?.isNotEmpty == true) ||
        (triOpp?.isNotEmpty == true);

    if (!compactPrompt && editStatus != null) {
      final status = editStatus!;
      child = SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(status, style: const TextStyle(
                color: Colors.amberAccent, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(value ?? '', textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 15)),
          ]),
        ),
      );
    } else if (isTriangleResult && hasTriangleData) {
      child = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTriangleResult(context),
          _buildShrinkResult(),
        ],
      );
    } else if (showKickTips) {
      child = ExpansionTile(
        dense: true,
        tilePadding: const EdgeInsets.symmetric(horizontal: 8),
        childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        textColor: Colors.white,
        collapsedTextColor: Colors.white,
        iconColor: Colors.white,
        collapsedIconColor: Colors.white,
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(value ?? '', style: const TextStyle(fontSize: 13)),
        children: [
          Text(
            'Tap Adj, then Opp to lock the ${offsetTips ? 'offset' : 'kick'} height. Enter the run you have '
            'and tap ✓. A shorter run makes the ${offsetTips ? 'offset' : 'kick'} steeper; a longer run '
            'makes it shallower.',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      );
    } else {
      child = Container(
        height: compactPrompt ? 28 : 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: compactPrompt ? Alignment.center : Alignment.centerRight,
        child: Text(
          value ?? '​',
          maxLines: 1,
          overflow: TextOverflow.fade,
          softWrap: false,
          style: TextStyle(
            color: Colors.white,
            fontSize: compactPrompt ? 14.5 : 19,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFF9E9E9E), width: 1.5),
          ),
          child: child,
        ),
      ),
    );
  }
}

class RulerPad extends StatefulWidget {
  const RulerPad({super.key, this.onKey});

  final ValueChanged<String>? onKey;

  @override
  State<RulerPad> createState() => _RulerPadState();
}

class _RulerPadState extends State<RulerPad> {
  List<String> _selectedKeys = [];

  void clearSelection() {
    setState(() {
      _selectedKeys = [];
    });
  }

  void setSelection(List<String> keys) {
    setState(() {
      _selectedKeys = List.from(keys);
    });
  }

  static const double kOuterPad = 6;
  static const double kInnerPad = 6;
  static const double kGridSpacing = 6;
  static const double kRadius = 6;
  static const List<String> _fractions = <String>[
    '1/16', '1/8', '3/16',
    '1/4', '5/16', '3/8',
    '7/16', '1/2', '9/16',
    '5/8', '11/16', '3/4',
    '13/16', '7/8', '15/16'
  ];

  Widget _textBtn(String label,
      {bool active = false, double font = 15, VoidCallback? onTap}) {
    return Container(
      height: 44,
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
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(kRadius),
          child: Center(
            child: Text(
              label,
              style: TextStyle(color: Colors.white,
                  fontSize: font,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }

  Widget _gridBox(
      {required double width, required List<Widget> children, int rows = 5}) {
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
              Row(children: [
                Expanded(child: children[r * 3 + 0]),
                const SizedBox(width: kGridSpacing),
                Expanded(child: children[r * 3 + 1]),
                const SizedBox(width: kGridSpacing),
                Expanded(child: children[r * 3 + 2]),
              ]),
              if (r != rows - 1) const SizedBox(height: kGridSpacing),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final totalW = c.maxWidth;
        final contentW = (totalW - (kOuterPad * 2));
        const double centerGutter = kGridSpacing;
        final halfLimit = (contentW - centerGutter) / 2;
        final gridW = halfLimit;

        final numPad = <Widget>[
          for (int i = 1; i <= 9; i++)
            _textBtn(
              i.toString(),
              active: _selectedKeys.contains(i.toString()),
              onTap: () => widget.onKey?.call(i.toString()),
            ),
          for (final row in bendAngleKeyRows)
            for (final key in row)
              _textBtn(
                switch (key) {
                  '0' => '0',
                  '22.5' => '22 ½°',
                  _ => '$key°',
                },
                font: key == '22.5' ? 14 : 15,
                active: _selectedKeys.contains(key == '22.5' ? '22 ½' : key),
                onTap: () => widget.onKey?.call(key == '22.5' ? '22 ½' : key),
              ),

        ];

        final fracPad = <Widget>[
          for (final f in _fractions)
            _textBtn(
              f,
              active: _selectedKeys.contains(f),
              font: 12,
              onTap: () => widget.onKey?.call(f),
            ),
        ];

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: kOuterPad),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _gridBox(width: gridW, children: numPad, rows: 5),
              const SizedBox(width: centerGutter),
              _gridBox(width: gridW, children: fracPad, rows: 5),
            ],
          ),
        );
      },
    );
  }
}
