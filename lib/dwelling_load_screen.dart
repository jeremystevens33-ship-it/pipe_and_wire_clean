import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dwelling_load_math.dart';
import 'dwelling_cooking_math.dart';
import 'dwelling_hvac_math.dart';
import 'dwelling_motor_math.dart';
import 'dwelling_service_math.dart';
import 'dwelling_design_math.dart';
import 'dwelling_design_panel.dart';
import 'dwelling_result_cards.dart';
import 'dwelling_neutral_math.dart';
import 'dwelling_neutral_review.dart';
import 'dwelling_panel_seed.dart';
import 'panel_schedule_screen.dart';
import 'panel_schedule_math.dart';
import 'dwelling_connection_plan.dart';
import 'panel_schedule_refresh.dart';
import 'dwelling_appliance_dialog.dart';
import 'dwelling_appliance_choices.dart';
import 'load_code_button.dart';
import 'load_info_button.dart';
import 'job_input_field.dart';
import 'job_board_info_bar.dart';

class DwellingLoadScreen extends StatefulWidget {
  const DwellingLoadScreen({super.key});
  @override
  State<DwellingLoadScreen> createState() => _DwellingLoadScreenState();
}

class _DwellingLoadScreenState extends State<DwellingLoadScreen> {
  static const _key = 'dwelling_general_2023_v1';
  final _area = TextEditingController();
  final _small = TextEditingController(text: '2');
  final _laundry = TextEditingController(text: '1');
  final _form = GlobalKey<FormState>();
  bool _loading = true, _practice = false, _saving = false;
  int _open = 0;
  final _sectionKeys = List.generate(10, (_) => GlobalKey());
  Timer? _autosaveTimer;
  Future<void> _writes = Future.value();
  void _showSection(int index) {
    _save(quiet: true);
    setState(() => _open = index);
    if (index < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _sectionKeys[index].currentContext;
      if (mounted && _open == index && target != null) {
        Scrollable.ensureVisible(target,
            alignment: 0, duration: const Duration(milliseconds: 200));
      }
    });
  }

  final List<DwellingAppliance> _appliances = [];
  final List<DwellingAppliance> _dryers = [];
  final List<DwellingCookingAppliance> _cooking = [];
  final List<DwellingHvacEntry> _hvac = [];
  bool _noncoincident = true;
  final _motorName = TextEditingController();
  final _motorAmps = TextEditingController();
  final _motorVolts = TextEditingController();
  String _motorSource = 'Motor FLC selected under Article 430';
  bool _motorIncluded = false, _motorAssumed = false;
  final List<DwellingMotorComponent> _motors = [];
  String? _selectedMotorLoad;
  String? get _effectiveMotorLoad => _selectedMotorLoad != null
      ? (_motorLoads.containsKey(_selectedMotorLoad)
          ? _selectedMotorLoad
          : null)
      : (_motorLoads.length == 1 ? _motorLoads.keys.first : null);
  String? _practiceMotorNotice;
  final _otherDemand = TextEditingController(text: '0');
  final _otherNotes = TextEditingController();
  String? _reviewFingerprint;
  DwellingDesignOptions _designOptions = const DwellingDesignOptions();
  String? _designConfirmation;
  final Map<String, NeutralConnection> _neutralConnections = {};
  PanelSchedule? _panelAllocation;
  String? _panelAllocationSource, _cachedPlanSource;
  PanelSchedule? _cachedAllocation;
  DwellingConnectionPlan? _cachedPlan;
  DwellingConnectionPlan get _connectionPlan {
    final source = _currentFingerprint;
    final allocation =
        _panelAllocationSource == source ? _panelAllocation : null;
    if (_cachedPlan == null ||
        source != _cachedPlanSource ||
        !identical(allocation, _cachedAllocation)) {
      _cachedPlanSource = source;
      _cachedAllocation = allocation;
      _cachedPlan = DwellingConnectionPlan(
          general: _result!,
          appliances: _appliances,
          dryers: _dryers,
          cooking: _cooking,
          hvac: _hvac,
          panel: allocation);
    }
    return _cachedPlan!;
  }

  Map<String, NeutralConnection> get _resolvedConnections {
    if (_result == null) return {};
    final plan = _connectionPlan;
    final resolved = <String, NeutralConnection>{
      jsonEncode(['general', _area.text, _small.text, _laundry.text]):
          plan.generalFraction(_result!) == null
              ? NeutralConnection.unknown
              : NeutralConnection.planned,
      for (var i = 0; i < _appliances.length; i++)
        _loadKey('Fixed appliance', i, _appliances[i], HvacUse.both):
            plan.equipment(_appliances[i], 'fixed-$i'),
      if (_dryers.isNotEmpty) _dryerNeutralKey: plan.group(_dryers, 'dryer'),
      if (_cooking.isNotEmpty)
        _cookingNeutralKey:
            plan.group(_cooking.map((e) => e.load).toList(), 'cooking'),
      for (var i = 0; i < _hvac.length; i++)
        _loadKey('HVAC', i, _hvac[i].load, _hvac[i].use):
            plan.equipment(_hvac[i].load, 'hvac-$i'),
    };
    for (final load in _neutralLoads) {
      final manual = _neutralConnections[load.key];
      if (manual != null && load.connections.contains(manual)) {
        resolved[load.key] = manual;
      }
    }
    return resolved;
  }

  String get _designFingerprint => jsonEncode([
        _currentFingerprint,
        _designOptions.toJson(),
        for (final load in _neutralLoads)
          [
            load.key,
            (_resolvedConnections[load.key] ?? NeutralConnection.unknown).name,
            load.plannedLine1Fraction,
          ]
      ]);
  bool get _designConfirmed =>
      _reviewed &&
      (!_designOptions.calculateNeutral || _neutral?.pending == 0) &&
      _designConfirmation == _designFingerprint;
  String _loadKey(
          String group, int index, DwellingAppliance load, HvacUse use) =>
      jsonEncode([group, index, load.toJson(), use.name]);
  String get _dryerNeutralKey =>
      jsonEncode(['dryers', _dryers.map((l) => l.toJson()).toList()]);
  String get _cookingNeutralKey =>
      jsonEncode(['cooking', _cooking.map((l) => l.toJson()).toList()]);
  List<DwellingNeutralLoad> get _neutralLoads {
    if (_result == null) return [];
    final loads = <DwellingNeutralLoad>[
      DwellingNeutralLoad(
          key: jsonEncode(['general', _area.text, _small.text, _laundry.text]),
          label: 'General lighting, small-appliance & laundry circuits',
          va: _result!.demandVa,
          plannedLine1Fraction: _connectionPlan.generalFraction(_result!),
          allowDistributed: true),
      for (var i = 0; i < _appliances.length; i++)
        DwellingNeutralLoad(
            key: _loadKey('Fixed appliance', i, _appliances[i], HvacUse.both),
            label: '${_appliances[i].name} × ${_appliances[i].quantity}',
            plannedLine1Fraction:
                _connectionPlan.equipmentFraction('fixed-$i', _appliances[i]),
            va: _appliances[i].connectedVa *
                (_appliances[i].qualifies ? _applianceLoad.factor : 1)),
      if (_dryers.isNotEmpty)
        DwellingNeutralLoad(
            key: _dryerNeutralKey,
            label: 'Electric clothes dryers',
            plannedLine1Fraction:
                _connectionPlan.groupFraction(_dryers, 'dryer'),
            va: _dryerLoad.demandVa,
            sharedNeutralVa: _dryerLoad.demandVa * .7),
      if (_cooking.isNotEmpty)
        DwellingNeutralLoad(
            key: _cookingNeutralKey,
            label: 'Ranges, ovens & cooktops',
            plannedLine1Fraction: _connectionPlan.groupFraction(
                _cooking.map((e) => e.load).toList(), 'cooking'),
            va: _cookingLoad.demandVa,
            sharedNeutralVa: _cookingLoad.usesFullNameplateFallback
                ? _cookingLoad.demandVa
                : (_cookingLoad.demandVa - _smallCookingVa) * .7 +
                    _smallCookingVa),
      for (var i = 0; i < _hvac.length; i++)
        DwellingNeutralLoad(
            key: _loadKey('HVAC', i, _hvac[i].load, _hvac[i].use),
            label: _hvac[i].load.name,
            plannedLine1Fraction:
                _connectionPlan.equipmentFraction('hvac-$i', _hvac[i].load),
            va: _hvac[i].load.connectedVa,
            use: _hvac[i].use),
      if ((double.tryParse(_otherDemand.text) ?? 0) > 0)
        DwellingNeutralLoad(
            key: jsonEncode(['other', _otherDemand.text, _otherNotes.text]),
            label: 'Other calculated demand',
            va: double.parse(_otherDemand.text)),
    ];
    return loads;
  }

  double get _smallCookingVa => _cooking
      .where((l) => l.load.unitVa <= 1750)
      .fold(0.0, (sum, l) => sum + l.load.connectedVa);
  DwellingNeutral2023? get _neutral {
    final service = _service;
    if (service == null) return null;
    String source(String key) {
      for (var i = 0; i < _dryers.length; i++) {
        if (key == _loadKey('Dryer', i, _dryers[i], HvacUse.both)) {
          return _dryerNeutralKey;
        }
      }
      for (var i = 0; i < _cooking.length; i++) {
        if (key == _loadKey('Cooking', i, _cooking[i].load, HvacUse.both)) {
          return _cookingNeutralKey;
        }
      }
      return key;
    }

    double neutralAcFloor(HvacUse mode) {
      if (!service.usesCompleteAcComparisonFloor) return 0;
      if (mode == HvacUse.heating
          ? _hvacBase.heatingScenarioVa >= _hvacBase.coolingScenarioVa
          : _hvacBase.coolingScenarioVa >= _hvacBase.heatingScenarioVa) {
        return 0;
      }
      for (var i = 0; i < _hvac.length; i++) {
        final e = _hvac[i];
        if (e.use == mode &&
            (e.kind == HvacEquipmentKind.airConditioner ||
                e.kind == HvacEquipmentKind.heatPump) &&
            _resolvedConnections[_loadKey('HVAC', i, e.load, e.use)] !=
                NeutralConnection.lineToLine) {
          return mode == HvacUse.heating
              ? service.heatingMotorExtraVa
              : service.coolingMotorExtraVa;
        }
      }
      return 0;
    }

    return DwellingNeutral2023(
        loads: _neutralLoads,
        connections: _resolvedConnections,
        noncoincident: _noncoincident,
        heatingExtraVa: service.heatingMotorExtraVa,
        coolingExtraVa: service.coolingMotorExtraVa,
        heatingNeutralFloorVa: neutralAcFloor(HvacUse.heating),
        coolingNeutralFloorVa: neutralAcFloor(HvacUse.cooling),
        combinedExtraVa: service.largestMotor(null) * .25,
        motors: _motors.map((m) => DwellingNeutralMotor(
            sourceKey: source(m.sourceKey),
            va: m.va,
            volts: m.volts,
            use: _motorLoads[m.sourceKey]!.use)));
  }

  Map<String, ({String label, double unitVa, HvacUse use, bool hvacMotor})>
      get _motorLoads {
    final loads = <String,
        ({String label, double unitVa, HvacUse use, bool hvacMotor})>{};
    void add(String group, int index, DwellingAppliance load, HvacUse use,
        {bool hvacMotor = false}) {
      loads[_loadKey(group, index, load, use)] = (
        label: '$group: ${load.name}',
        unitVa: load.unitVa,
        use: use,
        hvacMotor: hvacMotor
      );
    }

    for (var i = 0; i < _appliances.length; i++) {
      add('Fixed appliance', i, _appliances[i], HvacUse.both);
    }
    for (var i = 0; i < _dryers.length; i++) {
      add('Dryer', i, _dryers[i], HvacUse.both);
    }
    for (var i = 0; i < _cooking.length; i++) {
      add('Cooking', i, _cooking[i].load, HvacUse.both);
    }
    for (var i = 0; i < _hvac.length; i++) {
      add('HVAC', i, _hvac[i].load, _hvac[i].use,
          hvacMotor: !_hvac[i].kind.resistive);
    }
    return loads;
  }

  List<String> get _motorIssues {
    final loads = _motorLoads;
    final issues = <String>[];
    for (final motor in _motors) {
      if (!loads.containsKey(motor.sourceKey)) {
        issues.add(
            '${motor.name}: its original load changed or was removed. Remove and relink this motor.');
      }
    }
    for (final load in loads.entries) {
      final motors = _motors.where((m) => m.sourceKey == load.key);
      if (load.value.hvacMotor && motors.isEmpty) {
        issues.add(
            '${load.value.label}: identify its largest individual motor/compressor.');
      }
      if (motors.fold(0.0, (sum, m) => sum + m.va) > load.value.unitVa + .01) {
        issues.add(
            '${load.value.label}: motor components exceed the unit input load. Check ratings and avoid duplicate components.');
      }
    }
    if ([_motorName, _motorAmps, _motorVolts]
        .any((c) => c.text.trim().isNotEmpty)) {
      issues.add(
          'Add the motor being entered to the review list, or clear its fields.');
    }
    return issues;
  }

  DwellingServiceDemand2023? get _service {
    return _calculateService();
  }

  DwellingServiceDemand2023? _calculateService({bool runningSubtotal = false}) {
    if (_result == null || (!runningSubtotal && _motorIssues.isNotEmpty)) {
      return null;
    }
    final other = double.tryParse(_otherDemand.text.trim());
    if (other == null ||
        other < 0 ||
        !other.isFinite ||
        (other > 0 && _otherNotes.text.trim().isEmpty)) {
      return null;
    }
    try {
      return DwellingServiceDemand2023(
          commonVa: _result!.demandVa +
              _applianceLoad.demandVa +
              _dryerLoad.demandVa +
              _cookingLoad.demandVa,
          hvac: _hvacBase,
          otherDemandVa: other,
          motors: _motors.where((motor) {
            final source = _motorLoads[motor.sourceKey];
            if (source == null) return false;
            final allocated = _motors
                .where((m) => m.sourceKey == motor.sourceKey)
                .fold(0.0, (sum, m) => sum + m.va);
            return allocated <= source.unitVa + .01;
          }).map((m) => DwellingMotorInMode(
              va: m.va, use: _motorLoads[m.sourceKey]!.use)));
    } on ArgumentError {
      return null;
    }
  }

  String get _currentFingerprint => jsonEncode([
        _area.text,
        _small.text,
        _laundry.text,
        _practice,
        _appliances.map((e) => e.toJson()).toList(),
        _dryers.map((e) => e.toJson()).toList(),
        _cooking.map((e) => e.toJson()).toList(),
        _hvac.map((e) => e.toJson()).toList(),
        _noncoincident,
        _motors.map((m) => m.toJson()).toList(),
        _otherDemand.text,
        _otherNotes.text
      ]);
  bool get _reviewed =>
      _service != null && _reviewFingerprint == _currentFingerprint;
  void _clearMotorDraft() {
    _motorName.clear();
    _motorAmps.clear();
    _motorVolts.clear();
    _motorIncluded = false;
    _motorAssumed = false;
    _motorSource = dwellingMotorCurrentBases.first;
    _selectedMotorLoad = null;
  }

  void _addMotor() {
    final sourceKey = _effectiveMotorLoad;
    final load = _motorLoads[sourceKey];
    if (load == null) {
      _message('Pick the appliance or HVAC unit that contains this motor.');
      return;
    }
    if (!_motorReady) {
      _message('Enter the motor name, motor amps and voltage.');
      return;
    }
    if (!_motorIncluded) {
      _message(
          'Confirm that this motor is part of the equipment selected above.');
      return;
    }
    final used = _motors
        .where((m) => m.sourceKey == sourceKey)
        .fold(0.0, (sum, m) => sum + m.va);
    if (used + _motor!.baseVa > load.unitVa + .01) {
      _message(
          'Motor components exceed this unit’s input load. Check the ratings.');
      return;
    }
    setState(() {
      _motors.add(DwellingMotorComponent(
          name: _motorName.text.trim(),
          sourceKey: sourceKey!,
          amps: _motor!.amps,
          volts: _motor!.volts,
          currentBasis: _motorSource,
          assumed: _motorAssumed));
      _clearMotorDraft();
    });
  }

  void _addPracticeMotors() {
    final missing = _motorLoads.entries
        .where((source) =>
            source.value.hvacMotor &&
            !_motors.any((m) => m.sourceKey == source.key))
        .toList();
    if (missing.isEmpty) {
      setState(() {
        if (_motorAssumed) _clearMotorDraft();
        _practiceMotorNotice =
            'Examples already cover the entered HVAC equipment. Add equipment first if none is entered.';
      });
      return;
    }
    try {
      final examples = missing
          .map((source) => DwellingMotorComponent(
              name: 'Practice motor • ${source.value.label}',
              sourceKey: source.key,
              amps: source.value.unitVa / 240,
              volts: 240,
              currentBasis: dwellingMotorCurrentBases.last,
              assumed: true))
          .toList();
      setState(() {
        _practice = true;
        _motors.addAll(examples);
        _clearMotorDraft();
        _practiceMotorNotice =
            '${examples.length} assumed motor ${examples.length == 1 ? "example" : "examples"} added and linked.';
      });
    } on ArgumentError {
      _message('Check the equipment ratings before adding motor examples.');
      return;
    }
  }

  void _handleBack() {
    _save(quiet: true);
    if (_open >= 0) {
      final previous = _open;
      _showSection(-1);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _sectionKeys[previous].currentContext;
        if (mounted && _open < 0 && target != null) {
          Scrollable.ensureVisible(target,
              alignment: .2, duration: const Duration(milliseconds: 200));
        }
      });
    } else {
      Navigator.maybePop(context);
    }
  }

  DwellingMotorAllowance? get _motor {
    try {
      return DwellingMotorAllowance(
          amps: double.tryParse(_motorAmps.text) ?? 0,
          volts: double.tryParse(_motorVolts.text) ?? 0);
    } on ArgumentError {
      return null;
    }
  }

  bool get _motorReady => _motor != null && _motorName.text.trim().isNotEmpty;
  DwellingHvacBase2023 get _hvacBase =>
      DwellingHvacBase2023(_hvac, noncoincidentConfirmed: _noncoincident);
  DwellingCookingLoad2023 get _cookingLoad => DwellingCookingLoad2023(_cooking);
  Iterable<DwellingAppliance> get _allEntries => [
        ..._appliances,
        ..._dryers,
        ..._cooking.map((e) => e.load),
        ..._hvac.map((e) => e.load)
      ];
  DwellingDryerLoad2023 get _dryerLoad => DwellingDryerLoad2023(_dryers);
  final _scroll = ScrollController();
  DwellingApplianceLoad2023 get _applianceLoad =>
      DwellingApplianceLoad2023(_appliances);
  bool get _hasAssumptions =>
      _practice ||
      _motorAssumed ||
      _motors.any((m) => m.assumed) ||
      _allEntries.any((e) => e.assumed);

  @override
  void initState() {
    super.initState();
    for (final controller in [
      _area,
      _small,
      _laundry,
      _motorName,
      _motorAmps,
      _motorVolts,
      _otherDemand,
      _otherNotes
    ]) {
      controller.addListener(_changed);
    }
    _read();
  }

  void _changed() {
    if (mounted) setState(() {});
    _scheduleSave();
  }

  void _scheduleSave() {
    if (_loading) return;
    _autosaveTimer?.cancel();
    _autosaveTimer =
        Timer(const Duration(milliseconds: 400), () => _save(quiet: true));
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    _scroll.dispose();
    for (final controller in [
      _area,
      _small,
      _laundry,
      _motorName,
      _motorAmps,
      _motorVolts,
      _otherDemand,
      _otherNotes
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _read() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw != null) {
        final data = jsonDecode(raw) as Map;
        if (data['version'] != 1 &&
            data['version'] != 2 &&
            data['version'] != 3 &&
            data['version'] != 4 &&
            data['version'] != 5 &&
            data['version'] != 6 &&
            data['version'] != 7 &&
            data['version'] != 8 &&
            data['version'] != 9 &&
            data['version'] != 10) {
          throw const FormatException();
        }
        final area = data['area'] as String;
        final small = data['small'] as String;
        final laundry = data['laundry'] as String;
        final practice = data['practice'] as bool;
        final appliances = data['version'] == 1
            ? <DwellingAppliance>[]
            : (data['appliances'] as List)
                .map((e) => DwellingAppliance.fromJson(
                    Map<String, dynamic>.from(e as Map)))
                .toList();
        DwellingApplianceLoad2023(appliances);
        final dryers = (data['version'] as int) >= 3
            ? (data['dryers'] as List)
                .map((e) => DwellingAppliance.fromJson(
                    Map<String, dynamic>.from(e as Map)))
                .toList()
            : <DwellingAppliance>[];
        DwellingDryerLoad2023(dryers);
        final cooking = (data['version'] as int) >= 4
            ? (data['cooking'] as List)
                .map((e) => DwellingCookingAppliance.fromJson(
                    Map<String, dynamic>.from(e as Map)))
                .toList()
            : <DwellingCookingAppliance>[];
        DwellingCookingLoad2023(cooking);
        final hvac = (data['version'] as int) >= 5
            ? (data['hvac'] as List)
                .map((e) => DwellingHvacEntry.fromJson(
                    Map<String, dynamic>.from(e as Map)))
                .toList()
            : <DwellingHvacEntry>[];
        final noncoincident = (data['version'] as int) >= 5
            ? data['noncoincident'] as bool
            : true;
        DwellingHvacBase2023(hvac, noncoincidentConfirmed: noncoincident);
        final motor = (data['version'] as int) >= 6
            ? Map<String, dynamic>.from(data['motor'] as Map)
            : null;
        final motorName = motor?['name'] as String? ?? '';
        final motorAmps = motor?['amps'] as String? ?? '';
        final motorVolts = motor?['volts'] as String? ?? '';
        final motorSource = motor?['source'] as String? ??
            'Motor FLC selected under Article 430';
        final motorAssumed = motor?['assumed'] as bool? ?? false;
        if (!dwellingMotorCurrentBases.contains(motorSource)) {
          throw const FormatException();
        }
        final motors = (data['version'] as int) >= 7
            ? (data['motors'] as List)
                .map((m) => DwellingMotorComponent.fromJson(
                    Map<String, dynamic>.from(m as Map)))
                .toList()
            : <DwellingMotorComponent>[];
        final otherDemand =
            (data['version'] as int) >= 7 ? data['otherDemand'] as String : '0';
        final otherNotes =
            (data['version'] as int) >= 7 ? data['otherNotes'] as String : '';
        final reviewFingerprint = (data['version'] as int) >= 7
            ? data['reviewFingerprint'] as String?
            : null;
        final designOptions = (data['version'] as int) >= 8
            ? DwellingDesignOptions.fromJson(
                    Map<String, dynamic>.from(data['designOptions'] as Map))
                .copyWith(
                    path: DwellingWirePath.service,
                    calculateNeutral:
                        (data['version'] as int) < 10 ? true : null,
                    neutralCurrent: '',
                    highestLeg: '')
            : const DwellingDesignOptions();
        final designConfirmation = data['version'] == 10
            ? data['designConfirmation'] as String?
            : null;
        final neutralConnections = (data['version'] as int) >= 9
            ? (data['neutralConnections'] as Map).map((key, value) => MapEntry(
                key as String,
                NeutralConnection.values.byName(value as String)))
            : <String, NeutralConnection>{};
        if (!mounted) return;
        _area.text = area;
        _small.text = small;
        _laundry.text = laundry;
        _practice = practice;
        _appliances.addAll(appliances);
        _dryers.addAll(dryers);
        _cooking.addAll(cooking);
        _hvac.addAll(hvac);
        _noncoincident = noncoincident;
        _motorName.text = motorName;
        _motorAmps.text = motorAmps;
        _motorVolts.text = motorVolts;
        _motorSource = motorSource;
        // The manual source selection is not persisted. Reconfirm it after
        // reopening rather than applying a saved confirmation to another unit.
        _motorIncluded = false;
        _motorAssumed = motorAssumed;
        _motors.addAll(motors);
        _otherDemand.text = otherDemand;
        _otherNotes.text = otherNotes;
        _reviewFingerprint = reviewFingerprint;
        _designOptions = designOptions;
        _designConfirmation = designConfirmation;
        // Reuse the same saved allocation that the panel screen will display.
        // A damaged panel record must not prevent reopening the load worksheet.
        try {
          final rawPanel = (await SharedPreferences.getInstance())
              .getString('dwelling_panel_schedule_v1');
          if (rawPanel != null) {
            final j = jsonDecode(rawPanel) as Map;
            if (j['version'] == 1) {
              final panel =
                  PanelSchedule(spaces: j['spaces'] as int, circuits: [
                for (final c in j['circuits'] as List)
                  PanelCircuit.fromJson(Map<String, dynamic>.from(c as Map))
              ]);
              final source = j['source'] as String;
              final baseline = j['sourceCircuits'] is List
                  ? [
                      for (final c in j['sourceCircuits'] as List)
                        PanelCircuit.fromJson(
                            Map<String, dynamic>.from(c as Map))
                    ]
                  : panelSeedsFromFingerprint(source);
              final seeds = panelSeedsFromFingerprint(_currentFingerprint);
              if (baseline != null && seeds != null) {
                _panelAllocation = refreshPanelSource(panel, baseline, seeds,
                    legacy: j['sourceCircuits'] == null);
                _panelAllocationSource = _currentFingerprint;
              } else if (source == _currentFingerprint) {
                _panelAllocation = panel.autoBalance();
                _panelAllocationSource = source;
              }
            }
          }
        } catch (_) {
          /* Keep the new automatic plan when saved panel is invalid. */
        }
        for (final load in _neutralLoads) {
          final connection = neutralConnections[load.key];
          if (connection != null && load.connections.contains(connection)) {
            _neutralConnections[load.key] = connection;
          }
        }
      }
    } catch (_) {
      if (mounted) {
        _message(
            'Could not reopen saved progress. The saved record was not changed.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save({bool quiet = false}) async {
    if (_loading || (_saving && !quiet)) return;
    _autosaveTimer?.cancel();
    if (_result == null ||
        !(_result!.demandVa +
                _applianceLoad.demandVa +
                _dryerLoad.demandVa +
                _cookingLoad.demandVa +
                _hvacBase.baseVa)
            .isFinite) {
      if (quiet) return;
      setState(() => _open = 0);
      _message('Enter valid floor area and circuit counts before saving.');
      return;
    }
    if (!quiet) setState(() => _saving = true);
    try {
      // Capture now; queued older writes must never overwrite newer equipment.
      final raw = jsonEncode({
        'version': 10,
        'neutralConnections': {
          for (final load in _neutralLoads)
            if (_neutralConnections.containsKey(load.key))
              load.key: _neutralConnections[load.key]!.name
        },
        'designOptions': _designOptions.toJson(),
        'designConfirmation': _designConfirmed ? _designConfirmation : null,
        'area': _area.text.trim(),
        'small': _small.text.trim(),
        'laundry': _laundry.text.trim(),
        'practice': _practice,
        'appliances': _appliances.map((e) => e.toJson()).toList(),
        'dryers': _dryers.map((e) => e.toJson()).toList(),
        'cooking': _cooking.map((e) => e.toJson()).toList(),
        'hvac': _hvac.map((e) => e.toJson()).toList(),
        'noncoincident': _noncoincident,
        'motors': _motors.map((m) => m.toJson()).toList(),
        'otherDemand': _otherDemand.text,
        'otherNotes': _otherNotes.text,
        'reviewFingerprint': _reviewed ? _reviewFingerprint : null,
        'motor': {
          'name': _motorName.text.trim(),
          'amps': _motorAmps.text.trim(),
          'volts': _motorVolts.text.trim(),
          'source': _motorSource,
          'included': _motorIncluded,
          'assumed': _motorAssumed
        },
      });
      final write = _writes.then((_) async {
        final saved =
            await (await SharedPreferences.getInstance()).setString(_key, raw);
        if (!saved) throw StateError('Save failed');
      });
      _writes = write.catchError((Object _) {});
      await write;
      if (mounted && !quiet) {
        _message('Worksheet progress saved on this phone.');
      }
    } catch (_) {
      if (mounted) _message('Could not save worksheet progress.');
    } finally {
      if (mounted && !quiet) setState(() => _saving = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _removeSaved(VoidCallback remove) {
    setState(remove);
    _save(quiet: true);
  }

  DwellingAppliance _equipmentForEditing(String key, DwellingAppliance load) {
    if (load.motorAmps != null) return load;
    final motors = _motors.where((m) => m.sourceKey == key).toList()
      ..sort((a, b) => b.va.compareTo(a.va));
    if (motors.isEmpty) return load;
    final motor = motors.first;
    return DwellingAppliance(
        name: load.name,
        unitVa: load.unitVa,
        quantity: load.quantity,
        qualifies: load.qualifies,
        neutralUse: load.neutralUse,
        assumed: load.assumed || motor.assumed,
        nameplate: load.nameplate,
        motorAmps: motor.amps,
        motorVolts: motor.volts);
  }

  void _useEquipmentMotor(
      String group, int index, DwellingAppliance load, HvacUse use,
      {String? oldKey, bool compressor = false}) {
    if (load.motorAmps == null || load.motorVolts == null) {
      if (oldKey != null) _motors.removeWhere((m) => m.sourceKey == oldKey);
      return;
    }
    final key = _loadKey(group, index, load, use);
    _motors.removeWhere((m) => m.sourceKey == oldKey || m.sourceKey == key);
    _motors.add(DwellingMotorComponent(
        name: '${load.name} ${compressor ? "compressor" : "motor"}',
        sourceKey: key,
        amps: load.motorAmps!,
        volts: load.motorVolts!,
        currentBasis: dwellingMotorCurrentBases[compressor ? 1 : 0],
        assumed: load.assumed));
  }

  Future<void> _editAppliance(
      [int? index, DwellingApplianceChoice? choice, bool dryer = false]) async {
    final entries = dryer ? _dryers : _appliances;
    final group = dryer ? 'Dryer' : 'Fixed appliance';
    final oldKey = index == null
        ? null
        : _loadKey(group, index, entries[index], HvacUse.both);
    final entry = await showDialog<DwellingAppliance>(
        context: context,
        builder: (_) => DwellingApplianceDialog(
            existing: index == null
                ? null
                : _equipmentForEditing(oldKey!, entries[index]),
            electricDryer: dryer,
            choice: choice,
            practice: _practice));
    if (!mounted || entry == null) return;
    final proposed = [...entries];
    if (index == null) {
      proposed.add(entry);
    } else {
      proposed[index] = entry;
    }
    try {
      final total = (dryer
          ? DwellingDryerLoad2023(proposed).demandVa + _applianceLoad.demandVa
          : DwellingApplianceLoad2023(proposed).demandVa + _dryerLoad.demandVa);
      if (!(total +
              _cookingLoad.demandVa +
              _hvacBase.baseVa +
              (_result?.demandVa ?? 0))
          .isFinite) {
        throw ArgumentError();
      }
    } on ArgumentError {
      _message('The total is too large. Check appliance ratings.');
      return;
    }
    setState(() {
      entries
        ..clear()
        ..addAll(proposed);
      _useEquipmentMotor(
          group, index ?? proposed.length - 1, entry, HvacUse.both,
          oldKey: oldKey);
    });
    await _save(quiet: true);
  }

  void _backToInputs() {
    setState(() => _open = 0);
    if (_scroll.hasClients) {
      _scroll.animateTo(0,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    }
  }

  Future<void> _editCooking(CookingEquipmentKind kind, [int? index]) async {
    final load = await showDialog<DwellingAppliance>(
        context: context,
        builder: (_) => DwellingApplianceDialog(
            existing: index == null ? null : _cooking[index].load,
            cookingKind: kind,
            choice: DwellingApplianceChoice(kind.label, kind.practiceVa),
            practice: _practice));
    if (!mounted || load == null) return;
    final entry = DwellingCookingAppliance(kind: kind, load: load);
    final proposed = [..._cooking];
    if (index == null) {
      proposed.add(entry);
    } else {
      proposed[index] = entry;
    }
    try {
      final total = DwellingCookingLoad2023(proposed).demandVa +
          _applianceLoad.demandVa +
          _dryerLoad.demandVa +
          _hvacBase.baseVa +
          (_result?.demandVa ?? 0);
      if (!total.isFinite) throw ArgumentError();
    } on ArgumentError {
      _message(
          'The cooking total is too large. Check the rating and quantity.');
      return;
    }
    setState(() {
      _cooking
        ..clear()
        ..addAll(proposed);
    });
    await _save(quiet: true);
  }

  Future<void> _editHvac(HvacEquipmentKind kind, [int? index]) async {
    final oldKey = index == null
        ? null
        : _loadKey('HVAC', index, _hvac[index].load, _hvac[index].use);
    final load = await showDialog<DwellingAppliance>(
        context: context,
        builder: (_) => DwellingApplianceDialog(
            existing: index == null
                ? null
                : _equipmentForEditing(oldKey!, _hvac[index].load),
            hvacKind: kind,
            choice: DwellingApplianceChoice(kind.label, kind.practiceVa),
            practice: _practice));
    if (!mounted || load == null) return;
    final entry = DwellingHvacEntry(
        kind: kind,
        use: index == null ? kind.defaultUse : _hvac[index].use,
        load: load);
    final proposed = [..._hvac];
    if (index == null) {
      proposed.add(entry);
    } else {
      proposed[index] = entry;
    }
    try {
      final total =
          DwellingHvacBase2023(proposed, noncoincidentConfirmed: _noncoincident)
                  .baseVa +
              _applianceLoad.demandVa +
              _dryerLoad.demandVa +
              _cookingLoad.demandVa +
              (_result?.demandVa ?? 0);
      if (!total.isFinite) throw ArgumentError();
    } on ArgumentError {
      _message('The HVAC total is too large. Check input ratings.');
      return;
    }
    setState(() {
      _hvac
        ..clear()
        ..addAll(proposed);
      _useEquipmentMotor('HVAC', index ?? proposed.length - 1, load, entry.use,
          oldKey: oldKey,
          compressor: kind == HvacEquipmentKind.heatPump ||
              kind == HvacEquipmentKind.airConditioner);
    });
    await _save(quiet: true);
  }

  Widget _applianceChoice(DwellingApplianceChoice choice) {
    final index = _appliances
        .indexWhere((e) => e.name.toLowerCase() == choice.name.toLowerCase());
    final selected = index >= 0;
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(choice.name),
      subtitle: Text(selected
          ? '${_appliances[index].quantity} × ${_number(_appliances[index].unitVa)} VA${_nameplateSummary(_appliances[index])}${_appliances[index].assumed ? " • Assumed" : ""}'
          : _practice
              ? 'Practice suggestion: ${_number(choice.exampleVa)} VA'
              : 'Enter nameplate load'),
      value: selected,
      secondary: selected
          ? IconButton(
              tooltip: 'Edit ${choice.name}',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editAppliance(index))
          : null,
      onChanged: (value) {
        if (value == true) {
          _editAppliance(null, choice);
        } else if (selected) {
          setState(() => _appliances.removeAt(index));
          _save(quiet: true);
        }
      },
    );
  }

  DwellingGeneralLoad2023? get _result {
    final area = double.tryParse(_area.text.trim());
    final small = int.tryParse(_small.text.trim());
    final laundry = int.tryParse(_laundry.text.trim());
    if (area == null || small == null || laundry == null) return null;
    try {
      return DwellingGeneralLoad2023(
          areaSquareFeet: area,
          smallApplianceCircuits: small,
          laundryCircuits: laundry);
    } catch (_) {
      return null;
    }
  }

  String _number(double value) =>
      value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

  String _nameplateSummary(DwellingAppliance entry) {
    final rating = entry.nameplate;
    if (rating == null || rating.basis == ApplianceRatingBasis.va) return '';
    if (rating.basis == ApplianceRatingBasis.kva) {
      return ' • From ${_number(rating.value)} kVA × 1,000';
    }
    if (rating.usesWorksheetAssumption) {
      return ' • ${_number(rating.value)} input ${rating.unitLabel} • W = VA worksheet assumption';
    }
    return rating.basis == ApplianceRatingBasis.amps
        ? ' • From ${_number(rating.value)} A × ${_number(rating.volts!)} V'
        : ' • From ${_number(rating.value)} ${rating.unitLabel}${rating.basis == ApplianceRatingBasis.kilowatts ? " × 1,000" : ""} ÷ ${_number(rating.powerFactor!)} PF';
  }

  Widget _input(String label, TextEditingController controller,
          {int? minimum}) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: JobInputField(
              controller: controller,
              kind: JobKeypadKind.number,
              textStyle: const TextStyle(fontSize: 20),
              decoration: InputDecoration(
                  labelText: label, border: const OutlineInputBorder()),
              validator: (text) {
                if (minimum != null) {
                  final count = int.tryParse(text?.trim() ?? '');
                  return count == null || count < minimum
                      ? 'Enter a whole number of $minimum or more'
                      : null;
                }
                final area = double.tryParse(text?.trim() ?? '');
                return area == null ||
                        !area.isFinite ||
                        area <= 0 ||
                        !(area * 3 + 4500).isFinite
                    ? 'Enter a positive floor area'
                    : null;
              }));

  Widget _line(String label, double value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 8),
        Flexible(
            child: Text('${_number(value)} VA',
                textAlign: TextAlign.right,
                style: const TextStyle(fontWeight: FontWeight.bold))),
      ]));

  Widget _action(String label, VoidCallback onPressed,
          {IconData? icon, bool highlight = false}) =>
      Container(
        width: double.infinity,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: const LinearGradient(colors: [
              Color(0xFF4D4D52),
              Color(0xFF3A3A3F),
              Color(0xFF2C2C30)
            ])),
        child: OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: Colors.white,
                side: BorderSide(
                    color: highlight
                        ? const Color(0xFF4CAF50)
                        : const Color(0xFFC0C0C0),
                    width: highlight ? 2 : 1.4),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                textStyle:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Icon(icon), const SizedBox(width: 8)],
              Flexible(child: Text(label, textAlign: TextAlign.center))
            ])),
      );

  Widget _stageFooter(int current) {
    const labels = [
      'FIXED APPLIANCES',
      'ELECTRIC CLOTHES DRYERS',
      'RANGES, OVENS & COOKTOPS',
      'HEATING & AIR CONDITIONING',
      'MOTOR CHECK',
      'LOAD WORKSHEET'
    ];
    void go(int destination) {
      if (current == 0 && !(_form.currentState?.validate() ?? false)) return;
      if (_result == null) {
        _backToInputs();
        _message('Enter floor area and required circuit counts first.');
        return;
      }
      _showSection(destination);
    }

    return Column(children: [
      _action('NEXT: ${labels[current]}', () => go(current + 1),
          icon: Icons.arrow_forward,
          highlight: _result != null && (current != 5 || _motorIssues.isEmpty)),
      const SizedBox(height: 12),
      _action(
          current == 0 ? 'VIEW WORKSHEET' : 'REVIEW WORKSHEET', () => go(6)),
    ]);
  }

  Widget _section(int index, String title, List<Widget> children,
      {VoidCallback? onOpen}) {
    final expanded = _open == index;
    final radius = BorderRadius.circular(8);
    return Container(
      key: _sectionKeys[index],
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF171717),
        borderRadius: radius,
      ),
      foregroundDecoration: BoxDecoration(
        border: Border.all(
            color: expanded ? const Color(0xFFE53935) : const Color(0xFFC0C0C0),
            width: 1.4),
        borderRadius: radius,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
                borderRadius: radius,
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0xFF4D4D52),
                    Color(0xFF3A3A3F),
                    Color(0xFF2C2C30)
                  ],
                )),
            child: Semantics(
              button: true,
              expanded: onOpen == null ? expanded : null,
              child: InkWell(
                borderRadius: radius,
                onTap: onOpen ?? () => _showSection(expanded ? -1 : index),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                  child: Row(children: [
                    Icon(
                        [
                          Icons.tune,
                          Icons.kitchen_outlined,
                          Icons.local_laundry_service_outlined,
                          Icons.soup_kitchen_outlined,
                          Icons.thermostat_outlined,
                          Icons.settings_outlined,
                          Icons.receipt_long_outlined,
                          Icons.assessment_outlined,
                          Icons.electrical_services,
                          Icons.view_module_outlined,
                        ][index],
                        color: const Color(0xFFE53935)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(title,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                                letterSpacing: .3))),
                    const SizedBox(width: 8),
                    Icon(
                        onOpen != null
                            ? Icons.chevron_right
                            : expanded
                                ? Icons.expand_less
                                : Icons.expand_more,
                        color: const Color(0xFFD0D0D0)),
                  ]),
                ),
              ),
            ),
          ),
        ),
        if (expanded)
          Material(
            key: ValueKey('dwelling-section-$index'),
            type: MaterialType.transparency,
            child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(children: children)),
          ),
      ]),
    );
  }

  List<Widget> _resultWidgets() {
    final service = _service ?? _calculateService(runningSubtotal: true);
    final motorPending = _motorIssues.isNotEmpty;
    return [
      const Text(
          '2023 standard method • Single-family dwelling\nSupply: 120/240 V, single phase',
          style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      if (service != null) ...[
        DwellingResultGrid(children: [
          DwellingResultCard(
              title: motorPending
                  ? 'RUNNING SUBTOTAL • MOTOR REVIEW INCOMPLETE'
                  : 'TOTAL CALCULATED DEMAND',
              value: '${_number(service.demandVa)} VA',
              large: true),
          DwellingResultCard(
              title: 'CALCULATED CURRENT',
              value: '${_number(service.equivalentAmps240)} A',
              subtitle: 'At 240 V • single-phase equivalent',
              large: true),
        ]),
        if (_reviewed)
          DwellingResultCard(
              title: 'LOAD-BASED SERVICE RATING',
              value: service.loadBasedServiceRating == null
                  ? 'Above 400 A'
                  : '${service.loadBasedServiceRating} A',
              subtitle:
                  'Next listed rating with a 100 A dwelling service minimum. Select installation conditions below for breaker and wire sizes.',
              color: const Color(0xFFE53935),
              large: true),
        const SizedBox(height: 12),
        if (motorPending)
          const Text(
              'This subtotal includes entered loads and valid saved motor allowances only. Missing motors and unfinished motor fields are not included. Service rating is withheld until the motor check is complete.',
              style: TextStyle(color: Colors.orange)),
        if (_hasAssumptions)
          const Text('PRACTICE / ASSUMED INPUTS',
              style:
                  TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
      ],
      ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.fromLTRB(8, 24, 8, 12),
          title: const Text('Other equipment (optional)'),
          subtitle:
              Text('${_otherDemand.text} VA additional calculated demand'),
          children: [
            JobInputField(
                controller: _otherDemand,
                kind: JobKeypadKind.number,
                decoration: const InputDecoration(
                    labelText: 'Additional demand (VA)',
                    border: OutlineInputBorder())),
            const SizedBox(height: 12),
            JobInputField(
                controller: _otherNotes,
                kind: JobKeypadKind.text,
                decoration: const InputDecoration(
                    labelText: 'Calculation / notes',
                    border: OutlineInputBorder())),
            const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                    'Examples: EV charging, a pool or spa, or equipment in an outbuilding. Leave at 0 if none applies. Otherwise enter demand already calculated under the applicable rules, including required continuous-load and motor allowances. These special rules are not calculated here. Do not count the same equipment twice.')),
          ]),
      if (_result == null)
        const Text('Enter valid floor area and circuit counts.'),
      for (final issue in _motorIssues)
        Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(issue, style: const TextStyle(color: Colors.orange))),
      if (_motorIssues.isNotEmpty)
        _action('OPEN MOTOR CHECK', () => _showSection(5)),
      if (service == null && _motorIssues.isEmpty && _result != null)
        const Text(
            'Enter a finite, nonnegative other-demand value and describe any nonzero amount. Check for excessive totals.',
            style: TextStyle(color: Colors.orange)),
      if (service != null) ...[
        if (service.usesCompleteAcComparisonFloor)
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                  '2023 noncoincident A/C check: the smaller mode uses a conservative complete-unit A/C comparison floor. This can exceed a component-only motor calculation; review equipment details before final sizing.',
                  style: TextStyle(color: Colors.orange))),
        DwellingResultGrid(children: [
          DwellingResultCard(
              title: 'GENERAL LOAD DEMAND',
              value: '${_number(_result!.demandVa)} VA'),
          DwellingResultCard(
              title: 'FIXED APPLIANCES',
              value: '${_number(_applianceLoad.demandVa)} VA'),
          DwellingResultCard(
              title: 'ELECTRIC DRYERS',
              value: '${_number(_dryerLoad.demandVa)} VA'),
          DwellingResultCard(
              title: 'HOUSEHOLD COOKING',
              value: '${_number(_cookingLoad.demandVa)} VA'),
          DwellingResultCard(
              title: 'HVAC BASE DEMAND',
              value: '${_number(_hvacBase.baseVa)} VA'),
          DwellingResultCard(
              title: 'MOTOR / MODE ADJUSTMENT',
              value:
                  '${_number(service.equipmentWithMotorVa - _hvacBase.baseVa)} VA',
              subtitle: 'Additional demand after operating-case comparison'),
          DwellingResultCard(
              title: 'OTHER CALCULATED DEMAND',
              value: '${_number(service.otherDemandVa)} VA'),
        ]),
        if (_allEntries
            .any((e) => e.nameplate?.usesWorksheetAssumption ?? false))
          const Text(
              'Includes the labeled W = VA worksheet assumption; not a measurement of operating current.'),
        if (_cookingLoad.usesFullNameplateFallback)
          const Text(
              'Cooking uses a full-nameplate fallback for an unsupported combination; this can overstate the required service demand.',
              style: TextStyle(color: Colors.orange)),
        if (!motorPending)
          CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Load and motor review complete'),
              subtitle: const Text(
                  'All loads and motor ratings checked; heating/cooling operation matches this job.'),
              value: _reviewed,
              onChanged: (value) => setState(() => _reviewFingerprint =
                  value == true ? _currentFingerprint : null)),
        if (!_reviewed && !motorPending)
          const Text(
              'Complete the review to show a load-based service rating. Editing loads requires a new review.',
              style: TextStyle(color: Colors.orange)),
        const SizedBox(height: 12),
        const Text(
            'Continue to Breaker & Wire Sizes for the proposed main, hot wires, calculated neutral and grounding electrode conductor. The app reuses your equipment connections and planned circuit layout.'),
        const SizedBox(height: 12),
        _action('SIZE BREAKER & WIRES', () => _showSection(8)),
      ],
      const SizedBox(height: 12),
      _action('BACK TO WORKSHEET', () => _showSection(6)),
      if (_result != null) ...[
        const SizedBox(height: 12),
        _action('START PANEL SCHEDULE', _openPanelSchedule),
      ],
    ];
  }

  Future<void> _editNeutralEquipment(String key) async {
    for (var i = 0; i < _appliances.length; i++) {
      if (key == _loadKey('Fixed appliance', i, _appliances[i], HvacUse.both)) {
        await _editAppliance(i);
        return;
      }
    }
    for (var i = 0; i < _hvac.length; i++) {
      if (key == _loadKey('HVAC', i, _hvac[i].load, _hvac[i].use)) {
        await _editHvac(_hvac[i].kind, i);
        return;
      }
    }
    if (key == _dryerNeutralKey) {
      for (var i = 0; i < _dryers.length; i++) {
        if (_connectionPlan.equipment(_dryers[i], 'dryer-$i',
                cookingOrDryer: true) ==
            NeutralConnection.unknown) {
          await _editAppliance(i, null, true);
          return;
        }
      }
    }
    if (key == _cookingNeutralKey) {
      for (var i = 0; i < _cooking.length; i++) {
        if (_connectionPlan.equipment(_cooking[i].load, 'cooking-$i',
                cookingOrDryer: true) ==
            NeutralConnection.unknown) {
          await _editCooking(_cooking[i].kind, i);
          return;
        }
      }
    }
    _message('Review this load in Advanced connection overrides.');
  }

  Future<void> _openPanelSchedule() async {
    if (_result == null) {
      _backToInputs();
      _message('Enter floor area and required circuit counts first.');
      return;
    }
    await _save(quiet: true);
    if (!mounted || _result == null) return;
    final source = _currentFingerprint;
    final edit = await Navigator.push<String>(
        context,
        MaterialPageRoute<String>(
            builder: (_) => PanelScheduleScreen(
                seeds: dwellingPanelSeeds(
                    general: _result!,
                    appliances: _appliances,
                    dryers: _dryers,
                    cooking: _cooking,
                    hvac: _hvac),
                sourceFingerprint: _currentFingerprint,
                onAllocationChanged: (panel) {
                  if (!mounted || source != _currentFingerprint) return;
                  setState(() {
                    _panelAllocation = panel;
                    _panelAllocationSource = source;
                  });
                },
                serviceDemandVa: _service?.demandVa)));
    if (!mounted || edit == null) return;
    final match = RegExp(r'^(fixed|dryer|cooking|hvac)-(\d+)').firstMatch(edit);
    if (match == null) return;
    final i = int.parse(match[2]!);
    switch (match[1]) {
      case 'fixed':
        await _editAppliance(i);
      case 'dryer':
        await _editAppliance(i, null, true);
      case 'cooking':
        await _editCooking(_cooking[i].kind, i);
      case 'hvac':
        await _editHvac(_hvac[i].kind, i);
    }
    if (mounted) await _openPanelSchedule();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Theme(
        data: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: Colors.black,
            dividerColor: Colors.transparent,
            colorScheme: const ColorScheme.dark(
                primary: Color(0xFFE53935), secondary: Color(0xFFC0C0C0))),
        child: PopScope(
            canPop: _open < 0,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _handleBack();
            },
            child: Scaffold(
              appBar: AppBar(
                  leading: BackButton(onPressed: _handleBack),
                  title: const FittedBox(child: Text('DWELLING LOAD')),
                  actions: [
                    const LoadCodeButton(),
                    const LoadInfoButton(),
                    IconButton(
                        tooltip: 'Clear current inputs',
                        icon: const Icon(Icons.refresh),
                        onPressed: () {
                          _area.clear();
                          _small.text = '2';
                          _laundry.text = '1';
                          setState(() {
                            _practice = false;
                            _appliances.clear();
                            _dryers.clear();
                            _cooking.clear();
                            _hvac.clear();
                            _motorName.clear();
                            _motorAmps.clear();
                            _motorVolts.clear();
                            _motorIncluded = false;
                            _motorAssumed = false;
                            _motors.clear();
                            _selectedMotorLoad = null;
                            _practiceMotorNotice = null;
                            _otherDemand.text = '0';
                            _otherNotes.clear();
                            _reviewFingerprint = null;
                            _designOptions = const DwellingDesignOptions();
                            _designConfirmation = null;
                            _neutralConnections.clear();
                            _noncoincident = true;
                            _open = 0;
                          });
                        }),
                  ]),
              body: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : Form(
                      key: _form,
                      child: SingleChildScrollView(
                          controller: _scroll,
                          padding: const EdgeInsets.all(6),
                          child: Column(children: [
                            const Padding(
                                padding: EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 6),
                                child: Text(
                                    '2023 NEC • Standard method\nSingle-family dwelling • 120/240V, single phase',
                                    style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 16,
                                        height: 1.4))),
                            SwitchListTile(
                                contentPadding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                title: const Text('Planning / Practice'),
                                subtitle: Text(_practice
                                    ? 'Try editable examples, marked Assumed'
                                    : 'Use actual inputs; turn on for practice examples'),
                                value: _practice,
                                onChanged: (value) =>
                                    setState(() => _practice = value)),
                            if (_practice)
                              Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: OutlinedButton(
                                      onPressed: () {
                                        _area.text = '3575';
                                        _small.text = '2';
                                        _laundry.text = '1';
                                        setState(() => _open = 0);
                                      },
                                      child:
                                          const Text('LOAD PRACTICE EXAMPLE'))),
                            _section(0, '1. GENERAL LOAD INPUTS', [
                              _input('Calculated floor area (ft²)', _area),
                              const Padding(
                                  padding: EdgeInsets.only(bottom: 12),
                                  child: Text(
                                      'Use 2023 NEC 220.5(C) floor area from outside dimensions, including applicable garage area. Exclude open porches and qualifying unfinished areas not adaptable for future habitable or occupiable use.',
                                      style: TextStyle(
                                          color: Colors.white70, height: 1.3))),
                              _input('Small-appliance circuits', _small,
                                  minimum: 2),
                              _input('Laundry circuits', _laundry, minimum: 1),
                              const Text(
                                  'Default required circuits: 2 small-appliance and 1 laundry. Count additional applicable circuits when present.',
                                  style: TextStyle(color: Colors.white70)),
                              const SizedBox(height: 12),
                              _stageFooter(0),
                            ]),
                            _section(1, '2. FIXED APPLIANCES', [
                              const Text('CHOOSE YOUR APPLIANCES',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              Text(
                                  _practice
                                      ? 'Check an appliance, review its suggested practice rating, then save. Suggestions remain marked Assumed.'
                                      : 'Check an appliance, then enter its actual nameplate load. Use the pencil to edit; uncheck to remove.',
                                  style:
                                      const TextStyle(color: Colors.white70)),
                              for (final choice in dwellingApplianceChoices)
                                _applianceChoice(choice),
                              const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Text(
                                      'Use the separate Electric Clothes Dryers, Ranges, Ovens & Cooktops, and Heating & Air Conditioning sections for those loads.',
                                      style: TextStyle(color: Colors.white70))),
                              const Text(
                                  'Add each fixed appliance once. The worksheet applies 75% only to the qualifying group when it contains four or more appliances. Other entries stay at 100%.',
                                  style: TextStyle(color: Colors.white70)),
                              const SizedBox(height: 12),
                              _action('ADD APPLIANCE', () => _editAppliance(),
                                  icon: Icons.add),
                              if (_appliances.isEmpty)
                                const Padding(
                                    padding: EdgeInsets.all(8),
                                    child:
                                        Text('No fixed appliances entered.')),
                              for (var i = 0; i < _appliances.length; i++)
                                if (!dwellingApplianceChoices.any((choice) =>
                                    choice.name.toLowerCase() ==
                                    _appliances[i].name.toLowerCase()))
                                  ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(_appliances[i].name),
                                      subtitle: Text(
                                          '${_appliances[i].quantity} × ${_number(_appliances[i].unitVa)} VA${_nameplateSummary(_appliances[i])} • ${_appliances[i].qualifies ? "Qualifying group" : "100% load"}${_appliances[i].assumed ? " • Assumed" : ""}'),
                                      onTap: () => _editAppliance(i),
                                      trailing: IconButton(
                                          tooltip:
                                              'Remove ${_appliances[i].name}',
                                          icon:
                                              const Icon(Icons.delete_outline),
                                          onPressed: () => _removeSaved(
                                              () => _appliances.removeAt(i)))),
                              const SizedBox(height: 12),
                              _stageFooter(1),
                            ]),
                            _section(2, '3. ELECTRIC CLOTHES DRYERS', [
                              _action(
                                  'ADD ELECTRIC DRYER',
                                  () => _editAppliance(
                                      null,
                                      const DwellingApplianceChoice(
                                          'Electric clothes dryer', 5000),
                                      true),
                                  icon: Icons.add),
                              if (_dryers.isEmpty)
                                const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: Text('No electric dryers entered.')),
                              for (var i = 0; i < _dryers.length; i++)
                                ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(_dryers[i].name),
                                    subtitle: Text(
                                        '${_dryers[i].quantity} × ${_number(_dryers[i].unitVa)} VA nameplate${_nameplateSummary(_dryers[i])}${_dryers[i].assumed ? " • Assumed" : ""}'),
                                    onTap: () => _editAppliance(i, null, true),
                                    trailing: IconButton(
                                        tooltip: 'Remove dryer',
                                        icon: const Icon(Icons.delete_outline),
                                        onPressed: () => _removeSaved(
                                            () => _dryers.removeAt(i)))),
                              const SizedBox(height: 12),
                              _stageFooter(2),
                            ]),
                            _section(3, '4. RANGES, OVENS & COOKTOPS', [
                              for (final kind in CookingEquipmentKind.values)
                                Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: _action(
                                        'ADD ${kind.label.toUpperCase()}',
                                        () => _editCooking(kind),
                                        icon: Icons.add)),
                              if (_cooking.isEmpty)
                                const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: Text(
                                        'No electric cooking equipment entered.')),
                              for (var i = 0; i < _cooking.length; i++)
                                ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(_cooking[i].load.name),
                                    subtitle: Text(
                                        '${_cooking[i].kind.label} • ${_cooking[i].load.quantity} × ${_number(_cooking[i].load.unitVa / 1000)} kVA${_nameplateSummary(_cooking[i].load)}${_cooking[i].load.assumed ? " • Assumed" : ""}'),
                                    onTap: () =>
                                        _editCooking(_cooking[i].kind, i),
                                    trailing: IconButton(
                                        tooltip: 'Remove cooking appliance',
                                        icon: const Icon(Icons.delete_outline),
                                        onPressed: () => _removeSaved(
                                            () => _cooking.removeAt(i)))),
                              const SizedBox(height: 12),
                              _stageFooter(3),
                            ]),
                            _section(4, '5. HEATING & AIR CONDITIONING', [
                              const Padding(
                                  padding: EdgeInsets.only(bottom: 12),
                                  child: Text(
                                      'Choose your system. Enter its electrical nameplate rating once.')),
                              _action('CENTRAL HEATING & COOLING',
                                  () => _editHvac(HvacEquipmentKind.heatPump),
                                  icon: Icons.add),
                              const Padding(
                                  padding: EdgeInsets.only(top: 4, bottom: 12),
                                  child: Text(
                                      'Heat pump — the same unit heats and cools.')),
                              _action(
                                  'ADD AIR CONDITIONER',
                                  () => _editHvac(
                                      HvacEquipmentKind.airConditioner),
                                  icon: Icons.add),
                              const Padding(
                                  padding: EdgeInsets.only(top: 4, bottom: 12),
                                  child: Text(
                                      'Add a cooling unit. Enter separate heating equipment below.')),
                              if (_hvac.any((e) =>
                                  e.kind == HvacEquipmentKind.heatPump)) ...[
                                _action(
                                    'ADD BACKUP HEAT',
                                    () => _editHvac(
                                        HvacEquipmentKind.auxiliaryHeat),
                                    icon: Icons.add),
                                const Padding(
                                    padding:
                                        EdgeInsets.only(top: 4, bottom: 12),
                                    child: Text(
                                        'Optional electric heat strips. Add only if not included in your unit rating.')),
                              ],
                              ExpansionTile(
                                  title: const Text(
                                      'Other heating or a separate fan'),
                                  tilePadding: EdgeInsets.zero,
                                  children: [
                                    for (final kind in [
                                      HvacEquipmentKind.electricHeat,
                                      if (!_hvac.any((e) =>
                                          e.kind == HvacEquipmentKind.heatPump))
                                        HvacEquipmentKind.auxiliaryHeat,
                                      HvacEquipmentKind.blower,
                                    ])
                                      Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 8),
                                          child: _action(
                                              'ADD ${kind.label.toUpperCase()}',
                                              () => _editHvac(kind),
                                              icon: Icons.add)),
                                    const Padding(
                                        padding: EdgeInsets.only(bottom: 12),
                                        child: Text(
                                            'Gas or oil heat: enter only the electrical fan/control load, not the fuel heating output.')),
                                  ]),
                              if (_hvac.isEmpty)
                                const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: Text(
                                        'No heating or cooling equipment entered.')),
                              for (var i = 0; i < _hvac.length; i++)
                                Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                            color: const Color(0xFFC0C0C0))),
                                    child: Column(children: [
                                      ListTile(
                                          contentPadding: EdgeInsets.zero,
                                          title: Text(_hvac[i].load.name,
                                              style: const TextStyle(
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.bold)),
                                          subtitle: Text(
                                              '${_hvac[i].load.quantity} × ${_number(_hvac[i].load.unitVa)} VA${_nameplateSummary(_hvac[i].load)}${_hvac[i].load.assumed ? " • Assumed" : ""}',
                                              style: const TextStyle(
                                                  fontSize: 17,
                                                  color: Colors.white)),
                                          onTap: () =>
                                              _editHvac(_hvac[i].kind, i),
                                          trailing: IconButton(
                                              tooltip: 'Remove HVAC entry',
                                              icon: const Icon(
                                                  Icons.delete_outline),
                                              onPressed: () => _removeSaved(
                                                  () => _hvac.removeAt(i)))),
                                      Row(children: [
                                        const Text('Runs during: ',
                                            style: TextStyle(fontSize: 17)),
                                        Expanded(
                                            child: DropdownButton<HvacUse>(
                                          isExpanded: true,
                                          value: _hvac[i].use,
                                          items: [
                                            for (final use in HvacUse.values)
                                              DropdownMenuItem(
                                                  value: use,
                                                  child: Text(use.label))
                                          ],
                                          onChanged: (use) {
                                            if (use != null) {
                                              setState(() => _hvac[i] =
                                                  DwellingHvacEntry(
                                                      kind: _hvac[i].kind,
                                                      use: use,
                                                      load: _hvac[i].load));
                                            }
                                          },
                                        ))
                                      ]),
                                    ])),
                              ExpansionTile(
                                  title: const Text('Heating / cooling setup'),
                                  subtitle: Text(_noncoincident
                                      ? 'Standard thermostat operation'
                                      : 'All entered equipment counted together'),
                                  children: [
                                    CheckboxListTile(
                                        contentPadding: EdgeInsets.zero,
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                        title: const Text(
                                            'Heating and cooling run separately'),
                                        subtitle: const Text(
                                            'Compare the two modes. Backup strips still count with a heat pump when they run together.'),
                                        value: _noncoincident,
                                        onChanged: (value) => setState(() =>
                                            _noncoincident = value ?? false))
                                  ]),
                              const SizedBox(height: 12),
                              if (_hvac.isNotEmpty) ...[
                                DwellingResultGrid(children: [
                                  DwellingResultCard(
                                      title: 'HEATING TOTAL',
                                      value:
                                          '${_number(_hvacBase.heatingScenarioVa)} VA'),
                                  DwellingResultCard(
                                      title: 'COOLING TOTAL',
                                      value:
                                          '${_number(_hvacBase.coolingScenarioVa)} VA'),
                                ]),
                                const Text(
                                    'Equipment totals before the motor allowance.'),
                                const SizedBox(height: 12),
                              ],
                              _stageFooter(4),
                            ]),
                            _section(5, '6. LARGEST MOTOR CHECK', [
                              Text(
                                  _motorIssues.isEmpty
                                      ? 'Motor check complete. Continue to the worksheet or results.'
                                      : '${_motorIssues.length} ${_motorIssues.length == 1 ? "item needs" : "items need"} a motor-rating check.',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: _motorIssues.isEmpty
                                          ? Colors.green
                                          : Colors.orange)),
                              const SizedBox(height: 12),
                              const Text(
                                  'Motor ratings come from your equipment entries. The app selects the largest entered motor for each operating mode.',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),
                              for (var i = 0; i < _hvac.length; i++)
                                if (!_hvac[i].kind.resistive &&
                                    !_motors.any((m) =>
                                        m.sourceKey ==
                                        _loadKey('HVAC', i, _hvac[i].load,
                                            _hvac[i].use)))
                                  Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 12),
                                      child: _action(
                                          'COMPLETE ${_hvac[i].load.name.toUpperCase()} DETAILS',
                                          () => _editHvac(_hvac[i].kind, i),
                                          icon: Icons.edit_outlined)),
                              if (_practice ||
                                  _motorAssumed ||
                                  _motors.any((m) => m.assumed)) ...[
                                ExpansionTile(
                                    key: const ValueKey(
                                        'practice-motor-examples'),
                                    title: const Text(
                                        'Practice motor examples (optional)'),
                                    children: [
                                      _action('ADD PRACTICE MOTOR EXAMPLES',
                                          _addPracticeMotors),
                                      Padding(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 12),
                                          child: Text(_practiceMotorNotice ??
                                              'Use only for missing practice ratings. Existing equipment motors are not added twice.')),
                                    ]),
                              ],
                              _action('VIEW RESULTS', () => _showSection(7),
                                  highlight: _service != null),
                              const SizedBox(height: 12),
                              for (var i = 0; i < _motors.length; i++)
                                ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(_motors[i].name),
                                    subtitle: Text(
                                        '${_number(_motors[i].va)} VA motor • ${_motorLoads[_motors[i].sourceKey]?.label ?? "Original load changed — relink required"}'),
                                    trailing: IconButton(
                                        tooltip: 'Remove motor component',
                                        icon: const Icon(Icons.delete_outline),
                                        onPressed: () => _removeSaved(
                                            () => _motors.removeAt(i)))),
                              ExpansionTile(
                                  key: ValueKey(
                                      'manual-motors-${_motors.length}'),
                                  title:
                                      const Text('Enter actual motor ratings'),
                                  tilePadding: EdgeInsets.zero,
                                  childrenPadding:
                                      const EdgeInsets.fromLTRB(8, 24, 8, 12),
                                  initiallyExpanded: false,
                                  children: [
                                    const Text(
                                        '1. Which equipment contains this motor?',
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 12),
                                    if (_motorLoads.isEmpty)
                                      const Text(
                                          'Add the appliance or HVAC equipment to the worksheet first.'),
                                    for (final load in _motorLoads.entries)
                                      Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 8),
                                          child: _action(
                                              load.value.label,
                                              () => setState(() {
                                                    _selectedMotorLoad =
                                                        load.key;
                                                    final compressor = load
                                                            .value.label
                                                            .contains(
                                                                'Heat pump') ||
                                                        load.value.label.contains(
                                                            'Air conditioner');
                                                    _motorName.text =
                                                        '${load.value.label.split(": ").last} ${compressor ? "compressor" : "motor"}';
                                                    _motorSource = compressor
                                                        ? dwellingMotorCurrentBases[
                                                            1]
                                                        : dwellingMotorCurrentBases[
                                                            0];
                                                    _motorIncluded = false;
                                                  }),
                                              icon: _effectiveMotorLoad ==
                                                      load.key
                                                  ? Icons.radio_button_checked
                                                  : Icons.radio_button_off)),
                                    const Text(
                                        '2. Enter the individual motor or compressor rating.'),
                                    const SizedBox(height: 12),
                                    for (final field in [
                                      (
                                        'Motor / equipment name',
                                        _motorName,
                                        JobKeypadKind.text
                                      ),
                                      (
                                        'Motor / compressor amps (A)',
                                        _motorAmps,
                                        JobKeypadKind.number
                                      ),
                                      (
                                        'Motor voltage (V)',
                                        _motorVolts,
                                        JobKeypadKind.number
                                      ),
                                    ])
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 12),
                                        child: JobInputField(
                                            controller: field.$2,
                                            kind: field.$3,
                                            decoration: InputDecoration(
                                                labelText: field.$1,
                                                border:
                                                    const OutlineInputBorder())),
                                      ),
                                    DropdownButtonFormField<String>(
                                      key: ValueKey(_motorSource),
                                      initialValue: _motorSource,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                          labelText: 'Current rating source'),
                                      items: [
                                        for (final source
                                            in dwellingMotorCurrentBases)
                                          DropdownMenuItem(
                                              value: source,
                                              child: Text(source,
                                                  style: const TextStyle(
                                                      fontSize: 14)))
                                      ],
                                      onChanged: (source) => setState(() {
                                        _motorSource = source!;
                                        if (source ==
                                            dwellingMotorCurrentBases.last) {
                                          _motorAssumed = true;
                                        }
                                      }),
                                    ),
                                    CheckboxListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: const Text(
                                            'This motor is part of the equipment selected above'),
                                        subtitle: const Text(
                                            'Use the motor rating, not the whole appliance, a heater rating or an allowance already added.'),
                                        value: _motorIncluded,
                                        onChanged: (value) => setState(() {
                                              if (value == true) {
                                                _selectedMotorLoad =
                                                    _effectiveMotorLoad;
                                              }
                                              _motorIncluded = value ?? false;
                                            })),
                                    CheckboxListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: const Text(
                                            'Assumed / practice motor rating'),
                                        value: _motorAssumed,
                                        onChanged: _motorSource ==
                                                dwellingMotorCurrentBases.last
                                            ? null
                                            : (value) => setState(() =>
                                                _motorAssumed =
                                                    value ?? false)),
                                    if (_motorReady) ...[
                                      _line('Motor base: amps × volts',
                                          _motor!.baseVa),
                                      _line('Extra allowance: motor base × 25%',
                                          _motor!.additionalVa),
                                      _line('Motor at 125% (reference only)',
                                          _motor!.totalVa),
                                    ] else
                                      const Text(
                                          'Enter a motor name, positive calculation current and voltage.'),
                                    const SizedBox(height: 12),
                                    _action('SAVE MOTOR', _addMotor,
                                        icon: Icons.add),
                                    const SizedBox(height: 8),
                                    _action('CLEAR MOTOR FIELDS',
                                        () => setState(_clearMotorDraft)),
                                  ]),
                              const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Text(
                                      'Why check the largest motor? The load calculation needs an extra 25% allowance for the largest applicable motor in each operating mode. The app selects it from your entered motor ratings and adds only that allowance—the equipment load is already counted.')),
                              _stageFooter(5),
                            ]),
                            _section(6, '7. LOAD WORKSHEET', [
                              if (result == null)
                                const Text(
                                    'Enter valid floor area and circuit counts to calculate the subtotal.')
                              else ...[
                                if (_allEntries.any((e) =>
                                    e.nameplate?.usesWorksheetAssumption ??
                                    false))
                                  const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 8),
                                      child: Text(
                                          'Includes W = VA worksheet assumptions. These entries do not establish exact operating current.',
                                          style:
                                              TextStyle(color: Colors.orange))),
                                if (_hasAssumptions)
                                  const Text('PRACTICE • ASSUMED INPUTS',
                                      style: TextStyle(
                                          color: Colors.orange,
                                          fontWeight: FontWeight.bold)),
                                _line(
                                    '${_number(result.areaSquareFeet)} ft² × 3 VA/ft²',
                                    result.lightingVa),
                                _line(
                                    '${result.smallApplianceCircuits} small-appliance circuits × 1,500 VA',
                                    result.smallApplianceVa),
                                _line(
                                    '${result.laundryCircuits} laundry circuits × 1,500 VA',
                                    result.laundryVa),
                                const Divider(),
                                _line('Connected general load',
                                    result.connectedVa),
                                _line(
                                    '${_number(result.firstTierVa)} VA × 100%',
                                    result.firstTierVa),
                                if (result.middleTierVa > 0)
                                  _line(
                                      '${_number(result.middleTierVa)} VA × 35%',
                                      result.middleTierVa * .35),
                                if (result.remainingTierVa > 0)
                                  _line(
                                      '${_number(result.remainingTierVa)} VA × 25%',
                                      result.remainingTierVa * .25),
                                const Divider(),
                                _line('GENERAL-LOAD DEMAND SUBTOTAL',
                                    result.demandVa),
                                const Divider(),
                                const Text('FIXED APPLIANCES • 220.53',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                for (final entry in _appliances)
                                  _line(
                                      '${entry.name} • ${entry.quantity} × ${_number(entry.unitVa)} VA${_nameplateSummary(entry)}${entry.assumed ? " • Assumed" : ""}',
                                      entry.connectedVa),
                                if (_appliances.isEmpty)
                                  const Text('No fixed appliances entered.'),
                                if (_appliances.isNotEmpty) ...[
                                  _line('Connected fixed appliances',
                                      _applianceLoad.connectedVa),
                                  Text(
                                      '${_applianceLoad.qualifyingCount} qualifying appliances • ${_applianceLoad.factor == .75 ? "75% permitted" : "100% — fewer than four qualify"}'),
                                  _line(
                                      'Qualifying group × ${_applianceLoad.factor == .75 ? "75" : "100"}%',
                                      _applianceLoad.qualifyingVa *
                                          _applianceLoad.factor),
                                  if (_applianceLoad.fullDemandVa > 0)
                                    _line('Other fixed appliances × 100%',
                                        _applianceLoad.fullDemandVa),
                                  _line('FIXED-APPLIANCE DEMAND SUBTOTAL',
                                      _applianceLoad.demandVa),
                                ],
                                const Divider(),
                                const Text('ELECTRIC CLOTHES DRYERS • 220.54',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                if (_dryers.isEmpty)
                                  const Text(
                                      'No electric clothes dryers entered.'),
                                for (final dryer in _dryers) ...[
                                  _line(
                                      '${dryer.name} • ${dryer.quantity} × ${_number(dryer.unitVa)} VA nameplate${_nameplateSummary(dryer)}${dryer.assumed ? " • Assumed" : ""}',
                                      dryer.connectedVa),
                                  _line(
                                      'At least 5,000 VA each, or larger nameplate',
                                      (dryer.unitVa < 5000
                                              ? 5000.0
                                              : dryer.unitVa) *
                                          dryer.quantity),
                                ],
                                if (_dryers.isNotEmpty) ...[
                                  _line('Dryer calculation base',
                                      _dryerLoad.baseVa),
                                  Text(
                                      '${_dryerLoad.count} electric ${_dryerLoad.count == 1 ? "dryer" : "dryers"} • Table 220.54: ${_number(_dryerLoad.factor * 100)}%'),
                                  _line('DRYER DEMAND SUBTOTAL',
                                      _dryerLoad.demandVa),
                                ],
                                const Divider(),
                                const Text('HOUSEHOLD COOKING • 220.55',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                if (_cooking.isEmpty)
                                  const Text(
                                      'No electric cooking equipment entered.'),
                                for (final entry in _cooking)
                                  _line(
                                      '${entry.load.name} • ${entry.load.quantity} × ${_number(entry.load.unitVa / 1000)} kVA${_nameplateSummary(entry.load)}${entry.load.assumed ? " • Assumed" : ""}',
                                      entry.load.connectedVa),
                                if (_cooking.isNotEmpty) ...[
                                  _line('Connected cooking load',
                                      _cookingLoad.connectedVa),
                                  if (_cookingLoad.demandVa <
                                      _cookingLoad.connectedVa) ...[
                                    const Text(
                                        'The NEC allows a cooking demand allowance for service sizing because cooking elements are not assumed to draw full power together continuously. The appliance rating itself does not change.'),
                                    _line(
                                        'Less: cooking demand allowance',
                                        _cookingLoad.connectedVa -
                                            _cookingLoad.demandVa),
                                  ] else
                                    const Text(
                                        'This cooking combination is counted at its full entered load.'),
                                  Text(_cookingLoad.method),
                                  _line('COOKING DEMAND SUBTOTAL',
                                      _cookingLoad.demandVa),
                                ],
                                const Divider(),
                                const Text('HEATING & COOLING • BASE LOAD',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                if (_hvac.isEmpty)
                                  const Text('No HVAC equipment entered.'),
                                for (final entry in _hvac)
                                  _line(
                                      '${entry.load.name} • ${entry.use.label}${_nameplateSummary(entry.load)}${entry.load.assumed ? " • Assumed" : ""}',
                                      entry.load.connectedVa),
                                if (_hvac.isNotEmpty) ...[
                                  _line('Heating-only equipment × 100%',
                                      _hvacBase.heatingOnlyVa),
                                  _line('Cooling-only equipment × 100%',
                                      _hvacBase.coolingOnlyVa),
                                  _line(
                                      'Equipment used in both modes (counted once)',
                                      _hvacBase.sharedVa),
                                  _line('Heating operating-mode total',
                                      _hvacBase.heatingScenarioVa),
                                  _line('Cooling operating-mode total',
                                      _hvacBase.coolingScenarioVa),
                                  Text(_hvacBase.method),
                                  _line('HVAC BASE INCLUDED IN SUBTOTAL',
                                      _hvacBase.baseVa),
                                  if (_motorIssues.isNotEmpty)
                                    const Padding(
                                        padding:
                                            EdgeInsets.symmetric(vertical: 8),
                                        child: Text(
                                            'Motor ratings are still missing. Open Motor Check: use examples for practice, or enter actual equipment motor ratings.',
                                            style: TextStyle(
                                                color: Colors.orange))),
                                ],
                                const Divider(),
                                const Text('MOTOR & OPERATING-MODE CHECK',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                if (_motorIssues.isNotEmpty)
                                  _action('FINISH MOTOR CHECK',
                                      () => _showSection(5)),
                                for (final motor in _motors)
                                  _line(
                                      '${motor.name} • ${_motorLoads[motor.sourceKey]?.use.label ?? "Relink required"}${motor.assumed ? " • Assumed" : ""} • ${motor.amps} A × ${motor.volts} V',
                                      motor.va),
                                for (final issue in _motorIssues)
                                  Text(issue,
                                      style: const TextStyle(
                                          color: Colors.orange)),
                                if (_service != null) ...[
                                  if (_noncoincident) ...[
                                    _line(
                                        'Heating: motor / A/C comparison increment',
                                        _service!.heatingMotorExtraVa),
                                    _line(
                                        'Cooling: motor / A/C comparison increment',
                                        _service!.coolingMotorExtraVa),
                                    _line(
                                        'Heating equipment including motor allowance',
                                        _service!.heatingWithMotorVa),
                                    _line(
                                        'Cooling equipment including motor allowance',
                                        _service!.coolingWithMotorVa),
                                  ],
                                  _line(
                                      'Motor / mode adjustment above HVAC base',
                                      _service!.motorAndComparisonAdjustmentVa),
                                  _line('Other reviewed demand',
                                      _service!.otherDemandVa),
                                ],
                                if (_appliances.isNotEmpty ||
                                    _dryers.isNotEmpty ||
                                    _cooking.isNotEmpty ||
                                    _hvac.isNotEmpty) ...[
                                  const Divider(),
                                  _line(
                                      'CATEGORY BASE BEFORE MOTOR ADJUSTMENT',
                                      result.demandVa +
                                          _applianceLoad.demandVa +
                                          _dryerLoad.demandVa +
                                          _cookingLoad.demandVa +
                                          _hvacBase.baseVa),
                                ],
                              ],
                              const SizedBox(height: 12),
                              const Text(
                                  'Open Results to review completeness, additional calculated loads and the load-based service rating. Neutral and service conductors are separate calculations.',
                                  style: TextStyle(
                                      color: Colors.white70, height: 1.4)),
                              const SizedBox(height: 12),
                              const Text(
                                  '2023 NEC: 220.5(C), 220.41, Table 220.45, 220.52(A)/(B); required circuits: 210.11(C)(1)/(2).',
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 13)),
                              const SizedBox(height: 12),
                              _action('VIEW RESULTS', () => _showSection(7),
                                  highlight: _service != null),
                            ]),
                            _section(7, '8. RESULTS', _resultWidgets()),
                            _section(8, '9. BREAKER & WIRE SIZES', [
                              if (_service != null)
                                DwellingDesignPanel(
                                  demandVa: _service!.demandVa,
                                  neutral: _neutral!,
                                  neutralReview: DwellingNeutralReview(
                                      automatic: true,
                                      onEditEquipment: _editNeutralEquipment,
                                      result: _neutral!,
                                      onChanged: (key, value) => setState(() {
                                            _neutralConnections[key] = value;
                                            _designConfirmation = null;
                                          })),
                                  options: _designOptions,
                                  loadReviewed: _reviewed,
                                  confirmed: _designConfirmed,
                                  assumed: _hasAssumptions,
                                  onChanged: (value) => setState(() {
                                    _designOptions = value;
                                    _designConfirmation = null;
                                  }),
                                  onConfirm: (value) => setState(() =>
                                      _designConfirmation =
                                          value ? _designFingerprint : null),
                                )
                              else
                                const Text(
                                    'Complete the load and motor entries in Results before sizing conductors.'),
                              const SizedBox(height: 12),
                              _action('BACK TO RESULTS', () => _showSection(7)),
                              if (_result != null) ...[
                                const SizedBox(height: 12),
                                _action(
                                    'START PANEL SCHEDULE', _openPanelSchedule,
                                    highlight: true),
                              ],
                            ]),
                            _section(9, '10. PANEL SCHEDULE', const [],
                                onOpen: _openPanelSchedule),
                            const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                    'Completed entries save automatically on this phone.',
                                    style: TextStyle(color: Colors.white70))),
                            OutlinedButton.icon(
                                onPressed: _saving ? null : _save,
                                icon: const Icon(Icons.save_outlined),
                                label: Text(
                                    _saving ? 'SAVING…' : 'SAVE PROGRESS')),
                            const SizedBox(height: 12),
                          ]))),
              bottomNavigationBar: ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .28),
                child: SingleChildScrollView(
                    child: JobBoardInfoBar(
                        large: true,
                        text: _open == 8
                            ? 'The load determines the proposed main breaker and hot-wire size. Equipment connections determine the neutral load; confirmed 240 V-only loads are excluded. Missing details keep a full-size neutral. Check the planned circuit layout against the installation. Save Progress keeps your choices.'
                            : _open == 7
                                ? 'Results combine the entered category demands, the largest-motor allowance in each operating case, and any additional demand you have calculated. Review missing loads before selecting a service rating. Neutral, conductor sizing and leg balance follow separately. Save Progress keeps the inputs and review; changing a load requires reviewing again.'
                                : _open == 6
                                    ? 'Review each demand subtotal and the motor-adjusted heating/cooling comparison. View Results shows calculated demand and load-based service rating. Back returns to your inputs. Save Progress keeps your worksheet.'
                                    : _open == 5
                                        ? 'Why the largest motor? The load calculation adds 25% of its calculation load as an extra allowance. The app selects the largest applicable motor in each operating mode. Its normal load is already counted. Complete missing motor ratings with the equipment.'
                                        : _open == 4
                                            ? 'Heat pump: one unit heats and cools. A/C only: separate heating equipment. Enter the electrical nameplate rating once; add separate backup heat or a fan only when not included. Both modes means used for heating or cooling. Backup strips may run with the heat pump.'
                                            : _open == 3
                                                ? 'Enter household electric ranges, wall ovens and cooktops. Count each complete appliance once. The worksheet shows Table 220.55 demand, not branch-circuit sizing. Unsupported special combinations stay at full nameplate load; tap NEC for details.'
                                                : _open == 2
                                                    ? 'Electric dryers use at least 5,000 VA per unit or the larger nameplate. The worksheet applies Table 220.54 separately from fixed appliances. Gas dryers do not use this section. Tap NEC for the rule breakdown.'
                                                    : _open == 1
                                                        ? 'Enter the nameplate units: W, kW, VA, kVA or Amps + volts. Use input power, not cooking output. PF is optional for W/kW; blank uses the labeled worksheet assumption. Cooking, dryers and HVAC have separate rules.'
                                                        : 'Enter the dwelling floor area and required circuit counts. View Worksheet shows each step of the 2023 general-load calculation.')),
              ),
            )));
  }
}
