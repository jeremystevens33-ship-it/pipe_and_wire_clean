import 'package:flutter/material.dart';
import 'dwelling_load_math.dart';
import 'job_input_field.dart';
import 'job_board_info_bar.dart';
import 'dwelling_appliance_choices.dart';
import 'dwelling_cooking_math.dart';
import 'dwelling_hvac_math.dart';

class DwellingApplianceDialog extends StatefulWidget {
  const DwellingApplianceDialog(
      {super.key,
      this.existing,
      this.practice = false,
      this.choice,
      this.electricDryer = false,
      this.cookingKind,
      this.hvacKind});
  final HvacEquipmentKind? hvacKind;
  final CookingEquipmentKind? cookingKind;
  final bool electricDryer;
  final DwellingAppliance? existing;
  final bool practice;
  final DwellingApplianceChoice? choice;
  @override
  State<DwellingApplianceDialog> createState() =>
      _DwellingApplianceDialogState();
}

class _DwellingApplianceDialogState extends State<DwellingApplianceDialog> {
  ButtonStyle get _footerStyle => OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      foregroundColor: Colors.white,
      backgroundColor: const Color(0xFF3A3A3F),
      side: const BorderSide(color: Color(0xFFC0C0C0), width: 1.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold));
  bool get _kwDefault =>
      widget.cookingKind != null || (widget.hvacKind?.resistive ?? false);
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
      text: widget.existing?.name ?? widget.choice?.name ?? '');
  late final _va = TextEditingController(
      text: widget.existing?.nameplate?.value.toString() ??
          widget.existing?.unitVa.toString() ??
          (widget.practice && widget.choice != null
              ? (!_kwDefault
                  ? widget.choice!.exampleVa.toStringAsFixed(0)
                  : (widget.choice!.exampleVa / 1000).toString())
              : ''));
  late final _quantity =
      TextEditingController(text: '${widget.existing?.quantity ?? 1}');
  late bool _qualifies = widget.existing?.qualifies ?? false;
  late final bool _assumed = widget.existing?.assumed ?? widget.practice;
  late ApplianceRatingBasis _basis = widget.existing?.nameplate?.basis ??
      (!_kwDefault ? ApplianceRatingBasis.va : ApplianceRatingBasis.kilowatts);
  late final _volts = TextEditingController(
      text: widget.existing?.nameplate?.volts?.toString() ?? '');
  late final _pf = TextEditingController(
      text: widget.existing?.nameplate?.powerFactor?.toString() ?? '');
  bool _pfExpanded = false;
  late EquipmentNeutral _neutralUse =
      widget.existing?.neutralUse ?? EquipmentNeutral.unknown;
  late final _motorAmps =
      TextEditingController(text: widget.existing?.motorAmps?.toString() ?? '');
  late final _motorVolts = TextEditingController(
      text: widget.existing?.motorVolts?.toString() ?? '');
  bool get _compressor =>
      widget.hvacKind == HvacEquipmentKind.heatPump ||
      widget.hvacKind == HvacEquipmentKind.airConditioner;
  bool get _hvacMotor => widget.hvacKind != null && !widget.hvacKind!.resistive;

  @override
  void initState() {
    super.initState();
    for (final controller in [_va, _volts, _pf]) {
      controller.addListener(_changed);
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  bool get _wattsBasis =>
      _basis == ApplianceRatingBasis.watts ||
      _basis == ApplianceRatingBasis.kilowatts;
  ApplianceNameplate? get _rating {
    final value = double.tryParse(_va.text.trim());
    if (value == null) return null;
    final pfText = _pf.text.trim();
    if (_wattsBasis && pfText.isNotEmpty && double.tryParse(pfText) == null) {
      return null;
    }
    try {
      return ApplianceNameplate(
          basis: _basis,
          value: value,
          volts: _basis == ApplianceRatingBasis.amps
              ? double.tryParse(_volts.text.trim())
              : (_volts.text.trim().isEmpty
                  ? null
                  : double.tryParse(_volts.text.trim())),
          powerFactor: _wattsBasis && pfText.isNotEmpty
              ? double.tryParse(pfText)
              : null);
    } on ArgumentError {
      return null;
    }
  }

  String _display(double v) =>
      v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  String get _conversion {
    final rating = _rating;
    if (rating == null) {
      return 'Enter the nameplate values to preview the worksheet load.';
    }
    final summary = switch (_basis) {
      ApplianceRatingBasis.va => '${_display(rating.va)} VA per appliance',
      ApplianceRatingBasis.kva =>
        '${_display(rating.value)} kVA × 1,000 = ${_display(rating.va)} VA per appliance',
      ApplianceRatingBasis.amps =>
        '${_display(rating.value)} A × ${_display(rating.volts!)} V = ${_display(rating.va)} VA per appliance',
      ApplianceRatingBasis.watts || ApplianceRatingBasis.kilowatts => rating
              .usesWorksheetAssumption
          ? '${_display(rating.value)} ${rating.unitLabel} → ${_display(rating.va)} VA per appliance\nWorksheet assumption: W = VA'
          : '${_display(rating.value)} ${rating.unitLabel}${_basis == ApplianceRatingBasis.kilowatts ? " × 1,000" : ""} ÷ ${_display(rating.powerFactor!)} PF = ${_display(rating.va)} VA per appliance',
    };
    return rating.volts != null && _basis != ApplianceRatingBasis.amps
        ? '$summary\n${_display(rating.va / rating.volts!)} A at ${_display(rating.volts!)} V'
        : summary;
  }

  String get _help => widget.hvacKind != null
      ? 'Choose the units printed on the nameplate: amps + volts, W, kW, VA or kVA. Use electrical input, not tons, BTU/h, breaker size or MCA. Count each included fan or heater once.'
      : widget.cookingKind != null
          ? 'Household electric cooking only. Enter the complete appliance’s INPUT rating, not each burner or heating element. kW and kVA are scaled by 1,000. This is feeder/service demand, not a branch-circuit breaker calculation. Gas cooking is not covered here.'
          : widget.electricDryer
              ? 'Electric clothes dryers only. Enter INPUT nameplate power; the worksheet uses at least 5,000 VA per dryer, or its larger rating. Gas dryers are not covered here. PF is optional for W/kW; blank uses the labeled worksheet assumption.'
              : switch (_basis) {
                  ApplianceRatingBasis.watts ||
                  ApplianceRatingBasis.kilowatts =>
                    'Use electrical INPUT watts, not cooking output or motor output. Leave optional PF blank for the W = VA dwelling worksheet assumption; this does not establish exact operating amps. Cooking, dryers and HVAC have separate rules.',
                  ApplianceRatingBasis.amps =>
                    'Use identified total rated/operating amps and nameplate volts. Do not add component amps to an existing total, or use breaker size, minimum circuit ampacity or starting amps. Conversion here is single phase.',
                  ApplianceRatingBasis.va ||
                  ApplianceRatingBasis.kva =>
                    'Enter nameplate VA. For the 220.53 group, confirm fixed in place, rated at least 500 W or ¼ hp, and on the same feeder/service. Cooking, dryers, space heat, A/C and EV charging are separate loads.',
                };
  @override
  void dispose() {
    for (final controller in [
      _name,
      _va,
      _quantity,
      _volts,
      _pf,
      _motorAmps,
      _motorVolts
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _field(String label, TextEditingController controller,
          {bool text = false, String? Function(String?)? validator}) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: JobInputField(
              controller: controller,
              kind: text ? JobKeypadKind.text : JobKeypadKind.number,
              decoration: InputDecoration(
                  labelText: label, border: const OutlineInputBorder()),
              validator: validator));
  String? _positive(String? text) {
    final value = double.tryParse(text?.trim() ?? '');
    return value == null || !value.isFinite || value <= 0
        ? 'Enter a positive rating'
        : null;
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final rating = _rating;
    if (rating == null) {
      setState(() => _pfExpanded = true);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Check the rating, voltage or optional power factor.')));
      return;
    }
    try {
      Navigator.pop(
          context,
          DwellingAppliance(
              name: _name.text.trim(),
              unitVa: rating.va,
              nameplate: rating,
              quantity: int.parse(_quantity.text.trim()),
              motorAmps: _motorAmps.text.trim().isEmpty
                  ? null
                  : double.tryParse(_motorAmps.text.trim()),
              motorVolts: _motorAmps.text.trim().isEmpty
                  ? null
                  : double.tryParse(_motorVolts.text.trim().isEmpty
                      ? _volts.text.trim()
                      : _motorVolts.text.trim()),
              qualifies: _qualifies,
              neutralUse: (rating.volts ?? 0) > 120
                  ? _neutralUse
                  : EquipmentNeutral.unknown,
              assumed: _assumed));
    } on ArgumentError {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Check the ratings. Motor amps × motor volts cannot exceed the equipment load.')));
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
      data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
              primary: Color(0xFFE53935), secondary: Color(0xFFC0C0C0))),
      child: Dialog(
        backgroundColor: const Color(0xFF171717),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFFC0C0C0), width: 1.4)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
        child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .9),
            child: SizedBox(
                width: double.maxFinite,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                          widget.hvacKind != null
                              ? (widget.hvacKind == HvacEquipmentKind.heatPump
                                  ? 'Central heating & cooling'
                                  : '${widget.existing == null ? "Add" : "Edit"} ${widget.hvacKind!.label.toLowerCase()}')
                              : widget.cookingKind != null
                                  ? '${widget.existing == null ? "Add" : "Edit"} ${widget.cookingKind!.label.toLowerCase()}'
                                  : widget.existing == null
                                      ? (widget.electricDryer
                                          ? 'Add electric dryer'
                                          : 'Add fixed appliance')
                                      : (widget.electricDryer
                                          ? 'Edit electric dryer'
                                          : 'Edit fixed appliance'),
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold))),
                  Flexible(
                      child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Form(
                              key: _form,
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (widget.hvacKind != null)
                                      Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 12),
                                          child: Text(
                                              widget.hvacKind!.description)),
                                    if (_assumed)
                                      const Padding(
                                          padding: EdgeInsets.only(bottom: 12),
                                          child: Text(
                                              'PRACTICE / ASSUMED RATING',
                                              style: TextStyle(
                                                  color: Colors.orange))),
                                    _field(
                                        widget.hvacKind != null
                                            ? 'System / equipment name'
                                            : 'Appliance name',
                                        _name,
                                        text: true,
                                        validator: (v) =>
                                            v == null || v.trim().isEmpty
                                                ? 'Enter a name'
                                                : null),
                                    Wrap(spacing: 8, children: [
                                      for (final basis
                                          in ApplianceRatingBasis.values)
                                        ChoiceChip(
                                            label: Text(switch (basis) {
                                              ApplianceRatingBasis.va => 'VA',
                                              ApplianceRatingBasis.kva => 'kVA',
                                              ApplianceRatingBasis.kilowatts =>
                                                'kW',
                                              ApplianceRatingBasis.amps =>
                                                'Amps + volts',
                                              ApplianceRatingBasis.watts =>
                                                'Watts'
                                            }),
                                            selected: _basis == basis,
                                            onSelected: (_) {
                                              if (_basis != basis) {
                                                setState(() {
                                                  _basis = basis;
                                                  _va.clear();
                                                  _pfExpanded = false;
                                                });
                                              }
                                            })
                                    ]),
                                    const SizedBox(height: 12),
                                    KeyedSubtree(
                                        key: ValueKey(_basis),
                                        child: _field(
                                            switch (_basis) {
                                              ApplianceRatingBasis.va =>
                                                'Nameplate load per appliance (VA)',
                                              ApplianceRatingBasis.amps =>
                                                'Total rated / operating amps',
                                              ApplianceRatingBasis.watts =>
                                                'Electrical input watts',
                                              ApplianceRatingBasis.kilowatts =>
                                                'Electrical input kilowatts (kW)',
                                              ApplianceRatingBasis.kva =>
                                                'Nameplate kilovolt-amps (kVA)',
                                            },
                                            _va,
                                            validator: _positive)),
                                    _field('Nameplate volts (single phase)',
                                        _volts,
                                        validator: _positive),
                                    if (_basis != ApplianceRatingBasis.amps)
                                      const Padding(
                                          padding: EdgeInsets.only(bottom: 12),
                                          child: Text(
                                              'Enter voltage here to carry current and circuit details into the panel schedule.')),
                                    if ((double.tryParse(_volts.text) ?? 0) >
                                        120)
                                      Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 12),
                                          child: DropdownButtonFormField<
                                                  EquipmentNeutral>(
                                              initialValue: _neutralUse,
                                              isExpanded: true,
                                              decoration: const InputDecoration(
                                                  labelText:
                                                      'Equipment connection',
                                                  border: OutlineInputBorder()),
                                              items: const [
                                                DropdownMenuItem(
                                                    value: EquipmentNeutral
                                                        .unknown,
                                                    child: Text(
                                                        'Choose from equipment wiring')),
                                                DropdownMenuItem(
                                                    value:
                                                        EquipmentNeutral.none,
                                                    child: Text(
                                                        '240 V only • no neutral')),
                                                DropdownMenuItem(
                                                    value:
                                                        EquipmentNeutral.mixed,
                                                    child: Text(
                                                        '120/240 V • uses a neutral')),
                                              ],
                                              validator: (v) => v == null ||
                                                      v ==
                                                          EquipmentNeutral
                                                              .unknown
                                                  ? 'Does this equipment use a neutral?'
                                                  : null,
                                              onChanged: (v) => setState(() =>
                                                  _neutralUse = v ??
                                                      EquipmentNeutral
                                                          .unknown))),
                                    if (_wattsBasis)
                                      ExpansionTile(
                                          key: ValueKey('pf-$_pfExpanded'),
                                          initiallyExpanded: _pfExpanded,
                                          onExpansionChanged: (v) =>
                                              setState(() => _pfExpanded = v),
                                          tilePadding: EdgeInsets.zero,
                                          title: const Text(
                                              'Power factor (optional)'),
                                          subtitle: _pf.text.trim().isEmpty
                                              ? null
                                              : Text('PF: ${_pf.text.trim()}'),
                                          children: [
                                            _field('Power factor', _pf),
                                            TextButton(
                                                onPressed: () => _pf.clear(),
                                                child: const Text(
                                                    'CLEAR OPTIONAL PF'))
                                          ]),
                                    if (_hvacMotor) ...[
                                      const SizedBox(height: 8),
                                      _field(
                                          _compressor
                                              ? 'Compressor current (RLA amps)'
                                              : 'Fan motor current (amps)',
                                          _motorAmps,
                                          validator: (v) =>
                                              (v?.trim().isEmpty ?? true)
                                                  ? null
                                                  : _positive(v)),
                                      const Text(
                                          'From the equipment label, not total unit amps or starting amps. The app uses this automatically in Motor Check. Leave blank only if not known yet.'),
                                      ExpansionTile(
                                          title: const Text(
                                              'Motor voltage differs from unit voltage'),
                                          children: [
                                            _field('Motor volts', _motorVolts,
                                                validator: (v) =>
                                                    (v?.trim().isEmpty ?? true)
                                                        ? null
                                                        : _positive(v))
                                          ]),
                                    ] else if (!widget.electricDryer &&
                                        widget.cookingKind == null &&
                                        !(widget.hvacKind?.resistive ?? false))
                                      ExpansionTile(
                                          title: const Text(
                                              'Motor details (if this appliance has a motor)'),
                                          children: [
                                            _field('Motor current (amps)',
                                                _motorAmps,
                                                validator: (v) =>
                                                    (v?.trim().isEmpty ?? true)
                                                        ? null
                                                        : _positive(v)),
                                            _field(
                                                'Motor volts (blank = appliance volts)',
                                                _motorVolts,
                                                validator: (v) =>
                                                    (v?.trim().isEmpty ?? true)
                                                        ? null
                                                        : _positive(v)),
                                          ]),
                                    Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12),
                                        child: Text(_conversion,
                                            style: const TextStyle(
                                                color: Color(0xFFC0C0C0),
                                                fontWeight: FontWeight.bold))),
                                    _field('Quantity of identical appliances',
                                        _quantity, validator: (v) {
                                      final q = int.tryParse(v?.trim() ?? '');
                                      return q == null || q < 1
                                          ? 'Enter a whole quantity of at least 1'
                                          : null;
                                    }),
                                    if (!widget.electricDryer &&
                                        widget.cookingKind == null &&
                                        widget.hvacKind == null)
                                      CheckboxListTile(
                                          contentPadding: EdgeInsets.zero,
                                          controlAffinity:
                                              ListTileControlAffinity.leading,
                                          title: const Text(
                                              'Include in fixed-appliance group'),
                                          subtitle: const Text(
                                              'Eligible appliances count at 75% when you have four or more.'),
                                          value: _qualifies,
                                          onChanged: (v) => setState(
                                              () => _qualifies = v ?? false)),
                                    if (!widget.electricDryer &&
                                        widget.cookingKind == null &&
                                        widget.hvacKind == null)
                                      const ExpansionTile(
                                          title:
                                              Text('Which appliances qualify?'),
                                          children: [
                                            Padding(
                                                padding:
                                                    EdgeInsets.only(bottom: 12),
                                                child: Text(
                                                    'NEC 220.53: fixed in place, rated at least 500 W or ¼ hp, on the same feeder/service. Ranges, dryers, space heating and A/C use their own sections.'))
                                          ]),
                                  ])))),
                  Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      child: Row(children: [
                        Expanded(
                            child: OutlinedButton(
                                style: _footerStyle,
                                onPressed: () => Navigator.pop(context),
                                child: const Text('CANCEL'))),
                        const SizedBox(width: 8),
                        Expanded(
                            child: OutlinedButton(
                                style: _footerStyle,
                                onPressed: _save,
                                child: const Text('SAVE APPLIANCE',
                                    textAlign: TextAlign.center))),
                      ])),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * .28),
                    child: SingleChildScrollView(
                        child: JobBoardInfoBar(
                            text: _pfExpanded && _wattsBasis
                                ? 'Optional PF: enter a known value above 0 and up to 1. Leave blank for the W = VA worksheet assumption. Entering PF calculates VA = watts ÷ PF.'
                                : _help)),
                  ),
                ]))),
      ));
}
