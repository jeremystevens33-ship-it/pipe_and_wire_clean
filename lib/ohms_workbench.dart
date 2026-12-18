import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'keypad_volt_drop.dart' show VoltDropKeypad;
import 'ohms_workbench_math.dart';
import 'power_console_panel.dart';
import 'power_work_sheet.dart';

class OhmsWorkbench extends StatefulWidget {
  final ValueChanged<String>? onTipsChanged;
  const OhmsWorkbench({super.key, this.onTipsChanged});
  @override
  State<OhmsWorkbench> createState() => _OhmsWorkbenchState();
}

class _OhmsWorkbenchState extends State<OhmsWorkbench>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat(reverse: true);
  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  bool get _ready => _known.length == 2;
  OhmsSolution _lastSolution = OhmsWorkbenchMath.solve(
      known: {ElectricalValue.volts: 120, ElectricalValue.amps: 10});
  PowerSupply _supply = PowerSupply.dc;
  bool _delta = false;
  double _pf = 1;
  ElectricalValue _target = ElectricalValue.watts;
  final Set<ElectricalValue> _known = {};
  final Map<ElectricalValue, double> _inputs = {
    ElectricalValue.volts: 120,
    ElectricalValue.amps: 10,
    ElectricalValue.watts: 1200,
    ElectricalValue.ohms: 12,
  };
  final _custom = <ElectricalValue, Set<double>>{};
  String? _lastTips;
  bool get _ac => _supply != PowerSupply.dc;
  bool get _three => _supply == PowerSupply.acThree;
  OhmsSolution get _solution => !_ready
      ? _lastSolution
      : OhmsWorkbenchMath.solve(
          known: {for (final k in _known) k: _inputs[k]!},
          supply: _supply,
          powerFactor: _pf,
          delta: _delta);
  String _name(ElectricalValue v) => switch (v) {
        ElectricalValue.volts => _three ? 'Line-to-line volts' : 'Volts',
        ElectricalValue.amps => _three ? 'Line amps' : 'Amps',
        ElectricalValue.watts => _three ? 'Total watts' : 'Watts',
        ElectricalValue.ohms => _ac ? 'Impedance' : 'Ohms',
      };
  String _unit(ElectricalValue v) => switch (v) {
        ElectricalValue.volts => 'V',
        ElectricalValue.amps => 'A',
        ElectricalValue.watts => 'W',
        ElectricalValue.ohms => 'Ω',
      };
  String _n(double n) => n < .001 || n >= 1e9
      ? n.toStringAsExponential(3)
      : n
          .toStringAsFixed(n >= 1000 ? 1 : 3)
          .replaceFirst(RegExp(r'[.]?0+$'), '');
  String _symbol(ElectricalValue v) => switch (v) {
        ElectricalValue.volts => 'V',
        ElectricalValue.amps => 'A',
        ElectricalValue.watts => 'W',
        ElectricalValue.ohms => _ac ? 'Z' : 'Ω',
      };

  bool _setInput(ElectricalValue field, double value) {
    if (!value.isFinite || value <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a number greater than zero.')));
      return false;
    }
    final old = _inputs[field]!;
    _inputs[field] = value;
    try {
      _solution;
    } on ArgumentError catch (e) {
      _inputs[field] = old;
      setState(() {});
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${e.message}')));
      return false;
    }
    setState(() {
      (_custom[field] ??= {}).add(value);
    });
    return true;
  }

  void _settings({PowerSupply? supply, bool? delta, double? pf}) {
    final oldSupply = _supply;
    final oldDelta = _delta;
    final oldPF = _pf;
    _supply = supply ?? _supply;
    _delta = delta ?? _delta;
    _pf = pf ?? _pf;
    try {
      _solution;
    } on ArgumentError catch (e) {
      _supply = oldSupply;
      _delta = oldDelta;
      _pf = oldPF;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${e.message}')));
      setState(() {});
      return;
    }
    setState(() {});
  }

  void _selectInput(ElectricalValue field) {
    if (field == _target) return;
    if (_ready) {
      _lastSolution = _solution;
      _inputs.addAll(_lastSolution.values);
    }
    setState(() {
      if (_known.contains(field)) {
        _known.remove(field);
      } else {
        if (_known.length == 2) _known.remove(_known.first);
        _known.add(field);
        try {
          _solution;
        } on ArgumentError {
          _known.remove(field);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text(
                  'These inputs exceed the supported range. Change a value and select again.')));
        }
      }
    });
  }

  Future<void> _edit(ElectricalValue field) async {
    if (!_known.contains(field)) return;
    if (!mounted) return;
    showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (context) => VoltDropKeypad(
            title: 'Enter ${_name(field)} (${_unit(field)})',
            heightFraction: .5,
            initialValue: _inputs[field].toString(),
            onConfirm: (value) {
              if (!value.isFinite || value <= 0) {
                _setInput(field, value);
                return;
              }
              if (_setInput(field, value)) Navigator.pop(context);
            }));
  }

  void _chooseTarget(ElectricalValue field) {
    if (_ready) {
      _lastSolution = _solution;
      _inputs.addAll(_lastSolution.values);
    }
    setState(() {
      _target = field;
      _known.clear();
    });
  }

  String _display(ElectricalValue field, double n) {
    if (n < .01 || n >= 1e9) return _n(n);
    final digits =
        field == ElectricalValue.volts || field == ElectricalValue.watts
            ? 0
            : 1;
    return n.toStringAsFixed(digits).replaceFirst(RegExp(r'[.]0$'), '');
  }

  List<double> _presets(ElectricalValue field) {
    final base = switch (field) {
      ElectricalValue.volts => <double>[
          12,
          24,
          48,
          120,
          208,
          230,
          240,
          277,
          400,
          480,
          600
        ],
      ElectricalValue.amps => <double>[
          .5,
          1,
          2,
          5,
          10,
          15,
          20,
          25,
          30,
          40,
          50,
          60,
          80,
          100,
          200
        ],
      ElectricalValue.watts => <double>[
          100,
          300,
          500,
          750,
          1000,
          1200,
          1500,
          2000,
          2400,
          3000,
          4500,
          5000,
          7500,
          10000,
          15000,
          20000
        ],
      ElectricalValue.ohms => <double>[
          .1,
          .5,
          1,
          2,
          5,
          10,
          12,
          20,
          24,
          50,
          100,
          200,
          500,
          1000
        ],
    };
    return {...base, ...?_custom[field], _inputs[field]!}.toList()..sort();
  }

  Widget _bubble(ElectricalValue field, double size) {
    final known = _known.contains(field);
    final target = field == _target;
    final value = _solution.values[field]!;
    return SizedBox(
        key: ValueKey('ohms-bubble-${field.name}'),
        width: field == ElectricalValue.volts || field == ElectricalValue.ohms
            ? math.max(150, size + 20)
            : math.max(100, size + 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
              height: math.max(
                  32, MediaQuery.textScalerOf(context).scale(13) * 2.5),
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(
                    child: Text(_name(field),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13))),
                if (known)
                  SizedBox(
                      width: 28,
                      height: 28,
                      child: IconButton(
                          key: ValueKey('ohms-edit-${field.name}'),
                          tooltip: 'Enter exact ${_name(field)}',
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.edit_outlined,
                              size: 16, color: Colors.white70),
                          onPressed: () => _edit(field))),
              ])),
          AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) {
                final eligible = !target && !known;
                final color = target
                    ? Colors.greenAccent
                    : known
                        ? const Color(0xFFE53935)
                        : Color.lerp(
                            const Color(0xFF63302F),
                            Colors.redAccent,
                            MediaQuery.disableAnimationsOf(context)
                                ? .5
                                : .25 + .55 * _pulse.value)!;
                return Semantics(
                    button: !target,
                    selected: known,
                    label:
                        '${_name(field)} ${target ? 'answer' : known ? 'selected input' : 'tap to select input'}',
                    child: GestureDetector(
                        onTap: target ? null : () => _selectInput(field),
                        child: Container(
                          key: ValueKey('ohms-face-${field.name}'),
                          width: size,
                          height: size,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(colors: [
                                Color(0xFF303035),
                                Color(0xFF17171A)
                              ]),
                              border: Border.all(
                                  width: known || target ? 2.5 : 1.5,
                                  color: color)),
                          child: known
                              ? _ValueWheel(
                                  key: ValueKey('ohms-wheel-${field.name}'),
                                  values: _presets(field),
                                  value: _inputs[field]!,
                                  format: (v) => _display(field, v),
                                  onChanged: (n) => _setInput(field, n))
                              : Center(
                                  child: Padding(
                                      padding: const EdgeInsets.all(6),
                                      child: FittedBox(
                                          child: Text(
                                              target && !_ready
                                                  ? '?'
                                                  : _display(
                                                      field,
                                                      eligible && !_ready
                                                          ? _inputs[field]!
                                                          : value),
                                              key: ValueKey(
                                                  'ohms-value-${field.name}'),
                                              style: TextStyle(
                                                  fontSize: 26,
                                                  color: target
                                                      ? Colors.greenAccent
                                                      : Colors.white54,
                                                  fontWeight:
                                                      FontWeight.w900))))),
                        )));
              }),
          const SizedBox(height: 3),
          Text(
              '${target ? 'Answer' : known ? '✓ Input ${_known.toList().indexOf(field) + 1}' : _ready ? 'Tap to swap' : 'Tap to select'} · ${_unit(field)}',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: target
                      ? Colors.greenAccent
                      : known
                          ? Colors.white
                          : Colors.white54,
                  fontSize: 11)),
        ]));
  }

  Widget _solveCircle(double size) =>
      Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Solve for',
            style:
                TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        SizedBox(
            width: size,
            height: size,
            child: Transform.rotate(
                angle: math.pi / 4,
                child: Material(
                  key: const ValueKey('ohms-solve-circle'),
                  shape: const CircleBorder(
                      side: BorderSide(color: Color(0xFF9E9E9E), width: 2)),
                  color: const Color(0xFF222226),
                  clipBehavior: Clip.antiAlias,
                  child: Column(children: [
                    for (var row = 0; row < 2; row++) ...[
                      if (row > 0) const Divider(height: 1, color: Colors.grey),
                      Expanded(
                          child: Row(children: [
                        for (var col = 0; col < 2; col++) ...[
                          if (col > 0)
                            const VerticalDivider(width: 1, color: Colors.grey),
                          Expanded(child: Builder(builder: (context) {
                            // Rotated quadrants: top V, right W, left A, bottom Ω/Z.
                            final field = const [
                              ElectricalValue.volts,
                              ElectricalValue.watts,
                              ElectricalValue.amps,
                              ElectricalValue.ohms
                            ][row * 2 + col];
                            return Semantics(
                                button: true,
                                selected: _target == field,
                                child: InkWell(
                                    key: ValueKey('ohms-solve-${field.name}'),
                                    onTap: () => _chooseTarget(field),
                                    child: Ink(
                                        color: _target == field
                                            ? const Color(0xFF1E624C)
                                            : Colors.transparent,
                                        child: Center(
                                            child: Transform.rotate(
                                                angle: -math.pi / 4,
                                                child: Text(_symbol(field),
                                                    style: TextStyle(
                                                        fontSize: 22,
                                                        color: _target == field
                                                            ? Colors.white
                                                            : Colors.white70,
                                                        fontWeight: FontWeight
                                                            .bold)))))));
                          })),
                        ]
                      ])),
                    ]
                  ]),
                ))),
      ]);

  void _openWork() {
    final sol = _solution;
    final phase = _three ? '√3' : '1';
    final impedance = _three ? (_delta ? '(1/√3)' : '√3') : '1';
    final formulas = sol.steps
        .where((step) => step.contains('='))
        .map((step) => step.replaceAll('k', phase).replaceAll('q', impedance))
        .toList();
    String numbers(String formula) => formula
        .replaceAll('PF', _n(sol.powerFactor))
        .replaceAll('V', _n(sol.values[ElectricalValue.volts]!))
        .replaceAll('I', _n(sol.values[ElectricalValue.amps]!))
        .replaceAll('P', _n(sol.values[ElectricalValue.watts]!))
        .replaceAll('Ω', _n(sol.values[ElectricalValue.ohms]!));
    Widget section(String title, String body) => Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
            const SizedBox(height: 6),
            Text(body,
                style: const TextStyle(
                    color: Colors.white, fontSize: 16, height: 1.5)),
          ]),
        );
    showPowerWorkSheet(context,
        title: "Ohm's Law • Show Work",
        body: Column(
            key: const ValueKey('ohms-show-work'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              section(
                  '1. Known inputs',
                  [
                    _three
                        ? 'Balanced AC three-phase · ${_delta ? 'Delta' : 'Wye'} load'
                        : _ac
                            ? 'AC single-phase'
                            : 'DC',
                    for (final field in _known)
                      '${_name(field)} = ${_n(_inputs[field]!)} ${_unit(field)}',
                    if (_ac) 'Power factor = ${_n(sol.powerFactor)}',
                  ].join('\n')),
              section(
                  '2. Formulas and your values',
                  [
                    for (final formula in formulas)
                      '$formula\n${numbers(formula)}',
                  ].join('\n\n')),
              section('3. Answer · ${_name(_target)}',
                  '${_n(sol.values[_target]!)} ${_unit(_target)}'),
              section(
                  'How to read this',
                  'V = volts; I = amps; P = watts; ${_ac ? 'Ω = impedance magnitude' : 'Ω = resistance'}. '
                      '${_three ? '√3 accounts for balanced three-phase line values. Wye/Delta sets per-phase impedance. ' : ''}'
                      '${_ac ? 'Use RMS volts and amps and the equipment power factor. ' : ''}'
                      'This is circuit math, not NEC wire or breaker sizing.'),
            ]));
  }

  Widget _loadConnectionMenu() => PopupMenuButton<bool>(
        key: const ValueKey('ohms-load-connection'),
        tooltip: 'Load connection for per-phase impedance',
        initialValue: _delta,
        onSelected: (delta) => _settings(delta: delta),
        itemBuilder: (context) => const [
          PopupMenuItem(value: false, child: Text('Wye load')),
          PopupMenuItem(value: true, child: Text('Delta load')),
        ],
        child: Container(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
              color: const Color(0xFF303438),
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Flexible(
                child: Text(_delta ? 'Delta load' : 'Wye load',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 12))),
            const Icon(Icons.arrow_drop_down, color: Colors.white, size: 18),
          ]),
        ),
      );

  Widget _modeButton(PowerSupply mode, String label) => Expanded(
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: OutlinedButton(
              key: ValueKey('ohms-mode-${mode.name}'),
              style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: _supply == mode
                      ? const Color(0xFF7A2929)
                      : const Color(0xFF242428),
                  side: BorderSide(
                      color: _supply == mode
                          ? const Color(0xFFE53935)
                          : Colors.grey),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 4)),
              onPressed: () => _settings(supply: mode),
              child: Text(label, textAlign: TextAlign.center))));

  @override
  Widget build(BuildContext context) {
    final sol = _solution;
    final modeTips = _three
        ? 'THREE-PHASE INPUTS\nUse the voltage between two lines (480 V on a 480Y/277 V supply, not 277 V), amps in one line, and watts for the whole load. Balanced means equal load on all three phases. This tool assumes balanced sinusoidal AC.\n\n'
            'WYE / DELTA — ONLY FOR PER-PHASE IMPEDANCE\n${_delta ? 'Delta' : 'Wye'} is the load connection, not the supply transformer. Wye (Y): three load branches meet at a common point. Delta (Δ): the branches form a triangle between the lines. Use the equipment connection diagram, not the panel voltage label. Change this below the impedance circle.\n\n'
            'With the same line volts, line amps and PF, total watts are the same for either connection: W = √3 × V × A × PF. Wye/Delta changes the impedance of each load branch. If impedance is one of your two inputs, that choice also changes the calculated line current and power. If the load connection is unknown, use volts/amps/watts as your known inputs instead of impedance.\n\n'
            'EXAMPLE\n480 V, 10 A and PF 1 gives about 8,314 W total for either connection. Per-branch impedance is about 27.7 Ω for Wye or 83.1 Ω for Delta. A 277 V load from one line to neutral uses AC · 1 phase instead.'
        : _ac
            ? 'Single-phase load: enter the voltage across the equipment. A 277 V hot-to-neutral load or 208 V load across two lines can be single-phase on a three-phase supply. Use the equipment PF.'
            : 'DC: enter two known values to calculate the other two. Ohms means resistance; power factor does not apply.';
    final tips =
        '1. Choose the answer in the center (V, A, W or ${_ac ? 'Z' : 'R'}).\n'
        '2. Tap TWO other circles for the values you know, then turn their wheels or use the pencil to enter values. Voltage is optional if you know two other values.\n'
        '3. The green answer updates only after both inputs are selected. '
        '${_ready ? 'Both inputs are ready. Turn either red wheel to update ${_name(_target)}.' : '${2 - _known.length} more input${_known.length == 0 ? 's' : ''} needed for ${_name(_target)}.'}\n\n'
        'Tap another circle to replace Input 1; tap a selected circle to deselect it. Choosing a new answer clears the input selection.\n\n$modeTips';
    if (tips != _lastTips) {
      _lastTips = tips;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onTipsChanged?.call(tips);
      });
    }
    return Column(children: [
      Expanded(
          child: LayoutBuilder(
              builder: (context, viewport) => SingleChildScrollView(
                  key: const ValueKey('ohms-workbench-scroll'),
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
                  child: PowerConsolePanel(
                      key: const ValueKey('ohms-console-panel'),
                      child: Column(children: [
                        if (viewport.maxHeight >= 440) ...[
                          const Text('Load phase',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                        ],
                        Row(children: [
                          _modeButton(PowerSupply.dc, 'DC'),
                          _modeButton(PowerSupply.acSingle, 'AC · 1 phase'),
                          _modeButton(PowerSupply.acThree, 'AC · 3 phase')
                        ]),
                        const SizedBox(height: 2),
                        if (!_three && viewport.maxHeight >= 600)
                          Text(
                              _ac
                                  ? 'AC RMS values · electrical input watts'
                                  : 'DC · resistance and electrical power',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 13)),
                        const SizedBox(height: 2),
                        LayoutBuilder(builder: (context, c) {
                          // Short phones need smaller dials as well as narrower ones.
                          // Keep labels readable and let larger text scroll naturally.
                          final extraLabelRoom = math.max(
                                  0.0,
                                  MediaQuery.textScalerOf(context).scale(13) -
                                      13) *
                              14;
                          final heightScale =
                              ((viewport.maxHeight - 254 - extraLabelRoom) /
                                      286)
                                  .clamp(.72, 1.0);
                          final scale =
                              math.min(1.0, c.maxWidth / 365) * heightScale;
                          final side = 94 * scale;
                          final center = 126 * scale;
                          return Column(children: [
                            _bubble(ElectricalValue.volts, 90 * scale),
                            const SizedBox(height: 2),
                            Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  _bubble(ElectricalValue.amps, side),
                                  _solveCircle(center),
                                  _bubble(ElectricalValue.watts, side),
                                ]),
                            const SizedBox(height: 2),
                            Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_ac) const Expanded(child: SizedBox()),
                                  Expanded(
                                      child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                        _bubble(
                                            ElectricalValue.ohms, 90 * scale),
                                        if (_three) _loadConnectionMenu(),
                                      ])),
                                  if (_ac) ...[
                                    Expanded(
                                        child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                          const Text('Power factor',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 6),
                                          Container(
                                            width: 70 * scale,
                                            height: 70 * scale,
                                            clipBehavior: Clip.antiAlias,
                                            decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: const Color(0xFF242428),
                                                border: Border.all(
                                                    color: Colors.grey)),
                                            child: _ValueWheel(
                                                key: const ValueKey(
                                                    'ohms-pf-wheel'),
                                                values: List.generate(
                                                    10, (i) => (i + 1) / 10),
                                                value: _pf,
                                                format: (v) =>
                                                    v.toStringAsFixed(1),
                                                onChanged: (v) =>
                                                    _settings(pf: v)),
                                          ),
                                          const SizedBox(height: 3),
                                          const Text('Equipment PF',
                                              style: TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 11)),
                                        ])),
                                  ],
                                ]),
                          ]);
                        }),
                        if (_ac) ...[
                          const SizedBox(height: 6),
                          Text(
                              _ready
                                  ? 'Apparent power: ${_n(sol.apparentVA)} VA (${_n(sol.apparentVA / 1000)} kVA)\nReal power: watts = VA × PF'
                                  : 'Select two inputs. Watts = real power; VA = apparent power.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 13)),
                          if (_three)
                            const Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: Text(
                                    'Balanced load · impedance is per load branch.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 13))),
                        ],
                        const SizedBox(height: 6),
                      ]))))),
      _answerFooter(sol)
    ]);
  }

  Widget _answerFooter(OhmsSolution sol) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 4),
      child: Row(children: [
        Expanded(
            child: Container(
                key: const ValueKey('ohms-result'),
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                    color: const Color(0xFF19191D),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey)),
                child: Row(children: [
                  Expanded(
                      child: Text(
                          _ac && _target == ElectricalValue.watts
                              ? 'Real power · W'
                              : _name(_target),
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold))),
                  Flexible(
                      child: FittedBox(
                          child: Text(
                              _ready
                                  ? '${_display(_target, sol.values[_target]!)} ${_unit(_target)}'
                                  : '? ${_unit(_target)}',
                              style: const TextStyle(
                                  color: Colors.greenAccent,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 26)))),
                ]))),
        const SizedBox(width: 6),
        CompactPowerWorkButton(onPressed: _ready ? _openWork : null),
      ]));
}

class _ValueWheel extends StatefulWidget {
  final List<double> values;
  final double value;
  final String Function(double) format;
  final ValueChanged<double> onChanged;
  const _ValueWheel(
      {super.key,
      required this.values,
      required this.value,
      required this.format,
      required this.onChanged});
  @override
  State<_ValueWheel> createState() => _ValueWheelState();
}

class _ValueWheelState extends State<_ValueWheel> {
  late FixedExtentScrollController _controller;
  @override
  void initState() {
    super.initState();
    _controller = FixedExtentScrollController(
        initialItem: widget.values.indexOf(widget.value),
        keepScrollOffset: false);
  }

  @override
  void didUpdateWidget(covariant _ValueWheel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = widget.values.indexOf(widget.value);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _controller.hasClients &&
          index >= 0 &&
          _controller.selectedItem != index) {
        _controller.jumpToItem(index);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListWheelScrollView.useDelegate(
      controller: _controller,
      itemExtent: 30,
      useMagnifier: true,
      magnification: 1.3,
      overAndUnderCenterOpacity: .35,
      physics: const FixedExtentScrollPhysics(),
      diameterRatio: 1.3,
      onSelectedItemChanged: (i) {
        if (widget.values[i] != widget.value) {
          HapticFeedback.selectionClick();
          widget.onChanged(widget.values[i]);
        }
      },
      childDelegate: ListWheelChildBuilderDelegate(
          childCount: widget.values.length,
          builder: (context, i) => Center(
              child: FittedBox(
                  child: Text(widget.format(widget.values[i]),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w900))))));
}
