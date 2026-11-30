import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'package:pipe_and_wire_clean/power_formulas.dart';
import 'package:pipe_and_wire_clean/code_screen.dart';
import 'package:pipe_and_wire_clean/keypad_volt_drop.dart' show VoltDropKeypad;
import 'job_board_info_bar.dart';
import 'code_sections/motor_calculations_code_screen.dart';
import 'ohms_workbench.dart';
import 'power_console_panel.dart';
import 'main_menu_screen.dart';
import 'power_work_sheet.dart';

void main() {
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
      ),
      home: const PowerEquationsSolver(),
    ),
  );
}

// --- STYLE CONSTANTS ---
const kRed = Color(0xFFE53935);
const kBlack = Colors.black;
const kLight = Colors.white;
const kSilver = Color(0xFF9E9E9E);

class PowerEquationsSolver extends StatefulWidget {
  final String initialGoal;
  const PowerEquationsSolver({super.key, this.initialGoal = "Ohm's Law"});

  @override
  State<PowerEquationsSolver> createState() => _PowerEquationsSolverState();
}

class _PowerEquationsSolverState extends State<PowerEquationsSolver>
    with TickerProviderStateMixin {
  // --- STATE ---
  bool _isTopActive = true;
  bool _hasViewedInfo = false;
  bool _dialSyncQueued = false;
  String _ohmsTips =
      'Choose the load phase, enter two Known values, and watch the green Calculated values update. Show Work explains the math.';

  // --- GOALS ---
  final List<String> _goals = [
    "Ohm's Law",
    "HP",
    "Motor",
    "kVA",
    "Amps",
    "Volts",
    "Watts",
    "Ohms",
    "VARs"
  ];
  String _selectedGoal = "Amps";

  final List<String> _bottomGoals = ["Z", "X", "S", "R", "L", "C", "f", "Φ"];
  String _selectedBottomGoal = "Z";

  static const _supportedTopGoals = {
    "Ohm's Law",
    'Amps',
    'Volts',
    'Watts',
    'HP',
    'Motor',
    'Ohms',
    'kVA'
  };
  static const _supportedBottomGoals = {'Z', 'X', 'L', 'C', 'f'};
  String? get _unavailableGoal {
    final goal = _isTopActive ? _selectedGoal : _selectedBottomGoal;
    final supported = _isTopActive ? _supportedTopGoals : _supportedBottomGoals;
    return supported.contains(goal) ? null : goal;
  }

  // --- PATHS ---
  String _ampsPath = "Watts";

  // --- INPUTS ---
  double _volts = 120;
  double _amps = 20;
  double _watts = 1500;
  double _hp = 1.0;
  double _pf = 1.0;
  double _efficiency = 0.85;
  bool _isThreePhase = false;
  bool _highSF = false; // Confirm the marked service factor before using 125%.
  bool _lowTemperatureRise = false;
  String _smallMotorSetup = 'Check setup';
  bool get _separateOverload =>
      _hp > 1 || _smallMotorSetup == 'Separate device';
  double? _nameplateFLA;
  final Set<double> _customNameplateValues = {};
  String _protectionType = "Inverse Time Breaker";
  String _motorDesign = "Other";
  String _motorType = "Squirrel Cage";

  // AC Inputs
  double _resistance = 10.0;
  double _reactance = 5.0;
  double _frequency = 60.0;
  double _inductance = 0.05;
  double _capacitance = 0.0001;

  // --- SCROLL CONTROLLERS ---
  late FixedExtentScrollController _voltScroll =
      FixedExtentScrollController(initialItem: 0);
  String _voltageDialKey = '120,208,240,277,480';
  late final FixedExtentScrollController _nameplateScroll =
      FixedExtentScrollController();
  String _hpDialKey = '';
  late FixedExtentScrollController _hpScroll =
      FixedExtentScrollController(initialItem: 2);
  late final FixedExtentScrollController _pfScroll =
      FixedExtentScrollController(initialItem: 9);
  late final FixedExtentScrollController _effScroll =
      FixedExtentScrollController(initialItem: 7);
  late final FixedExtentScrollController _resScroll =
      FixedExtentScrollController(initialItem: 9);
  late final FixedExtentScrollController _freqScroll =
      FixedExtentScrollController(initialItem: 1);

  late final PageController _goalPageController;

  late AnimationController _pulseController;
  late AnimationController _infoGlowController;
  late AnimationController _tipsIntroController;

  @override
  void initState() {
    super.initState();
    _selectedGoal =
        _goals.contains(widget.initialGoal) ? widget.initialGoal : "Ohm's Law";
    _goalPageController =
        PageController(initialPage: _goals.indexOf(_selectedGoal) ~/ 4);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _infoGlowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _tipsIntroController = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 6),
        animationBehavior: AnimationBehavior.preserve)
      ..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _tipsIntroController.value = 1;
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _infoGlowController.dispose();
    _tipsIntroController.dispose();
    _voltScroll.dispose();
    _nameplateScroll.dispose();
    _hpScroll.dispose();
    _pfScroll.dispose();
    _effScroll.dispose();
    _resScroll.dispose();
    _freqScroll.dispose();
    _goalPageController.dispose();
    super.dispose();
  }

  // --- MATH ENGINE ---
  Map<String, String> _solve() {
    if (_unavailableGoal != null) {
      return {
        'label': 'COMING SOON',
        'error':
            '$_unavailableGoal is not implemented yet. Choose another calculation.',
      };
    }
    double res = 0;

    // 1. Resolve Active Hub (Top or Bottom)
    if (_isTopActive) {
      if (_selectedGoal == "Amps") {
        if (_ampsPath == "Watts") {
          res = PowerFormulas.solveAmps(
            volts: _volts,
            watts: _watts,
            pf: _pf,
            isThreePhase: _isThreePhase,
          );
          return {
            "value": "${res.toStringAsFixed(1)} Amps",
            "label": "LOAD CURRENT"
          };
        } else {
          res = PowerFormulas.solveMotorAmps(
            hp: _hp,
            volts: _volts,
            efficiency: _efficiency,
            pf: _pf,
            isThreePhase: _isThreePhase,
          );
          return {
            "value": "${res.toStringAsFixed(1)} Amps",
            "label": "ESTIMATED MOTOR AMPS"
          };
        }
      } else if (_selectedGoal == "Volts") {
        res = PowerFormulas.solveVolts(
          watts: _watts,
          amps: _amps,
          pf: _pf,
          isThreePhase: _isThreePhase,
        );
        return {
          "value": "${res.toStringAsFixed(1)} Volts",
          "label": _isThreePhase ? 'SOURCE VOLTAGE (L-L)' : 'SOURCE VOLTAGE'
        };
      } else if (_selectedGoal == "Watts") {
        res = PowerFormulas.solveWatts(
          volts: _volts,
          amps: _amps,
          pf: _pf,
          isThreePhase: _isThreePhase,
        );
        return {
          "value": "${res.toStringAsFixed(0)} Watts",
          "label": "TOTAL POWER"
        };
      } else if (_selectedGoal == "HP") {
        res = PowerFormulas.solveHP(
          volts: _volts,
          amps: _amps,
          efficiency: _efficiency,
          pf: _pf,
          isThreePhase: _isThreePhase,
        );
        return {
          "value": "${res.toStringAsFixed(1)} HP",
          "label": "MECHANICAL POWER"
        };
      } else if (_selectedGoal == "Ohms") {
        res = PowerFormulas.solveOhms(volts: _volts, amps: _amps);
        return {"value": "${res.toStringAsFixed(2)} Ω", "label": "RESISTANCE"};
      } else if (_selectedGoal == "kVA") {
        res = PowerFormulas.solveKVA(
            volts: _volts, amps: _amps, isThreePhase: _isThreePhase);
        return {
          "value": "${res.toStringAsFixed(2)} kVA",
          "label": "APPARENT POWER"
        };
      } else if (_selectedGoal == "Motor") {
        try {
          final motorResults = PowerFormulas.solveFullMotorCircuit(
            hp: _hp,
            volts: _volts,
            isThreePhase: _isThreePhase,
            highServiceFactor: _highSF,
            lowTemperatureRise: _lowTemperatureRise,
            nameplateFLA: _nameplateFLA,
            smallMotorSeparateOverload: _smallMotorSetup == 'Separate device',
            protectionType: _protectionType,
            motorDesign: _motorDesign,
            motorType: _motorType,
          );

          final breakerRef =
              '${(motorResults["protectionMultiplier"]! * 100).round()}% max';

          return {
            "flc": "${motorResults["flc"]!.toStringAsFixed(1)}A",
            "wire": "${motorResults["conductor"]!.toStringAsFixed(1)}A",
            "overload": motorResults["overload"] == null
                ? (!_separateOverload ? _smallMotorSetup : 'Enter FLA')
                : "${motorResults["overload"]!.toStringAsFixed(2)}A",
            "overloadRef": !_separateOverload
                ? 'Check motor marking / protection method'
                : '${(motorResults["overloadMultiplier"]! * 100).round()}% nameplate max',
            "breaker": _protectionType == "Instantaneous Trip"
                ? "${motorResults["breaker"]!.toStringAsFixed(1)}A"
                : "${motorResults["breaker"]!.toInt()}A",
            "breakerLabel": _protectionType,
            "breakerRef": breakerRef,
            "disconnect": "${motorResults["disconnect"]!.toStringAsFixed(1)}A",
            "label": "MOTOR CIRCUIT PREVIEW"
          };
        } on ArgumentError catch (error) {
          return {
            'label': 'CHECK MOTOR SELECTION',
            'error': '${error.message}'
          };
        }
      }
    } else {
      // 2. Resolve Bottom Goal (AC Circuit Puzzle)
      try {
        if (_selectedBottomGoal == "Z") {
          res = PowerFormulas.solveImpedance(_resistance, _reactance);
          return {
            "value": "${res.toStringAsFixed(2)} Ω",
            "label": "IMPEDANCE (Z)"
          };
        } else if (_selectedBottomGoal == "X") {
          res = PowerFormulas.solveInductiveReactance(_frequency, _inductance);
          return {
            "value": "${res.toStringAsFixed(2)} Ω",
            "label": "INDUCTIVE REACTANCE (XL)"
          };
        } else if (_selectedBottomGoal == "L") {
          res = PowerFormulas.solveInductance(_reactance, _frequency);
          return {
            "value": "${res.toStringAsFixed(4)} H",
            "label": "INDUCTANCE (L)"
          };
        } else if (_selectedBottomGoal == "C") {
          res = PowerFormulas.solveCapacitance(_frequency, _reactance);
          return {
            "value": "${(res * 1000000).toStringAsFixed(1)} µF",
            "label": "CAPACITANCE (C)"
          };
        } else if (_selectedBottomGoal == "f") {
          res = PowerFormulas.solveFrequencyFromInductiveReactance(
              _reactance, _inductance);
          return {
            "value": "${res.toStringAsFixed(1)} Hz",
            "label": "FREQUENCY FROM XL / L"
          };
        }
      } on ArgumentError catch (error) {
        return {'label': 'CHECK AC INPUTS', 'error': '${error.message}'};
      }
    }

    return {
      'label': 'CALCULATION UNAVAILABLE',
      'error': 'Choose a supported calculation.'
    };
  }

  @override
  Widget build(BuildContext context) {
    _prepareVoltageDial();
    _queueDialSync();
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F1F1F),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.home, color: Colors.white),
          onPressed: () {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const MainMenuScreen()),
              (route) => false,
            );
          },
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(_isTopActive ? 'Power Hub' : 'Power Hub · AC Lab',
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        centerTitle: true,
        actions: [
          _buildInfoButton(),
          _buildNecButton(),
        ],
      ),
      body: SafeArea(
          top: false,
          minimum: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Column(
            children: [
              _buildGoalSelector(),
              Expanded(
                child: IndexedStack(
                    index: _isTopActive && _selectedGoal == "Ohm's Law" ? 0 : 1,
                    children: [
                      OhmsWorkbench(onTipsChanged: (tips) {
                        if (mounted && tips != _ohmsTips)
                          setState(() => _ohmsTips = tips);
                      }),
                      _isTopActive && _selectedGoal == "Ohm's Law"
                          ? const SizedBox.shrink()
                          : _isTopActive && _selectedGoal == 'Motor'
                              ? _buildMotorWorkbench()
                              : !_isTopActive
                                  ? _buildAcWorkbench()
                                  : SingleChildScrollView(
                                      key: const ValueKey(
                                          'power-workbench-scroll'),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 16),
                                      child: Column(children: [
                                        if (_unavailableGoal == null)
                                          _isTopActive
                                              ? _buildPuzzleGrid()
                                              : _buildBottomPuzzleGrid(),
                                        _buildResultsArea(),
                                      ])),
                    ]),
              ),
              ConstrainedBox(
                  constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .30),
                  child: SingleChildScrollView(
                      child: AnimatedBuilder(
                    animation: _tipsIntroController,
                    builder: (context, _) => JobBoardInfoBar(
                        text: _tips,
                        horizontalMargin: 0,
                        borderColor: Color.lerp(
                            kSilver,
                            const Color(0xFFE57373),
                            (1 -
                                    math.cos(_tipsIntroController.value *
                                        4 *
                                        math.pi)) /
                                2)!),
                  ))),
            ],
          )),
    );
  }

  Widget _buildGoalSelector() =>
      Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
            color: const Color(0xFF111111),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            child: Row(children: [
              for (final goal in ["Ohm's Law", 'Motor', 'AC Lab'])
                Expanded(
                    child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Tooltip(
                      message: goal == 'AC Lab' ? 'Open AC Lab' : 'Open $goal',
                      child: _StyledButton(
                          label: goal,
                          height: 54,
                          isActive: goal == 'AC Lab'
                              ? !_isTopActive
                              : _isTopActive && _selectedGoal == goal,
                          onPressed: () {
                            if (goal == 'AC Lab') {
                              setState(() => _isTopActive = false);
                            } else {
                              setState(() {
                                _isTopActive = true;
                                _selectedGoal = goal;
                              });
                            }
                          })),
                )),
            ])),
      ]);

  void _switchHub() {
    setState(() => _isTopActive = !_isTopActive);
    final goals = _isTopActive ? _goals : _bottomGoals;
    final selected = _isTopActive ? _selectedGoal : _selectedBottomGoal;
    _goalPageController.jumpToPage(goals.indexOf(selected) ~/ 4);
  }

  void _queueDialSync() {
    if (_dialSyncQueued) return;
    _dialSyncQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dialSyncQueued = false;
      if (!mounted) return;
      void sync(FixedExtentScrollController controller, int index) {
        if (controller.hasClients &&
            index >= 0 &&
            controller.selectedItem != index) {
          controller.jumpToItem(index);
        }
      }

      sync(_voltScroll, _voltageChoices.indexOf(_volts.toInt()));
      sync(_nameplateScroll, _nameplateChoices.indexOf(_nameplateFLA));
      sync(_hpScroll, _hpChoices.indexOf(_hp));
      sync(_pfScroll, (_pf * 10).round() - 1);
      sync(_effScroll, ((_efficiency * 100 - 50) / 5).round());
      sync(_resScroll, (_resistance / 2).round() - 1);
      sync(_freqScroll, _frequencyChoices.indexOf(_frequency));
    });
  }

  // These are common load-voltage presets, not a list of every possible supply.
  List<double> get _frequencyChoices =>
      ({50.0, 60.0, 400.0, _frequency}.toList()..sort());
  bool get _motorActive => _isTopActive && _selectedGoal == 'Motor';
  List<double> get _hpChoices => [
        .5,
        .75,
        1,
        1.5,
        2,
        3,
        5,
        7.5,
        10,
        if (!_motorActive || _isThreePhase) ...[15, 20]
      ];
  List<int> get _voltageChoices => _isThreePhase
      ? [208, 240, 480]
      : _motorActive
          ? [120, 208, 240]
          : [120, 208, 240, 277, 480];

  void _motorSelectionNotice() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Motor table presets adjusted for this phase. Check HP, volts and motor type against your motor.')));
    });
  }

  void _prepareVoltageDial() {
    var adjusted = false;
    if (!_hpChoices.contains(_hp)) {
      _hp = 10;
      adjusted = true;
    }
    if (_motorActive && !_isThreePhase && _motorType != 'Squirrel Cage') {
      _motorType = 'Squirrel Cage';
      adjusted = true;
    }
    if (!_voltageChoices.contains(_volts.toInt())) {
      _volts = 208;
      adjusted = true;
    }
    if (adjusted && _motorActive) _motorSelectionNotice();
    final hpKey = _hpChoices.join(',');
    if (hpKey != _hpDialKey) {
      final oldHP = _hpScroll;
      _hpDialKey = hpKey;
      _hpScroll = FixedExtentScrollController(
          initialItem: _hpChoices.indexOf(_hp), keepScrollOffset: false);
      WidgetsBinding.instance.addPostFrameCallback((_) => oldHP.dispose());
    }
    final key = _voltageChoices.join(',');
    if (key == _voltageDialKey) return;
    final old = _voltScroll;
    _voltageDialKey = key;
    _voltScroll = FixedExtentScrollController(
        initialItem: _voltageChoices.indexOf(_volts.toInt()),
        keepScrollOffset: false);
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _toggleLoadPhase() {
    final oldVolts = _volts;
    setState(() {
      _isThreePhase = !_isThreePhase;
      if (!_voltageChoices.contains(_volts.toInt())) _volts = 208;
    });
    if (_volts != oldVolts && _selectedGoal != 'Volts') {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Three-phase uses line-to-line volts. Set to 208 V; choose the actual load voltage.')));
    }
  }

  List<double?> get _nameplateChoices {
    final values = {
      for (var i = 1; i <= 200; i++) i / 2,
      ..._customNameplateValues
    }.toList()
      ..sort();
    return [null, ...values];
  }

  String get _tips {
    if (_isTopActive && _selectedGoal == "Ohm's Law") {
      return _ohmsTips;
    }
    if (_unavailableGoal != null) {
      return 'This calculation is coming soon. Your inputs are kept. Choose another button, or swipe to the end for ${_isTopActive ? 'AC Lab' : 'Power'}.';
    }
    if (!_isTopActive) {
      return '1. Choose one of the five named tools. 2. Turn a dial or tap an input to enter its value. The result updates immediately from those two inputs. 3. Tap Show Work for the formula, units and your numbers. Use the top tabs to return to Ohm’s Law or Motor.';
    }
    if (_selectedGoal == 'Motor') {
      if (_hp <= 1) {
        return 'NEC table FLC sets wire and breaker/fuse checks. Tap Small motor setup: a separate overload uses nameplate amps; built-in protection follows the motor marking. Automatic-start or permanently installed motors need the applicable overload protection. Show Work explains your selected method.';
      }
      return 'HP, volts and load phase select NEC table FLC for wire, breaker/fuse and disconnect checks. Nameplate amps and markings set the separate overload limit. Wire ampacity is a minimum, not a wire gauge; protection is a limit, not a recommended size. Tap Show Work for the math or the top info button for device types.';
    }
    const phaseHelp =
        'Phase means the load: 208/240 V can be single- or three-phase. Three-phase volts are line-to-line.';
    const pfHelp =
        'PF = watts ÷ VA. At the same watts and volts, lower PF draws more amps. Use the equipment PF; 1.0 assumes unity.';
    if (_selectedGoal == 'Amps') {
      return 'Find current from watts or horsepower. ${_ampsPath == 'HP' ? 'HP is motor shaft output; efficiency accounts for motor losses.' : 'Enter electrical input watts, not an appliance output rating.'} $phaseHelp $pfHelp';
    }
    if (_selectedGoal == 'HP')
      return 'Estimate motor shaft horsepower from volts and amps. Efficiency is mechanical output ÷ electrical input; set the motor efficiency and PF. $phaseHelp $pfHelp';
    if (_selectedGoal == 'Watts' ||
        _selectedGoal == 'HP' ||
        _selectedGoal == 'Volts') return '$phaseHelp $pfHelp';
    return 'Find $_selectedGoal from the known inputs. Turn a dial or tap a bubble; the result updates below. Swipe the top row for more calculations and AC Lab.';
  }

  Widget _buildGoalPage(List<String> subGoals, bool isTop) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: subGoals.map((goal) {
          final toggle = goal == 'AC Lab' || goal == 'Power';
          final comingSoon = !toggle &&
              !(isTop ? _supportedTopGoals : _supportedBottomGoals)
                  .contains(goal);
          final bool isSelected = !toggle &&
              isTop == _isTopActive &&
              (isTop ? (_selectedGoal == goal) : (_selectedBottomGoal == goal));
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              child: Tooltip(
                  message: toggle
                      ? 'Switch to $goal'
                      : comingSoon
                          ? '$goal — Coming Soon'
                          : 'Solve for $goal',
                  child: _StyledButton(
                    label: goal,
                    comingSoon: comingSoon,
                    isActive: isSelected,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      if (toggle) {
                        _switchHub();
                        return;
                      }
                      setState(() {
                        _isTopActive = isTop;
                        if (isTop) {
                          _selectedGoal = goal;
                        } else {
                          _selectedBottomGoal = goal;
                        }
                      });
                    },
                  )),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInfoButton() {
    return Stack(
      alignment: Alignment.center,
      children: [
        if (!_hasViewedInfo)
          RotationTransition(
            turns: _infoGlowController,
            child: AnimatedBuilder(
              animation: _infoGlowController,
              builder: (context, child) {
                return ShaderMask(
                  shaderCallback: (rect) {
                    return SweepGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.0),
                        Colors.white.withValues(
                            alpha: 0.2 +
                                (0.7 *
                                    (0.5 +
                                        0.5 *
                                            math.sin(_infoGlowController.value *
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
          icon: const Icon(Icons.info_outline, color: Colors.white),
          onPressed: () {
            setState(() => _hasViewedInfo = true);
            _showHelpDialog();
          },
        ),
      ],
    );
  }

  Widget _buildNecButton() {
    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => _isTopActive && _selectedGoal == 'Motor'
                  ? const MotorCalculationsCodeScreen()
                  : CodeScreen(
                      initialCategory: _selectedGoal == "Ohm's Law"
                          ? CodeCategory.voltage
                          : CodeCategory.motors)),
        );
      },
      child: const Padding(
        padding: EdgeInsets.only(left: 8, right: 16),
        child: Center(
          child: Text("NEC",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w900)),
        ),
      ),
    );
  }

  void _showHelpDialog() {
    String title = "Power Hub Guide";
    String content = "Choose what to solve from the top row.\n\n"
        "• Flick the dials inside the bubbles to change values.\n"
        "• For Amps, use 'Solve via' to choose Watts or HP.\n"
        "• Tap Watts or Amps for the app keypad; confirm with the check mark.\n"
        "• PF relates real watts to VA. Efficiency accounts for motor losses in the HP calculations. Use equipment values.\n"
        "• Results update as you change an input.\n"
        "• Swipe to the end for AC Lab; its Power button brings you back.\n"
        "• Hide or show the short tips at the bottom.";

    if (!_isTopActive) {
      title = 'AC Lab Guide';
      content =
          'Choose what to find from the five named tools. Each uses two known values and updates the answer immediately. Turn a frequency dial or tap an input for exact entry. Show Work explains the formula and units.\n\n'
          'Z — impedance from resistance and net reactance, in ohms.\n'
          'XL — inductive reactance from frequency and inductance.\n'
          'L — inductance in henries from XL and frequency.\n'
          'C — capacitance in microfarads from XC and frequency.\n'
          'f — frequency in hertz from XL and L; not LC resonance.\n\n'
          'These tools use ideal sinusoidal AC relationships. Use the top tabs to return to Ohm’s Law or Motor.';
    } else if (_isTopActive && _selectedGoal == "Ohm's Law") {
      title = "Ohm's Law & AC Power";
      content =
          'CHOOSE THE LOAD\nChoose DC, AC single-phase or balanced AC three-phase. The bottom tips change with your mode, highlighted answer and Wye/Delta choice.\n\n'
          'ENTER TWO KNOWN VALUES\n'
          'Choose the green answer using a center quarter. It shows ? until you tap two other bubbles. Available inputs pulse red; selected inputs have solid red borders and Input 1 / Input 2 labels. Turn either wheel to update the answer.\n\n'
          'Tap a selected input to deselect it. With two inputs selected, tapping the third available bubble replaces Input 1; the other selected input stays. Values are retained when changing the pair. A new center choice starts a fresh selection. There are no input-pair dialogs.\n\n'
          'The pencil beside a selected input opens the app keypad only when an exact value is needed. Volts and watts display whole numbers; amps and ohms use short decimals where needed. Calculations keep full precision. The compact strip repeats the selected answer.\n\n'
          'HOW THE MODES CALCULATE\nDC: P = V × I and R = V ÷ I.\n'
          'AC single-phase: P = V × I × PF. AC ohms represent impedance magnitude, not resistance.\n'
          'Balanced three-phase: P = √3 × line-to-line V × line I × PF. √3 is about 1.732; watts are the total for all three phases. Enter RMS volts and amps.\n\n'
          'LOAD PHASE VERSUS SUPPLY\nChoose the phase of the LOAD, not just the building supply. A 277 V line-to-neutral load on a 480Y/277 V supply is single-phase. A 208 V load across two lines of a 208Y/120 V supply is also single-phase. A balanced load using all three lines uses three-phase mode: enter 208 V or 480 V line-to-line in those examples.\n\n'
          'A 120/240 V high-leg delta supply has 240 V between lines, 120 V from either end of the center-tapped winding to neutral, and about 208 V from the high leg to neutral. The high leg is not a 120 V connection. A balanced three-phase load on that supply uses 240 V here.\n\n'
          'WYE / DELTA LOAD CONNECTION\nFor three-phase impedance, choose the actual load connection. Wye: Z = V ÷ (√3 × I). Delta: Z = √3 × V ÷ I. This choice changes per-phase impedance, not the total-power formula.\n\n'
          'The Wye/Delta buttons describe the LOAD connection, not the supply transformer. This calculator does not lay out a high-leg panel or analyze mixed/unbalanced loads and neutral current.\n\n'
          'PF = watts ÷ VA. Use the equipment value; unity PF is not an assumption for every AC load. This screen covers sinusoidal AC magnitudes and balanced three-phase loads, not unbalanced or harmonic analysis.\n\n'
          'Show Work displays formulas and your numbers. Motor table FLC, overload, wire and breaker checks remain in Motor. HP retains efficiency. The top row opens the combined workbench, Motor and AC Lab. AC Lab lists all five supported tools by name. Earlier individual Power formulas are retained in the source for future use.';
    } else if (_isTopActive && _selectedGoal == "Motor") {
      title = "NEC Motor Math Guide";
      content =
          "For one continuous-duty, normal-speed/normal-torque induction motor.\n\n"
          "TWO DIFFERENT CURRENTS\n"
          "HP, voltage and phase select table full-load current (FLC) from 430.248 or 430.250. The actual motor nameplate current may differ. In this preview, changing nameplate amps changes only the separate overload result.\n\n"
          "WHAT THE READOUTS MEAN\n"
          "• Minimum wire ampacity = table FLC × 125%. Choose wire with enough allowable ampacity after temperature and installation adjustments; this is not a wire gauge.\n"
          "• Breaker/fuse limit protects against short circuits and ground faults. It can exceed wire ampacity to allow motor starting, with coordinated overload protection. It is not an automatic recommendation to install that size.\n"
          "• Disconnect minimum = table FLC × 115%. The switch also needs suitable horsepower and locked-rotor ratings.\n"
          "• Separate overload limit = nameplate amps × 125% when marked service factor is at least 1.15 or temperature rise is 40°C or less; otherwise × 115%. Follow the overload device instructions for its actual setting. At 1 HP or less, choose Small motor setup: this calculation supports a separate device for automatic-start or permanently installed motors under 430.32(B)(1) / (D)(1). Built-in protection follows its markings and instructions instead.\n\n"
          "PROTECTION CHOICES\n"
          "• Breaker: inverse-time circuit breaker; larger overcurrent trips sooner.\n"
          "• Time-delay fuse: dual-element fuse that tolerates a brief starting surge.\n"
          "• Non-delay fuse: non-time-delay fuse, previously labeled Fast fuse. It has no intentional starting delay.\n"
          "• Instant-trip breaker: magnetic short-circuit protection, not a fuse or a separate overload device. Use only with a listed combination motor controller.\n\n"
          "Table 430.52 supplies device-specific percentages; the next standard size is used only where permitted. Wound-rotor values differ. Design B efficient means energy-efficient or premium-efficiency, not every Design B motor.\n\n"
          "Tap Show Work for your current numbers. NEC opens the shared Code explanation. Unsupported table entries show a selection message; this preview does not apply starting exceptions or size HVAC compressors under Article 440.";
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFC0C0C0), width: 1.4),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 22,
          ),
        ),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          child: SingleChildScrollView(
            child: Text(
              content,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 17, height: 1.45),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              "OK",
              style: TextStyle(
                color: Color(0xFFFF3B30),
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _chooseSmallMotorSetup() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF212121),
      isScrollControlled: true,
      builder: (context) => SafeArea(
          child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
        const ListTile(
            title: Text('Small motor overload',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold))),
        for (final option in [
          (
            'Separate device',
            'Automatically started OR permanently installed. Calculate the separate overload limit from nameplate amps.'
          ),
          (
            'Built-in protection',
            'Thermal, electronic, integral or impedance protection. Follow motor markings and applicable listing/instructions; no separate setting is calculated.'
          ),
          (
            'Check setup',
            'Not sure, or manually started and not permanently installed. Review 430.32(B)/(D) in NEC before choosing protection.'
          ),
        ])
          ListTile(
            title: Text(option.$1, style: const TextStyle(color: Colors.white)),
            subtitle:
                Text(option.$2, style: const TextStyle(color: Colors.white70)),
            trailing: _smallMotorSetup == option.$1
                ? const Icon(Icons.check, color: Colors.greenAccent)
                : null,
            onTap: () {
              setState(() => _smallMotorSetup = option.$1);
              Navigator.pop(context);
            },
          ),
        const SizedBox(height: 16),
      ]))),
    );
  }

  void _showMotorWork() {
    String work;
    try {
      final values = PowerFormulas.solveFullMotorCircuit(
        hp: _hp,
        volts: _volts,
        isThreePhase: _isThreePhase,
        nameplateFLA: _nameplateFLA,
        smallMotorSeparateOverload: _smallMotorSetup == 'Separate device',
        highServiceFactor: _highSF,
        lowTemperatureRise: _lowTemperatureRise,
        protectionType: _protectionType,
        motorDesign: _motorDesign,
        motorType: _motorType,
      );
      String n(double v) =>
          v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
      final flc = values['flc']!;
      final percent = values['protectionMultiplier']! * 100;
      final raw = flc * values['protectionMultiplier']!;
      work = 'TABLE CURRENT\n'
          '${n(_hp)} HP • ${n(_volts)} V • ${_isThreePhase ? '3-phase' : '1-phase'}\n'
          'Table ${_isThreePhase ? '430.250' : '430.248'} → ${n(flc)} A FLC\n\n'
          'MINIMUM WIRE AMPACITY\n'
          '${n(flc)} A × 125% = ${n(values['conductor']!)} A\n\n'
          'BRANCH PROTECTION LIMIT\n$_protectionType\n'
          '${n(flc)} A × ${n(percent)}% = ${n(raw)} A\n'
          '${_protectionType == 'Instantaneous Trip' ? 'Trip-setting ceiling' : raw == values['breaker'] ? 'Standard device rating' : 'Next standard rating where permitted'}: ${n(values['breaker']!)} A\n\n'
          'MINIMUM DISCONNECT AMPERES\n'
          '${n(flc)} A × 115% = ${n(values['disconnect']!)} A\n\n'
          'SEPARATE OVERLOAD LIMIT\n';
      if (!_separateOverload) {
        work += _smallMotorSetup == 'Built-in protection'
            ? 'Follow the marked/listed motor protection and manufacturer instructions. This is not a separate overload setting.'
            : 'Select Small motor setup. A separate device is supported for automatic-start motors under 430.32(B)(1), or permanently installed motors under 430.32(D)(1). Other methods require their applicable conditions; no overload value is assumed.';
      } else if (_nameplateFLA == null) {
        work +=
            'Set actual nameplate amps to calculate this limit. Table FLC is not substituted.';
      } else {
        work +=
            '${n(_nameplateFLA!)} A nameplate × ${n(values['overloadMultiplier']! * 100)}% = ${n(values['overload']!)} A\n'
            '${_highSF || _lowTemperatureRise ? '125%: marked SF ≥1.15 or temperature rise ≤40°C.' : '115%: neither qualifying nameplate marking selected.'}';
      }
      work +=
          '\n\nNEC 2023: 430.6, 430.22, 430.32, 430.52, 430.110 and 240.6. Equipment markings and device instructions still apply. Wire gauge is not selected here.';
    } on ArgumentError catch (error) {
      work =
          '${error.message}\nChoose a supported motor-table combination to see the math.';
    }
    showPowerWorkSheet(context,
        title: 'Motor • Show Work',
        body: Text(work,
            key: const ValueKey('motor-show-work'),
            style: const TextStyle(
                color: Colors.white, fontSize: 17, height: 1.5)));
  }

  Widget _buildMotorWorkbench() =>
      LayoutBuilder(builder: (context, constraints) {
        final pinned = constraints.maxHeight >=
            280 *
                math.max(1.0, MediaQuery.textScalerOf(context).scale(14) / 14);
        final controls = ListView(
          key: const ValueKey('motor-workbench-scroll'),
          padding: const EdgeInsets.only(top: 16, bottom: 24),
          children: [
            if (!pinned) _buildMotorLivePreview(),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                  'Turn a dial or tap a bubble. Watch the preview change.',
                  style: TextStyle(color: Colors.white70, fontSize: 15)),
            ),
            _buildMotorControls(),
            const SizedBox(height: 20),
            _buildResultsArea(),
          ],
        );
        return pinned
            ? Column(children: [
                _buildMotorLivePreview(),
                Expanded(child: controls),
              ])
            : controls;
      });

  Widget _buildMotorLivePreview() {
    final sol = _solve();
    return Container(
      key: const ValueKey('motor-live-preview'),
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2B2B30), Color(0xFF16161A)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kSilver, width: 1.4),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            'LIVE MOTOR PREVIEW${sol['flc'] == null ? '' : ' • Table FLC ${sol['flc']}'}',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (sol['error'] != null)
          Text(sol['error']!, style: const TextStyle(color: Colors.amber))
        else
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final entry in [
              ('Wire ampacity min.', sol['wire']!),
              (
                _protectionType.contains('Fuse')
                    ? 'Fuse limit'
                    : _protectionType == 'Instantaneous Trip'
                        ? 'Trip limit'
                        : 'Breaker limit',
                sol['breaker']!
              ),
              ('Disconnect min.', sol['disconnect']!),
            ])
              Expanded(
                  child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(children: [
                  FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(entry.$2,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.greenAccent,
                              fontSize: 24,
                              fontWeight: FontWeight.w900))),
                  Text(entry.$1,
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(color: Colors.white, fontSize: 13)),
                ]),
              )),
          ]),
        if (sol['error'] == null) ...[
          const SizedBox(height: 8),
          Text(
              sol['overload'] == 'Enter FLA'
                  ? 'Overload: set nameplate amps'
                  : 'Overload: ${sol['overload']}',
              key: const ValueKey('motor-live-overload'),
              style: TextStyle(
                  color: sol['overload']!.endsWith('A') &&
                          sol['overload'] != 'Enter FLA'
                      ? Colors.greenAccent
                      : Colors.amber,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
        ],
      ]),
    );
  }

  Widget _buildMotorControls() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: PowerConsolePanel(
            key: const ValueKey('motor-console-panel'),
            padding: const EdgeInsets.all(8),
            child: LayoutBuilder(builder: (context, constraints) {
              final columns = constraints.maxWidth >= 320 ? 3 : 2;
              final width =
                  (constraints.maxWidth - (columns - 1) * 12) / columns;
              final size = math.min(112.0, width);
              final volts = _voltageChoices.map((v) => '$v').toList();
              final nameplate = _nameplateChoices;
              final hp = _hpChoices
                  .map((v) => v == .5
                      ? '1/2'
                      : v == .75
                          ? '3/4'
                          : v.toString().replaceFirst(RegExp(r'\.0$'), ''))
                  .toList();
              final protectionLabels = {
                'Inverse Time Breaker': 'Breaker',
                'Dual-Element Fuse': 'Time-delay\nfuse',
                'Instantaneous Trip': 'Instant-trip\nbreaker',
                'Non-Time Delay Fuse': 'Non-delay\nfuse',
              };
              Widget bubble(String label, String value, IconData icon,
                      {List<String>? items,
                      FixedExtentScrollController? controller,
                      ValueChanged<int>? change,
                      VoidCallback? tap}) =>
                  SizedBox(
                    key: ValueKey('motor-control-$label'),
                    width: width,
                    child: _buildUnitBubble(label, value, icon, true,
                        isSmall: true,
                        sizeOverride: size,
                        scrollItems: items,
                        controller: controller,
                        onChanged: change,
                        onTap: tap),
                  );
              return Wrap(spacing: 12, runSpacing: 20, children: [
                bubble('Volts', _volts.toStringAsFixed(0), Icons.flash_on,
                    items: volts,
                    controller: _voltScroll,
                    change: (i) =>
                        setState(() => _volts = double.parse(volts[i]))),
                bubble('HP', _hp.toString(), Icons.settings,
                    items: hp,
                    controller: _hpScroll,
                    change: (i) => setState(() {
                          _hp = hp[i] == '1/2'
                              ? .5
                              : hp[i] == '3/4'
                                  ? .75
                                  : double.parse(hp[i]);
                        })),
                bubble('Load phase', _isThreePhase ? '3Ø' : '1Ø', Icons.loop,
                    tap: _toggleLoadPhase),
                Tooltip(
                    message:
                        'Swipe nameplate amps or tap to enter an exact value',
                    child: bubble(
                        'Nameplate amps',
                        _nameplateFLA == null ? '—' : '$_nameplateFLA',
                        Icons.electric_bolt,
                        items: nameplate
                            .map((v) => v == null
                                ? '—'
                                : v
                                    .toStringAsFixed(2)
                                    .replaceFirst(RegExp(r'\.?0+$'), ''))
                            .toList(),
                        controller: _nameplateScroll,
                        change: (i) =>
                            setState(() => _nameplateFLA = nameplate[i]),
                        tap: _editNameplateAmps)),
                bubble('Protection', protectionLabels[_protectionType]!,
                    Icons.security,
                    tap: () => setState(() {
                          final types = protectionLabels.keys.toList();
                          _protectionType = types[
                              (types.indexOf(_protectionType) + 1) %
                                  types.length];
                        })),
                bubble('Service factor', _highSF ? '≥1.15' : 'Other',
                    Icons.verified,
                    tap: () => setState(() => _highSF = !_highSF)),
                bubble('Temp. rise', _lowTemperatureRise ? '≤40°C' : 'Other',
                    Icons.thermostat_outlined,
                    tap: () => setState(
                        () => _lowTemperatureRise = !_lowTemperatureRise)),
                bubble(
                    'Motor type',
                    _motorType == 'Squirrel Cage'
                        ? 'Squirrel\ncage'
                        : _motorType == 'Wound Rotor'
                            ? 'Wound\nrotor'
                            : 'Synchronous',
                    Icons.precision_manufacturing,
                    tap: () => setState(() {
                          final types = [
                            'Squirrel Cage',
                            if (_isThreePhase) 'Wound Rotor'
                          ];
                          _motorType = types[
                              (types.indexOf(_motorType) + 1) % types.length];
                        })),
                bubble('Show Work', 'Math', Icons.calculate_outlined,
                    tap: _showMotorWork),
                if (_hp <= 1)
                  bubble('Small motor setup', _smallMotorSetup,
                      Icons.settings_suggest_outlined,
                      tap: _chooseSmallMotorSetup),
                if (_protectionType == 'Instantaneous Trip')
                  bubble(
                      'Motor design',
                      _motorDesign == 'Other' ? 'Other' : 'B efficient',
                      Icons.tune,
                      tap: () => setState(() => _motorDesign =
                          _motorDesign == 'Other'
                              ? 'Design B efficient'
                              : 'Other')),
              ]);
            })),
      );

  Widget _buildPuzzleGrid() {
    if (!_supportedTopGoals.contains(_selectedGoal))
      return const SizedBox.shrink();
    if (_selectedGoal == 'Motor') return _buildMotorControls();
    return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: LayoutBuilder(builder: (context, constraints) {
          final width = (constraints.maxWidth - 20) / 2;
          final size = math.min(140.0, width);
          Widget bubble(String label, String value, IconData icon,
                  {bool small = false,
                  List<String>? items,
                  FixedExtentScrollController? controller,
                  ValueChanged<int>? change,
                  VoidCallback? tap}) =>
              SizedBox(
                  key: ValueKey('power-control-$label'),
                  width: width,
                  child: _buildUnitBubble(label, value, icon, !small,
                      isSmall: small,
                      sizeOverride: small ? math.min(110.0, size) : size,
                      scrollItems: items,
                      controller: controller,
                      onChanged: change,
                      onTap: tap));
          final volts = _voltageChoices.map((v) => '$v').toList();
          final hp = _hpChoices
              .map((v) => v == .5
                  ? '1/2'
                  : v == .75
                      ? '3/4'
                      : v.toString().replaceFirst(RegExp(r'\.0$'), ''))
              .toList();
          final pf =
              List.generate(10, (i) => ((i + 1) / 10).toStringAsFixed(1));
          final eff = List.generate(11, (i) => '${50 + i * 5}%');
          return Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 20,
              runSpacing: 24,
              children: [
                if (_selectedGoal != 'Volts')
                  bubble('Volts', _volts.toStringAsFixed(0), Icons.flash_on,
                      items: volts,
                      controller: _voltScroll,
                      change: (i) =>
                          setState(() => _volts = double.parse(volts[i]))),
                if (_selectedGoal != 'Ohms')
                  bubble('Load phase', _isThreePhase ? '3Ø' : '1Ø', Icons.loop,
                      tap: _toggleLoadPhase),
                if (_selectedGoal == 'Amps')
                  SizedBox(
                      width: constraints.maxWidth,
                      child: Center(
                          child: _buildPathToggle(
                              'Solve via',
                              _ampsPath,
                              ['Watts', 'HP'],
                              (v) => setState(() => _ampsPath = v)))),
                if (_selectedGoal == 'Volts' ||
                    (_selectedGoal == 'Amps' && _ampsPath == 'Watts'))
                  bubble('Watts', _watts.toStringAsFixed(0), Icons.bolt,
                      tap: () => _showInputOverlay('Watts')),
                if (_selectedGoal == 'Amps' && _ampsPath == 'HP')
                  SizedBox(
                      width: constraints.maxWidth,
                      child: Center(
                          child: bubble('HP', _hp.toString(), Icons.settings,
                              items: hp,
                              controller: _hpScroll,
                              change: (i) =>
                                  setState(() => _hp = _hpChoices[i])))),
                if (_selectedGoal != 'Amps')
                  SizedBox(
                      width:
                          _selectedGoal == 'HP' ? constraints.maxWidth : width,
                      child: Center(
                          child: bubble('Amps', _amps.toStringAsFixed(1),
                              Icons.electric_bolt,
                              tap: () => _showInputOverlay('Amps')))),
                if (['Amps', 'Volts', 'Watts', 'HP'].contains(_selectedGoal))
                  bubble('P.F.', _pf.toStringAsFixed(1), Icons.trending_up,
                      small: true,
                      items: pf,
                      controller: _pfScroll,
                      change: (i) => setState(() => _pf = (i + 1) / 10)),
                if (_selectedGoal == 'HP' ||
                    (_selectedGoal == 'Amps' && _ampsPath == 'HP'))
                  bubble('Eff.', '${(_efficiency * 100).round()}%', Icons.speed,
                      small: true,
                      items: eff,
                      controller: _effScroll,
                      change: (i) =>
                          setState(() => _efficiency = (50 + i * 5) / 100)),
              ]);
        }));
  }

  static const _acTools = {
    'Z': 'Impedance · Z',
    'X': 'Inductive reactance · XL',
    'L': 'Inductance · L',
    'C': 'Capacitance · C',
    'f': 'Frequency · f',
  };

  String get _acDescription => switch (_selectedBottomGoal) {
        'Z' =>
          'Find total opposition to AC from resistance R and net reactance X. Enter both in ohms.',
        'X' =>
          'Find an inductor’s reactance XL from frequency in hertz and inductance in henries.',
        'L' =>
          'Find inductance L from inductive reactance XL in ohms and frequency in hertz.',
        'C' =>
          'Find capacitance C from capacitive reactance XC in ohms and frequency in hertz. The answer is shown in microfarads (µF).',
        _ =>
          'Find frequency f from inductive reactance XL in ohms and inductance L in henries. This is not an LC resonance calculation.',
      };

  String get _acFormula => switch (_selectedBottomGoal) {
        'Z' => 'Z = √(R² + X²)',
        'X' => 'XL = 2π × f × L',
        'L' => 'L = XL ÷ (2π × f)',
        'C' => 'C = 1 ÷ (2π × f × XC)',
        _ => 'f = XL ÷ (2π × L)',
      };

  void _showAcWork() {
    String n(double v) => v.toString();
    final substitution = switch (_selectedBottomGoal) {
      'Z' => '√(${n(_resistance)}² + ${n(_reactance)}²)',
      'X' => '2π × ${n(_frequency)} × ${n(_inductance)}',
      'L' => '${n(_reactance)} ÷ (2π × ${n(_frequency)})',
      'C' =>
        '1 ÷ (2π × ${n(_frequency)} × ${n(_reactance)}) farads\nMultiply farads by 1,000,000 to obtain µF.',
      _ => '${n(_reactance)} ÷ (2π × ${n(_inductance)})',
    };
    final answer = _solve();
    showPowerWorkSheet(context,
        title: '${_acTools[_selectedBottomGoal]} • Show Work',
        body: Text(
            'WHAT THIS FINDS\n$_acDescription\n\nFORMULA\n$_acFormula\n\nYOUR VALUES\n$substitution\n\nANSWER\n${answer['error'] ?? answer['value']}\n\nπ ≈ 3.141593. These tools use ideal sinusoidal AC relationships. They do not calculate NEC conductor or breaker sizes.',
            key: const ValueKey('ac-show-work'),
            style: const TextStyle(
                color: Colors.white, fontSize: 16, height: 1.5)));
  }

  Widget _buildAcWorkbench() => LayoutBuilder(
      builder: (context, viewport) => Column(children: [
            Expanded(
                child: SingleChildScrollView(
              key: const ValueKey('ac-workbench-scroll'),
              padding: const EdgeInsets.all(8),
              child: PowerConsolePanel(
                  padding: const EdgeInsets.all(12),
                  child: Column(children: [
                    const Text('Choose what to find',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 17)),
                    const SizedBox(height: 8),
                    LayoutBuilder(
                        builder: (context, c) =>
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              for (final tool in _acTools.entries)
                                SizedBox(
                                    width: (c.maxWidth - 8) / 2,
                                    height: 56,
                                    child: OutlinedButton(
                                        key: ValueKey('ac-tool-${tool.key}'),
                                        style: powerConsoleButtonStyle(context,
                                            selected: _selectedBottomGoal ==
                                                tool.key),
                                        onPressed: () => setState(() =>
                                            _selectedBottomGoal = tool.key),
                                        child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(tool.value,
                                                maxLines: 1,
                                                softWrap: false,
                                                textAlign: TextAlign.center)))),
                            ])),
                    const SizedBox(height: 14),
                    Text(_acDescription,
                        style: const TextStyle(
                            color: Colors.white70, height: 1.4)),
                    const SizedBox(height: 10),
                    Text(_acFormula,
                        style: const TextStyle(
                            color: Colors.greenAccent,
                            fontSize: 19,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 14),
                    _buildAcInputs(),
                    const SizedBox(height: 8),
                    const Text('Turn a dial or tap a value to edit.',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ])),
            )),
            _acFooter(viewport.maxHeight < 280),
          ]));

  Widget _acFooter(bool compact) {
    final answer = _solve();
    final result = Container(
        key: const ValueKey('ac-result'),
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
            color: const Color(0xFF19191D),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: kSilver, width: 1.4)),
        child: Row(children: [
          Expanded(
              child: Text(answer['label']!,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold))),
          const SizedBox(width: 8),
          Flexible(
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(answer['error'] ?? answer['value']!,
                      style: const TextStyle(
                          color: Colors.greenAccent,
                          fontSize: 26,
                          fontWeight: FontWeight.bold)))),
        ]));
    final button = OutlinedButton(
        style: powerConsoleButtonStyle(context),
        onPressed: answer['error'] == null ? _showAcWork : null,
        child: const Text('Show Work'));
    return Padding(
        padding: const EdgeInsets.fromLTRB(0, 6, 0, 4),
        child: compact
            ? Row(children: [
                Expanded(child: result),
                const SizedBox(width: 10),
                button
              ])
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [result, const SizedBox(height: 4), button]));
  }

  Widget _buildAcInputs() => LayoutBuilder(builder: (context, c) {
        final size = math.min(110.0, (c.maxWidth - 20) / 2);
        Widget input(String label, double value, String unit, String field) =>
            SizedBox(
                width: (c.maxWidth - 12) / 2,
                child: Column(children: [
                  _buildUnitBubble(label, '${value.toString()} $unit',
                      Icons.edit_outlined, false,
                      sizeOverride: size,
                      onTap: () => _showInputOverlay(field)),
                ]));
        return Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              if (_selectedBottomGoal == 'Z')
                input('Resistance · R', _resistance, 'Ω', 'Resistance'),
              if (['X', 'L', 'C'].contains(_selectedBottomGoal))
                SizedBox(
                    width: (c.maxWidth - 12) / 2,
                    child: _buildUnitBubble('Frequency · Hz',
                        _frequency.toString(), Icons.speed, false,
                        sizeOverride: size,
                        scrollItems:
                            _frequencyChoices.map((v) => v.toString()).toList(),
                        controller: _freqScroll,
                        onTap: () => _showInputOverlay('Frequency'),
                        onChanged: (i) =>
                            setState(() => _frequency = _frequencyChoices[i]))),
              if (['Z', 'L', 'C', 'f'].contains(_selectedBottomGoal))
                input(
                    _selectedBottomGoal == 'Z'
                        ? 'Reactance · X'
                        : _selectedBottomGoal == 'C'
                            ? 'Capacitive · XC'
                            : 'Inductive · XL',
                    _reactance,
                    'Ω',
                    'Reactance'),
              if (['X', 'f'].contains(_selectedBottomGoal))
                input('Inductance · L', _inductance, 'H', 'Inductance'),
            ]);
      });

  Widget _buildBottomPuzzleGrid() {
    if (!_supportedBottomGoals.contains(_selectedBottomGoal)) {
      return const SizedBox.shrink();
    }
    final bool isZ = _selectedBottomGoal == "Z";
    final bool isX = _selectedBottomGoal == "X";
    final bool isL = _selectedBottomGoal == "L";
    final bool isC = _selectedBottomGoal == "C";
    final bool isF = _selectedBottomGoal == "f";

    final resList = List.generate(50, (i) => "${(i + 1) * 2}");
    final freqList = ["50", "60", "400"];
    final reactList = List.generate(50, (i) => "${(i + 1) * 5}");

    return Container(
      height: 450, // ✅ Bumping for larger bubbles
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isZ) ...[
            Positioned(
              left: 30,
              top: 10,
              child: _buildUnitBubble("Resistance",
                  _resistance.toStringAsFixed(0), Icons.straighten, true,
                  isOffshoot: true,
                  scrollItems: resList,
                  controller: _resScroll,
                  onChanged: (i) =>
                      setState(() => _resistance = (i + 1) * 2.0)),
            ),
            Positioned(
              right: 30,
              bottom: 20,
              child: _buildUnitBubble(
                  "Reactance", _reactance.toStringAsFixed(0), Icons.waves, true,
                  isOffshoot: true,
                  onTap: () => _showInputOverlay("Reactance")),
            ),
          ],
          if (isX || isL || isC) ...[
            Positioned(
              left: 40,
              bottom: 180,
              child: _buildUnitBubble(
                  "Freq.", _frequency.toStringAsFixed(0), Icons.speed, true,
                  isSmall: true,
                  scrollItems: freqList,
                  controller: _freqScroll,
                  onChanged: (i) => setState(
                      () => _frequency = double.tryParse(freqList[i]) ?? 60)),
            ),
            if (isX)
              Positioned(
                right: 40,
                bottom: 10,
                child: _buildUnitBubble(
                    "Inductance", "${_inductance}H", Icons.mediation, true,
                    isOffshoot: true,
                    onTap: () => _showInputOverlay("Inductance")),
              ),
            if (isL || isC)
              Positioned(
                right: 40,
                bottom: 10,
                child: _buildUnitBubble(isC ? "XC (Ω)" : "XL (Ω)",
                    "$_reactanceΩ", Icons.waves, true,
                    isOffshoot: true,
                    scrollItems: reactList,
                    onChanged: (i) =>
                        setState(() => _reactance = (i + 1) * 5.0)),
              ),
          ],
          if (isF) ...[
            Positioned(
              left: 30,
              top: 10,
              child: _buildUnitBubble(
                  "XL (Ω)", "$_reactanceΩ", Icons.waves, true,
                  isOffshoot: true,
                  scrollItems: reactList,
                  onChanged: (i) => setState(() => _reactance = (i + 1) * 5.0)),
            ),
            Positioned(
              right: 30,
              bottom: 20,
              child: _buildUnitBubble(
                  "Inductance", "${_inductance}H", Icons.mediation, true,
                  isOffshoot: true,
                  onTap: () => _showInputOverlay("Inductance")),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUnitBubble(
      String label, String value, IconData icon, bool shouldPulse,
      {bool isOffshoot = false,
      bool isSmall = false,
      List<String>? scrollItems,
      FixedExtentScrollController? controller,
      ValueChanged<int>? onChanged,
      VoidCallback? onTap,
      double? sizeOverride}) {
    _queueDialSync();
    final double size = sizeOverride ?? (isSmall ? 100 : 140);
    return TweenAnimationBuilder<double>(
      key: ValueKey("$label-$isOffshoot"),
      duration: const Duration(milliseconds: 600),
      curve: Curves.elasticOut,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return GestureDetector(
                onTap: onTap ??
                    (scrollItems != null
                        ? null
                        : () => _showInputOverlay(label)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isOffshoot
                            ? const Color(0xFF252525)
                            : const Color(0xFF1A1A1A),
                        border: Border.all(
                          color: shouldPulse
                              ? Colors.red.withValues(
                                  alpha: 0.3 + (0.7 * _pulseController.value))
                              : const Color(0xFF3A3A3A),
                          width: isSmall ? 2.0 : 3.0, // Thicker borders
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (scrollItems != null && controller != null)
                            ListWheelScrollView.useDelegate(
                              controller: controller,
                              itemExtent: 34,
                              perspective: 0.005,
                              diameterRatio: 1.2,
                              useMagnifier: true,
                              magnification: 1.28,
                              overAndUnderCenterOpacity: .42,
                              physics: const FixedExtentScrollPhysics(),
                              onSelectedItemChanged: (i) {
                                HapticFeedback.selectionClick();
                                onChanged?.call(i);
                              },
                              childDelegate: ListWheelChildBuilderDelegate(
                                childCount: scrollItems.length,
                                builder: (context, index) => Center(
                                    child: Text(scrollItems[index],
                                        style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white))),
                              ),
                            )
                          else
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(icon,
                                    size: isSmall ? 22 : 32,
                                    color: shouldPulse
                                        ? Colors.redAccent
                                        : Colors.white54),
                                const SizedBox(height: 4),
                                Flexible(
                                    child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10),
                                  child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(value,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white))),
                                )),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                        width: size,
                        child: Text(
                            label == 'Volts' && _isThreePhase
                                ? 'Volts (L-L)'
                                : label,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 14,
                                color: Colors.white70,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5))),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildPathToggle(String label, String current, List<String> options,
      ValueChanged<String> onSelect) {
    return SizedBox(
        width: 120,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontWeight: FontWeight.bold))),
          const SizedBox(height: 8),
          SizedBox(
              width: 120,
              height: 120,
              child: Material(
                key: const ValueKey('solve-via-circle'),
                color: const Color(0xFF19191D),
                shape: const CircleBorder(
                    side: BorderSide(color: kSilver, width: 2)),
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  for (var i = 0; i < options.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, thickness: 1, color: kSilver),
                    Expanded(
                        child: Semantics(
                            button: true,
                            selected: options[i] == current,
                            child: InkWell(
                                key: ValueKey('solve-path-${options[i]}'),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  onSelect(options[i]);
                                },
                                child: Ink(
                                    color: options[i] == current
                                        ? kRed.withValues(alpha: .4)
                                        : Colors.transparent,
                                    child: Center(
                                        child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14),
                                            child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Text(options[i],
                                                    style: TextStyle(
                                                        color: options[i] ==
                                                                current
                                                            ? Colors.white
                                                            : Colors.white70,
                                                        fontSize: 18,
                                                        fontWeight: FontWeight
                                                            .bold))))))))),
                  ],
                ]),
              )),
        ]));
  }

  void _showInputOverlay(String label) {
    final initial = switch (label) {
      'Watts' => _watts,
      'Amps' => _amps,
      'Reactance' => _reactance,
      'Inductance' => _inductance,
      'Resistance' => _resistance,
      'Frequency' => _frequency,
      _ => null,
    };
    if (initial == null) return;
    HapticFeedback.mediumImpact();
    showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (context) => VoltDropKeypad(
            title: 'Enter $label',
            initialValue: initial.toString(),
            heightFraction: .5,
            onConfirm: (value) {
              if (!value.isFinite || value <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Enter a number greater than zero.')));
                return;
              }
              setState(() {
                if (label == 'Watts') _watts = value;
                if (label == 'Amps') _amps = value;
                if (label == 'Reactance') _reactance = value;
                if (label == 'Inductance') _inductance = value;
                if (label == 'Resistance') _resistance = value;
                if (label == 'Frequency') _frequency = value;
              });
              Navigator.pop(context);
            }));
  }

  void _editNameplateAmps() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (context) => VoltDropKeypad(
          title: 'Motor nameplate amps',
          initialValue: _nameplateFLA?.toString() ?? '0',
          onConfirm: (value) {
            setState(() {
              _nameplateFLA = value > 0 && value.isFinite ? value : null;
              if (_nameplateFLA != null)
                _customNameplateValues.add(_nameplateFLA!);
            });
            Navigator.pop(context);
          },
        ),
      );

  Widget _buildResultsArea() {
    final sol = _solve();
    final bool isMotor = _isTopActive && _selectedGoal == "Motor";

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF121212),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2C2C2C)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(sol["label"] ?? "RESULT",
              style: const TextStyle(
                  color: Colors.white,
                  letterSpacing: 1.5,
                  fontSize: 14,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          if (sol['error'] != null)
            Text(sol['error']!, style: const TextStyle(color: Colors.amber))
          else if (isMotor) ...[
            LayoutBuilder(builder: (context, constraints) {
              final columns = constraints.maxWidth >= 260 ? 2 : 1;
              final width =
                  (constraints.maxWidth - (columns - 1) * 12) / columns;
              return Wrap(spacing: 12, runSpacing: 12, children: [
                for (final entry in [
                  ('NEC table FLC', sol['flc']!, 'From HP, voltage and phase'),
                  ('Wire min. ampacity', sol['wire']!, '430.22: 125%'),
                  ('Disconnect minimum', sol['disconnect']!, '430.110: 115%'),
                  ('Overload maximum', sol['overload']!, sol['overloadRef']!),
                  (sol['breakerLabel']!, sol['breaker']!, sol['breakerRef']!),
                ])
                  SizedBox(
                      width: width,
                      child: _buildMotorStep(entry.$1, entry.$2, entry.$3)),
              ]);
            }),
            const SizedBox(height: 12),
            const Text(
                'NEC 430.248 / 430.250, 430.32 and 430.52. Protection is a maximum; conductor ampacity is a minimum. Check wire temperature/derating and disconnect HP/locked-rotor ratings.',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
            if (_protectionType == 'Instantaneous Trip')
              const Text(
                  'Instantaneous trip: listed combination motor controller required.',
                  style: TextStyle(color: Colors.amber, fontSize: 12)),
          ] else ...[
            Text(sol["value"] ?? '—',
                style: const TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w900,
                    color: Colors.greenAccent)),
          ],
        ],
      ),
    );
  }

  Widget _buildMotorStep(String label, String val, String reference) {
    final numeric = double.tryParse(val.replaceAll('A', '')) != null;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: const Color(0xFF202024),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontSize: 15)),
        const SizedBox(height: 8),
        Text(val,
            style: TextStyle(
                fontSize: numeric ? 26 : 18,
                fontWeight: FontWeight.w900,
                color: numeric ? Colors.greenAccent : Colors.amber)),
        const SizedBox(height: 6),
        Text(reference,
            style: const TextStyle(color: Colors.white70, fontSize: 13)),
      ]),
    );
  }
}

class _StyledButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;
  final bool isActive;
  final bool comingSoon;
  final double height;
  final IconData? trailingIcon;

  const _StyledButton(
      {required this.onPressed,
      required this.label,
      this.isActive = false,
      this.comingSoon = false,
      this.height = 44,
      this.trailingIcon});

  @override
  Widget build(BuildContext context) {
    return Semantics(
        button: true,
        selected: isActive,
        child: GestureDetector(
          onTap: onPressed,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: (isActive
                    ? [kRed, const Color(0xFFD43D37)]
                    : [const Color(0xFF4E4E52), const Color(0xFF2C3030)]),
              ),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: kSilver.withAlpha(128), width: 1.1),
            ),
            child: Center(
                child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(label,
                                style: const TextStyle(
                                    color: kLight,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700)),
                            if (trailingIcon != null)
                              Icon(trailingIcon, color: Colors.white, size: 20)
                          ]),
                          if (comingSoon)
                            const Text('Coming Soon',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 10)),
                        ])))),
          ),
        ));
  }
}
