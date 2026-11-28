import 'package:flutter/material.dart';
import 'job_input_field.dart';
import 'job_board_info_bar.dart';
import 'panel_schedule_math.dart';
import 'panel_schedule_theme.dart';

class PanelCircuitEditor extends StatefulWidget {
  const PanelCircuitEditor(
      {super.key,
      required this.existing,
      required this.others,
      required this.spaces,
      required this.newId,
      this.initialSlot});
  final PanelCircuit? existing;
  final List<PanelCircuit> others;
  final int spaces;
  final String newId;
  final int? initialSlot;
  @override
  State<PanelCircuitEditor> createState() => _PanelCircuitEditorState();
}

class _PanelCircuitEditorState extends State<PanelCircuitEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _load =
      TextEditingController(text: widget.existing?.va.toString() ?? '');
  late final _watts =
      TextEditingController(text: widget.existing?.watts?.toString() ?? '');
  final _count = TextEditingController(text: '1');
  String _basis = 'VA';
  late int? _voltage =
      widget.existing?.voltage ?? (widget.initialSlot != null ? 120 : null);
  late int? _breaker = widget.existing?.breaker;
  late int? _slot = widget.existing?.slot ?? widget.initialSlot;
  late bool _locked = widget.existing?.locked ?? false;
  late bool _assumed = widget.existing?.assumed ?? false;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    _load.dispose();
    _watts.dispose();
    _count.dispose();
    super.dispose();
  }

  bool _fits(int p) {
    final occupied = widget.others.expand((c) => c.positions).toSet();
    return _voltage != null &&
        p <= widget.spaces &&
        !occupied.contains(p) &&
        (_voltage != 240 ||
            (p + 2 <= widget.spaces && !occupied.contains(p + 2)));
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    try {
      final count = int.tryParse(_count.text.trim());
      if (count == null || count < 1 || count > 60) {
        throw ArgumentError('Choose 1–60 circuits.');
      }
      final load = double.parse(_load.text.trim());
      final watts = _basis == 'W'
          ? load
          : _watts.text.trim().isEmpty
              ? null
              : double.tryParse(_watts.text.trim());
      if (_basis == 'VA' && _watts.text.trim().isNotEmpty && watts == null) {
        throw ArgumentError('Enter valid input watts or leave blank.');
      }
      final id = widget.existing?.id ?? widget.newId;
      final rows = [
        for (var i = 0; i < count; i++)
          PanelCircuit(
              id: count == 1 ? id : '$id-part-${i + 1}-${widget.newId}',
              name: count == 1
                  ? _name.text.trim()
                  : '${_name.text.trim()} ${i + 1}',
              va: load / count,
              watts: watts == null ? null : watts / count,
              voltage: _voltage,
              equipmentVolts: widget.existing?.voltage == _voltage
                  ? widget.existing?.equipmentVolts
                  : null,
              breaker: _breaker,
              breakerSuggested: widget.existing?.breakerSuggested == true &&
                  _breaker == widget.existing?.breaker,
              slot: count == 1 && _slot != null && _fits(_slot!) ? _slot : null,
              locked: count == 1 && _slot != null && _fits(_slot!) && _locked,
              assumed: _assumed || count > 1 || _basis == 'W',
              note: count > 1
                  ? 'Equal split of an entered group — verify each circuit load.'
                  : _basis == 'W'
                      ? 'W = VA planning assumption.'
                      : widget.existing?.note ?? '')
      ];
      PanelSchedule(
          circuits: [...widget.others, ...rows], spaces: widget.spaces);
      Navigator.pop(context, rows);
    } on ArgumentError catch (e) {
      setState(() => _error = e.message.toString());
    } on FormatException {
      setState(() => _error = 'Enter a valid load.');
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
      data: panelScheduleTheme(context),
      child: Scaffold(
          appBar: AppBar(
              title: Text(
                  widget.existing == null ? 'ADD CIRCUIT' : 'EDIT CIRCUIT')),
          body: Form(
              key: _form,
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Column(children: [
                    JobInputField(
                        controller: _name,
                        decoration: const InputDecoration(
                            labelText: 'Circuit description',
                            border: OutlineInputBorder()),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Name this circuit.'
                            : null),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                        initialValue: _basis,
                        decoration: const InputDecoration(
                            labelText: 'Load units',
                            border: OutlineInputBorder()),
                        items: const [
                          DropdownMenuItem(
                              value: 'VA', child: Text('Volt-amps (VA)')),
                          DropdownMenuItem(
                              value: 'W',
                              child: Text('Watts (W) • planning assumption'))
                        ],
                        isExpanded: true,
                        onChanged: (v) => setState(() => _basis = v ?? 'VA')),
                    const SizedBox(height: 16),
                    JobInputField(
                        controller: _load,
                        kind: JobKeypadKind.number,
                        decoration: InputDecoration(
                            labelText: 'Total load ($_basis)',
                            border: const OutlineInputBorder()),
                        validator: (v) {
                          final n = double.tryParse(v ?? '');
                          return n == null || !n.isFinite || n <= 0
                              ? 'Enter a positive load.'
                              : null;
                        }),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                        initialValue: _voltage ?? 0,
                        isExpanded: true,
                        decoration: const InputDecoration(
                            labelText: 'Circuit voltage / poles',
                            border: OutlineInputBorder()),
                        items: const [
                          DropdownMenuItem(
                              value: 0,
                              child: Text('Needs review • leave unassigned')),
                          DropdownMenuItem(
                              value: 120, child: Text('120 V • 1 pole')),
                          DropdownMenuItem(
                              value: 240,
                              child: Text(
                                  '240 V • 2 poles, equal line allocation'))
                        ],
                        onChanged: (v) => setState(() {
                              _voltage = v == 0 ? null : v;
                              if (_slot != null && !_fits(_slot!)) {
                                _slot = null;
                                _locked = false;
                              }
                            })),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                        initialValue: _breaker ?? 0,
                        isExpanded: true,
                        decoration: const InputDecoration(
                            labelText: 'Breaker rating (A)',
                            border: OutlineInputBorder()),
                        items: [
                          const DropdownMenuItem(
                              value: 0, child: Text('Not set')),
                          for (final a in panelBreakerOptions)
                            DropdownMenuItem(value: a, child: Text('$a A'))
                        ],
                        onChanged: (v) =>
                            setState(() => _breaker = v == 0 ? null : v)),
                    CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _assumed,
                        title: const Text('Planning / allowance value'),
                        onChanged: (v) =>
                            setState(() => _assumed = v ?? false)),
                    ExpansionTile(
                        title: const Text('Position & split options'),
                        tilePadding: EdgeInsets.zero,
                        childrenPadding:
                            const EdgeInsets.only(top: 16, bottom: 12),
                        children: [
                          JobInputField(
                              controller: _count,
                              kind: JobKeypadKind.number,
                              decoration: const InputDecoration(
                                  labelText: 'Number of circuits',
                                  border: OutlineInputBorder())),
                          const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                  'An equal split is a planning assumption. Verify the actual load on each circuit. Split circuits return to the unassigned list.')),
                          DropdownButtonFormField<int>(
                              key: ValueKey('position-$_voltage-$_slot'),
                              initialValue: _slot ?? 0,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                  labelText: 'Breaker position',
                                  border: OutlineInputBorder()),
                              items: [
                                const DropdownMenuItem(
                                    value: 0,
                                    child:
                                        Text('Unassigned • use Auto-Balance')),
                                for (var p = 1; p <= widget.spaces; p++)
                                  if (_fits(p))
                                    DropdownMenuItem(
                                        value: p,
                                        child: Text(_voltage == 240
                                            ? '$p / ${p + 2} • both lines'
                                            : '$p • L${panelLine(p)}'))
                              ],
                              onChanged: (v) => setState(() {
                                    _slot = v == 0 ? null : v;
                                    if (_slot == null) _locked = false;
                                  })),
                          SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Lock this position'),
                              value: _locked,
                              onChanged: _slot == null
                                  ? null
                                  : (v) => setState(() => _locked = v)),
                          if (_basis == 'VA')
                            JobInputField(
                                controller: _watts,
                                kind: JobKeypadKind.number,
                                decoration: const InputDecoration(
                                    labelText: 'Known input watts (optional)',
                                    border: OutlineInputBorder())),
                          if (widget.existing?.note.isNotEmpty ?? false)
                            Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(widget.existing!.note)),
                        ]),
                    if (_error != null)
                      Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(_error!,
                              style: const TextStyle(color: Colors.orange))),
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
                            onPressed: _save,
                            style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8)),
                                side:
                                    const BorderSide(color: Color(0xFFC0C0C0))),
                            child: const Text('SAVE CIRCUIT'))),
                    if (widget.existing != null)
                      SizedBox(
                          width: double.infinity,
                          child: TextButton(
                              onPressed: () =>
                                  Navigator.pop(context, <PanelCircuit>[]),
                              child: const Text('REMOVE CIRCUIT'))),
                  ]))),
          bottomNavigationBar: ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * .24),
              child: SingleChildScrollView(
                  child: JobBoardInfoBar(
                      text: _basis == 'W'
                          ? 'Watts use a labeled W = VA planning assumption. Enter VA when known. Breaker ratings are recorded here, not automatically selected. Mixed 120/240 V loads need review of their actual line allocation.'
                          : 'Use connected circuit input load, not a service-demand subtotal. Voltage determines one or two poles. Unknown voltage stays unassigned. Breaker, conductor and protection rules are separate checks.')))));
}
