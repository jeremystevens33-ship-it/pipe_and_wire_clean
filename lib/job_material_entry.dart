import 'package:flutter/material.dart';
import 'job_material_catalog.dart';
import 'job_input_field.dart';
import 'job_material_buttons.dart';

class MaterialEntryResult {
  const MaterialEntryResult(
      {required this.name,
      required this.size,
      required this.quantity,
      required this.unit,
      required this.category,
      required this.sizeKind,
      required this.remember,
      this.buttonOnly = false,
      this.materialType = '',
      this.length = '',
      this.specification = ''});
  final String name, size, quantity, unit, category, sizeKind;
  final String materialType, length, specification;
  final bool remember;
  final bool buttonOnly;
}

class MaterialEntryDialog extends StatefulWidget {
  const MaterialEntryDialog(
      {super.key,
      this.choice,
      this.name = '',
      this.size = '',
      this.quantity = '',
      this.unit = 'each',
      this.category = 'Custom',
      this.sizeKind = 'text',
      this.initialUnit,
      this.sourceText,
      this.editing = false,
      this.buttonOnly = false,
      this.savedCategories = const [],
      this.materialType = '',
      this.length = '',
      this.specification = ''});
  final MaterialChoice? choice;
  final String materialType, length, specification;
  final String name, size, quantity, unit, category, sizeKind;
  final bool editing;
  final bool buttonOnly;
  final List<String> savedCategories;
  final String? initialUnit, sourceText;
  @override
  State<MaterialEntryDialog> createState() => _MaterialEntryDialogState();
}

class _MaterialEntryDialogState extends State<MaterialEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _type = TextEditingController(
      text: widget.materialType.isNotEmpty
          ? widget.materialType
          : widget.choice?.category == 'Wire' &&
                  wireTypes.contains(widget.choice?.name)
              ? widget.choice!.name
              : '');
  late final _length = TextEditingController(text: widget.length);
  late final _specification = TextEditingController(
      text: widget.specification.isEmpty &&
              !widget.editing &&
              widget.choice?.category == 'Ground Pigtails'
          ? '10-32 ground screw'
          : widget.specification);
  static const _wireColors = [
    'Black',
    'Red',
    'Blue',
    'Brown',
    'Orange',
    'Yellow',
    'White',
    'Gray',
    'Green'
  ];
  late String _wireConstruction = ['Stranded', 'Solid'].firstWhere(
      (value) => widget.specification.split(' • ').contains(value),
      orElse: () => '');
  late String _wireColor = _wireColors.firstWhere(
      (value) => widget.specification.split(' • ').contains(value),
      orElse: () => '');

  void _updateWireSpecification() {
    _specification.text = [
      if (_wireConstruction.isNotEmpty) _wireConstruction,
      if (_wireColor.isNotEmpty) _wireColor,
    ].join(' • ');
  }

  bool _customSize = false;
  bool _customWireType = false;
  late final _name = TextEditingController(
      text: widget.choice == null
          ? widget.name
          : splitMaterialName(widget.choice!.category, widget.choice!.name)
              .name);
  late final _size = TextEditingController(
      text: widget.size.isNotEmpty
          ? widget.size
          : widget.choice?.defaultSize ?? '');
  late final _quantity = TextEditingController(text: widget.quantity);
  late String _category = widget.choice?.category ?? widget.category;
  late String _sizeKind = widget.choice?.sizeKind ?? widget.sizeKind;
  late String _unit =
      widget.initialUnit ?? widget.choice?.units.first ?? widget.unit;
  static const _newCategoryOption = '\u0000new-category';
  final _newCategoryName = TextEditingController();
  bool _creatingCategory = false;
  bool _savingButtonOnly = false;

  List<String> get _categories => {
        ...materialCategories,
        ...widget.savedCategories,
        _category,
      }.toList();

  void _selectCategory(String category) {
    setState(() {
      _creatingCategory = category == _newCategoryOption;
      _category = _creatingCategory ? 'Custom' : category;
      _sizeKind = _category == 'Wire' || _category == 'Ground Pigtails'
          ? 'gauge'
          : [
              'Pipe',
              'Connectors',
              'Couplings',
              'Straps',
              'Prefab bends',
              'Supports',
              'Fasteners',
              'Anchors',
              'Washers & Bushings'
            ].contains(_category)
              ? 'inches'
              : 'text';
      if (!widget.editing)
        _unit = ['Pipe', 'Wire'].contains(_category) ? 'feet' : 'each';
    });
  }

  void _submit({bool remember = false, bool buttonOnly = false}) {
    _savingButtonOnly = buttonOnly;
    if (!_formKey.currentState!.validate()) return;
    final enteredCategory =
        _creatingCategory ? _newCategoryName.text.trim() : _category;
    final category = _categories.firstWhere(
        (name) => name.toLowerCase() == enteredCategory.toLowerCase(),
        orElse: () => enteredCategory);
    final parts = splitMaterialName(category, _name.text);
    final enteredSize = _size.text.trim().isEmpty ? parts.size : _size.text;
    Navigator.pop(
        context,
        MaterialEntryResult(
            name: parts.name,
            size: _sizeKind == 'inches'
                ? formatMaterialInches(enteredSize)
                : _size.text.trim(),
            quantity: buttonOnly ? '' : _quantity.text.trim(),
            unit: _unit,
            category: category,
            sizeKind: _sizeKind,
            remember: remember || buttonOnly,
            buttonOnly: buttonOnly,
            materialType: _type.text.trim(),
            length: _length.text.trim(),
            specification: _specification.text.trim()));
  }

  @override
  void dispose() {
    _name.dispose();
    _type.dispose();
    _length.dispose();
    _specification.dispose();
    _size.dispose();
    _quantity.dispose();
    _newCategoryName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final custom = widget.choice == null;
    final requiresSize = widget.choice != null &&
        !materialCategories.contains(_category) &&
        widget.choice!.quickSizes.isNotEmpty;
    final fixedBox = _category == 'Boxes' &&
        (widget.choice?.family == '4S' ||
            widget.choice?.family == '5S' ||
            RegExp(r'^4(?:-11/16)?-inch square box(?: shallow| deep)?$')
                .hasMatch(_name.text));
    final boxLabel = fixedBox
        ? '${_name.text.startsWith('4-11/16') ? '5S' : '4S'}${_name.text.endsWith('shallow') ? ' Shallow' : _name.text.endsWith('deep') ? ' Deep' : ''} box'
        : materialDisplayName(_category, _name.text);
    final isNut =
        _category == 'Fasteners' && _name.text.toLowerCase() == 'nuts';
    final sizes = _sizeKind == 'inches'
        ? (widget.choice?.quickSizes.isNotEmpty == true
            ? widget.choice!.quickSizes
            : inchSizes)
        : <String>[];
    final units = <String>{
      _unit,
      ...?widget.choice?.units,
      if (custom) ...['each', 'feet', 'sticks', 'rolls']
    }.toList();
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
      contentPadding: const EdgeInsets.fromLTRB(4, 12, 4, 16),
      title: Text(widget.editing
          ? 'Edit material'
          : custom
              ? 'Custom material'
              : boxLabel),
      content: SizedBox(
          width: double.maxFinite,
          child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    if (widget.sourceText != null)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                              'Heard: ${widget.sourceText}\nCheck the material, size and quantity before adding.',
                              style: const TextStyle(color: Colors.white70))),
                    if (custom) ...[
                      JobInputField(
                          controller: _name,
                          speechTransform: formatInchMeasurements,
                          decoration: const InputDecoration(
                              labelText: 'Material name',
                              border: OutlineInputBorder()),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Enter a material name'
                                  : null),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                          initialValue: _creatingCategory
                              ? _newCategoryOption
                              : _category,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Category',
                              border: OutlineInputBorder()),
                          items: [
                            for (final category in _categories)
                              DropdownMenuItem(
                                  value: category,
                                  child: Text(category == 'Custom'
                                      ? 'Misc. / Low Voltage'
                                      : category)),
                            const DropdownMenuItem(
                                value: _newCategoryOption,
                                child: Text('+ New Category')),
                          ],
                          onChanged: (category) => _selectCategory(category!)),
                      if (_creatingCategory) ...[
                        const SizedBox(height: 12),
                        JobInputField(
                            controller: _newCategoryName,
                            decoration: const InputDecoration(
                                labelText: 'New category name',
                                border: OutlineInputBorder()),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                    ? 'Enter a category name'
                                    : null),
                        const SizedBox(height: 6),
                        const Text(
                            'Save Button or Add & Save makes this category available in the picker.',
                            style: TextStyle(color: Colors.white70)),
                      ],
                      const SizedBox(height: 12),
                    ],
                    if (widget.choice?.defaultSize.isNotEmpty ?? false)
                      Text('Size: ${_size.text}',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold))
                    else if (!fixedBox &&
                        _sizeKind != 'fixed' &&
                        (_category != 'Prefab bends' || _customSize))
                      JobInputField(
                          inlineKeyboard: true,
                          controller: _size,
                          validator: (value) => requiresSize &&
                                  (value == null || value.trim().isEmpty)
                              ? 'Choose or enter a size'
                              : null,
                          kind: _sizeKind == 'inches'
                              ? JobKeypadKind.inches
                              : JobKeypadKind.text,
                          speechTransform: _sizeKind == 'inches'
                              ? formatMaterialInches
                              : null,
                          decoration: InputDecoration(
                              labelText: requiresSize
                                  ? 'Size'
                                  : _sizeKind == 'gauge'
                                      ? 'Wire size / gauge'
                                      : _category == 'Prefab bends'
                                          ? 'Conduit size'
                                          : _category == 'Fasteners'
                                              ? 'Diameter / thread'
                                              : _category == 'Lights'
                                                  ? 'Physical size (optional)'
                                                  : 'Size (optional)',
                              border: const OutlineInputBorder(),
                              hintText: _sizeKind == 'inches'
                                  ? '1/2" or half inch'
                                  : null)),
                    if (sizes.isNotEmpty &&
                        (widget.choice?.defaultSize.isEmpty ?? true))
                      Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: sizes
                                  .map((size) => ActionChip(
                                      label: Text(size),
                                      onPressed: () =>
                                          setState(() => _size.text = size)))
                                  .toList())),
                    if (_category == 'Prefab bends') ...[
                      Text(
                          'Conduit size: ${_size.text.isEmpty ? "Choose a size" : _size.text}'),
                      TextButton(
                          onPressed: () =>
                              setState(() => _customSize = !_customSize),
                          child: const Text('Custom size')),
                    ],
                    if (_category == 'Wire' && _sizeKind == 'gauge') ...[
                      const Text('Stranded / solid',
                          style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 6),
                      Row(children: [
                        for (final construction in ['Stranded', 'Solid']) ...[
                          if (construction == 'Solid') const SizedBox(width: 8),
                          Expanded(
                              child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 48),
                                      backgroundColor:
                                          _wireConstruction == construction
                                              ? const Color(0xFFC0C0C0)
                                              : const Color(0xFF171717),
                                      foregroundColor:
                                          _wireConstruction == construction
                                              ? Colors.black
                                              : Colors.white,
                                      side: BorderSide(
                                          color:
                                              _wireConstruction == construction
                                                  ? const Color(0xFFE53935)
                                                  : const Color(0xFFC0C0C0)),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(6))),
                                  onPressed: () => setState(() {
                                        _wireConstruction =
                                            _wireConstruction == construction
                                                ? ''
                                                : construction;
                                        _updateWireSpecification();
                                      }),
                                  child: FittedBox(child: Text(construction)))),
                        ],
                      ]),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _wireColor,
                        isExpanded: true,
                        decoration: const InputDecoration(
                            labelText: 'Wire color (optional)'),
                        items: [
                          const DropdownMenuItem(
                              value: '', child: Text('Not specified')),
                          for (final color in _wireColors)
                            DropdownMenuItem(value: color, child: Text(color)),
                        ],
                        onChanged: (color) => setState(() {
                          _wireColor = color ?? '';
                          _updateWireSpecification();
                        }),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _type.text.isEmpty
                            ? 'Type not specified'
                            : wireTypes.contains(_type.text)
                                ? _type.text
                                : 'Other',
                        isExpanded: true,
                        decoration: const InputDecoration(
                            labelText: 'Wire type (optional)'),
                        items: ['Type not specified', ...wireTypes]
                            .map((type) => DropdownMenuItem(
                                value: type, child: Text(type)))
                            .toList(),
                        onChanged: (type) => setState(() {
                          _customWireType = type == 'Other';
                          _type.text =
                              type == 'Type not specified' || type == 'Other'
                                  ? ''
                                  : type!;
                        }),
                      ),
                      if (_customWireType ||
                          (_type.text.isNotEmpty &&
                              !wireTypes.contains(_type.text)))
                        JobInputField(
                            controller: _type,
                            decoration: const InputDecoration(
                                labelText: 'Custom wire type')),
                    ],
                    if (_category == 'Ground Pigtails') ...[
                      const SizedBox(height: 12),
                      JobInputField(
                          controller: _length,
                          kind: JobKeypadKind.inches,
                          inlineKeyboard: true,
                          decoration: const InputDecoration(
                              labelText: 'Length (optional)',
                              hintText: '6 inches')),
                      const SizedBox(height: 12),
                      JobInputField(
                          controller: _specification,
                          decoration: const InputDecoration(
                              labelText: 'Screw / style (optional)',
                              border: OutlineInputBorder())),
                    ],
                    if (['Lights', 'Fasteners', 'Anchors', 'Washers & Bushings']
                        .contains(_category)) ...[
                      const SizedBox(height: 12),
                      if (_name.text == 'Screws')
                        Wrap(
                            spacing: 6,
                            children: ['Regular', 'Self-tapping', 'Kit']
                                .map((type) => ChoiceChip(
                                    label: Text(type),
                                    selected: _type.text == type,
                                    onSelected: (_) =>
                                        setState(() => _type.text = type)))
                                .toList()),
                      if (!isNut || _type.text.isNotEmpty)
                        JobInputField(
                            controller: _type,
                            decoration: InputDecoration(
                                labelText: _category == 'Lights'
                                    ? 'Name / type (optional)'
                                    : 'Style / type (optional)',
                                hintText:
                                    _category == 'Lights' ? 'Type 11' : null)),
                      if (_category != 'Washers & Bushings' &&
                          (!isNut || _length.text.isNotEmpty)) ...[
                        const SizedBox(height: 12),
                        JobInputField(
                            controller: _length,
                            kind: JobKeypadKind.inches,
                            inlineKeyboard: true,
                            decoration: const InputDecoration(
                              labelText: 'Length (optional)',
                            )),
                      ],
                      if (['Fasteners', 'Anchors'].contains(_category)) ...[
                        const SizedBox(height: 12),
                        JobInputField(
                            controller: _specification,
                            inlineKeyboard: true,
                            decoration: InputDecoration(
                                labelText:
                                    _name.text.toLowerCase().contains('washer')
                                        ? 'Outside diameter (optional)'
                                        : 'Thread / specification (optional)')),
                      ],
                    ],
                    if ([
                          'Wire Connectors',
                          'Grounding & Bonding',
                          'Box Covers',
                          'Fittings',
                          'Devices',
                          'Supports'
                        ].contains(_category) ||
                        (_category == 'Wire' && _sizeKind != 'gauge')) ...[
                      const SizedBox(height: 12),
                      if (_category == 'Box Covers' && _name.text == 'Mud ring')
                        Wrap(spacing: 6, runSpacing: 4, children: [
                          for (final depth in [
                            'Blank',
                            '1/2"',
                            '5/8"',
                            '3/4"',
                            '1"',
                            '2"'
                          ])
                            ChoiceChip(
                                label: Text(depth),
                                selected: _specification.text == depth,
                                onSelected: (selected) => setState(() =>
                                    _specification.text =
                                        selected ? depth : '')),
                        ]),
                      JobInputField(
                        controller: _specification,
                        decoration: const InputDecoration(
                            labelText: 'Specification (optional)',
                            border: OutlineInputBorder()),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (!widget.buttonOnly)
                      JobInputField(
                          inlineKeyboard: true,
                          controller: _quantity,
                          kind: JobKeypadKind.number,
                          speechTransform: (text) {
                            final unit = spokenQuantityUnit(text);
                            if (unit != null && units.contains(unit)) {
                              setState(() => _unit = unit);
                              return formatSpokenQuantity(text);
                            }
                            return unit == null
                                ? formatSpokenQuantity(text)
                                : text;
                          },
                          decoration: InputDecoration(
                              labelText: 'Quantity',
                              suffix: _unit == 'each'
                                  ? null
                                  : Text(_unit == 'feet' ? 'ft' : _unit),
                              helperText: 'Leave blank if unknown',
                              border: const OutlineInputBorder()),
                          validator: (value) {
                            if (_savingButtonOnly) return null;
                            if (value == null || value.trim().isEmpty) {
                              return null;
                            }
                            final number = double.tryParse(value.trim());
                            if (number == null ||
                                !number.isFinite ||
                                number <= 0) {
                              return 'Enter a quantity greater than zero';
                            }
                            if (_unit == 'each' &&
                                number != number.roundToDouble()) {
                              return 'Enter a whole item count';
                            }
                            return null;
                          }),
                    if (_unit != 'each' || (!custom && units.length > 1)) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                          key: ValueKey(_unit),
                          initialValue: _unit,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Quantity basis',
                              border: OutlineInputBorder()),
                          items: units
                              .map((unit) => DropdownMenuItem(
                                  value: unit,
                                  child: Text(unit == 'each' ? 'Items' : unit)))
                              .toList(),
                          onChanged: (unit) => setState(() => _unit = unit!)),
                    ],
                    if (custom && _unit == 'each')
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: const Text('Quantity options'),
                        subtitle: const Text(
                            'For material measured by length or roll'),
                        children: [
                          DropdownButtonFormField<String>(
                              initialValue: _unit,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                  labelText: 'Quantity basis'),
                              items: units
                                  .map((unit) => DropdownMenuItem(
                                      value: unit,
                                      child: Text(
                                          unit == 'each' ? 'Items' : unit)))
                                  .toList(),
                              onChanged: (unit) =>
                                  setState(() => _unit = unit!))
                        ],
                      ),
                    if (custom && !widget.editing && !widget.buttonOnly)
                      const Padding(
                          padding: EdgeInsets.only(top: 12, bottom: 8),
                          child: Text(
                              'Add Material adds this item to the list. Save Button keeps a reusable choice. Add & Save does both.',
                              style: TextStyle(color: Colors.white70))),
                    const Text(
                        'Tap a microphone to speak, or a keyboard to type. Review before adding.',
                        style: TextStyle(color: Colors.white60, fontSize: 12)),
                  ])))),
      actions: [
        if (custom && !widget.editing && !widget.buttonOnly)
          SizedBox(
              width: double.infinity,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(
                          child: OutlinedButton(
                              onPressed: () => _submit(),
                              child: const Text('Add Material'))),
                      const SizedBox(width: 8),
                      Expanded(
                          child: OutlinedButton(
                              onPressed: () => _submit(buttonOnly: true),
                              child: const Text('Save Button'))),
                    ]),
                    const SizedBox(height: 6),
                    FilledButton(
                        onPressed: () => _submit(remember: true),
                        child: const Text('Add & Save')),
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel')),
                  ]))
        else ...[
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => _submit(buttonOnly: widget.buttonOnly),
              child: Text(widget.buttonOnly
                  ? 'Save Button'
                  : widget.editing
                      ? 'Save'
                      : 'Add')),
        ],
      ],
    );
  }
}

class MaterialCategoryPicker extends StatefulWidget {
  const MaterialCategoryPicker(
      {super.key,
      required this.remembered,
      required this.onPick,
      required this.onForget,
      this.onCustom});
  final List<MaterialChoice> remembered;
  final Future<bool> Function(MaterialChoice) onPick;
  final ValueChanged<MaterialChoice> onForget;
  final Future<bool> Function(String category)? onCustom;
  @override
  State<MaterialCategoryPicker> createState() => _MaterialCategoryPickerState();
}

class _MaterialCategoryPickerState extends State<MaterialCategoryPicker> {
  String? _category;
  String? _family;
  MaterialChoice? _sizeChoice;
  String? _reducerFirstSize;
  final _sizePanelKey = GlobalKey();

  bool get _isReducer =>
      ['Reducing washer', 'Reducing bushing'].contains(_sizeChoice?.name);

  void _choose(MaterialChoice choice) {
    if (choice.quickSizes.isEmpty) {
      _pick(choice);
    } else {
      setState(() {
        _family = choice.family;
        _sizeChoice = choice;
        _reducerFirstSize = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final panel = _sizePanelKey.currentContext;
        if (!mounted || panel == null || _sizeChoice != choice) return;
        Scrollable.ensureVisible(panel,
            duration: const Duration(milliseconds: 220),
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      });
    }
  }

  Future<void> _pick(MaterialChoice choice) async {
    final added = await widget.onPick(choice);
    if (added && mounted) {
      setState(() {
        _category = null;
        _family = null;
        _sizeChoice = null;
        _reducerFirstSize = null;
      });
    }
  }

  void _removeSaved(MaterialChoice choice) => widget.onForget(choice);

  List<MaterialPickerButton> _typeButtons() {
    final choices = materialChoices
        .where((choice) => choice.category == _category)
        .toList();
    final families =
        choices.map((choice) => choice.family).whereType<String>().toSet();
    return [
      for (final family in families)
        MaterialPickerButton(
            family,
            () => setState(() {
                  _family = _family == family ? null : family;
                  _sizeChoice = null;
                  _reducerFirstSize = null;
                }),
            selected: _family == family),
      if (_category == 'Wire' || _category == 'Grounding & Bonding')
        MaterialPickerButton(
            'Ground Pigtails',
            () => setState(() {
                  _family = null;
                  _sizeChoice = _sizeChoice?.category == 'Ground Pigtails'
                      ? null
                      : materialChoices.firstWhere(
                          (choice) => choice.category == 'Ground Pigtails');
                }),
            selected: _sizeChoice?.category == 'Ground Pigtails'),
      if (_category != 'Wire' && _category != 'Ground Pigtails')
        for (final choice in choices.where((choice) => choice.family == null))
          MaterialPickerButton(choice.buttonLabel, () => _choose(choice),
              selected: _sizeChoice == choice),
      for (final choice in widget.remembered.where((choice) =>
          choice.category == _category ||
          (_category == 'Wire' && choice.category == 'Ground Pigtails')))
        MaterialPickerButton(
            choice.variant ?? choice.buttonLabel, () => _choose(choice),
            onLongPress: () => _removeSaved(choice)),
      if (_category == 'Lights' && widget.onCustom != null)
        MaterialPickerButton('Other light', () async {
          if (await widget.onCustom!('Lights') && mounted) {
            setState(() {
              _category = null;
              _family = null;
              _sizeChoice = null;
            });
          }
        }),
      if (_category == 'Custom' && widget.onCustom != null)
        MaterialPickerButton(
            'Other material', () => widget.onCustom!('Custom')),
    ];
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        MaterialButtonGrid(
            key: const ValueKey('material-categories'),
            paginate: false,
            buttons: [
              for (final category in <String>{
                ...materialCategories,
                ...widget.remembered.map((choice) => choice.category)
              }.where((category) => category != 'Ground Pigtails'))
                MaterialPickerButton(
                    category == 'Wire'
                        ? 'Wire & Cable'
                        : category == 'Custom'
                            ? 'Misc. / Low Voltage'
                            : category,
                    () => setState(() {
                          _category = _category == category ? null : category;
                          _family = null;
                          _sizeChoice = null;
                          _reducerFirstSize = null;
                        }),
                    selected: _category == category),
            ]),
        AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: _category == null
                ? const SizedBox(width: double.infinity)
                : Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                        color: Colors.black26,
                        border: Border.all(color: Colors.white38),
                        borderRadius: BorderRadius.circular(8)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                              _category == 'Wire'
                                  ? 'Choose wire gauge or cable'
                                  : _category == 'Ground Pigtails'
                                      ? 'Choose ground pigtail gauge'
                                      : _category == 'Custom'
                                          ? 'Choose miscellaneous or low-voltage material'
                                          : 'Choose ${_category!.toLowerCase()} type',
                              style: const TextStyle(color: Colors.white70)),
                          const SizedBox(height: 8),
                          MaterialButtonGrid(
                              key: ValueKey('material-types-$_category'),
                              buttons: _typeButtons()),
                          if (_category == 'Wire' &&
                              _family == null &&
                              _sizeChoice == null) ...[
                            TextButton(
                                onPressed: () => _pick(
                                    materialChoices.firstWhere((choice) =>
                                        choice.category == 'Wire' &&
                                        choice.name == 'Wire')),
                                child: const Text('Custom gauge')),
                            MaterialButtonGrid(
                                key: const ValueKey('wire-gauges'),
                                scrollRows: 4,
                                buttons: [
                                  for (final size in [
                                    ...wireSizes,
                                    ...largeWireSizes
                                  ])
                                    MaterialPickerButton(
                                        size,
                                        () => _pick(materialChoices
                                            .firstWhere((choice) =>
                                                choice.category == 'Wire' &&
                                                choice.name == 'Wire')
                                            .withSize(size))),
                                ]),
                          ],
                          if (_family != null) ...[
                            const SizedBox(height: 10),
                            Text(
                                _family == 'Strut straps'
                                    ? 'Choose strut strap type'
                                    : _family == 'Lighting Controls'
                                        ? 'Choose lighting control type'
                                        : 'Choose $_family ${_category!.toLowerCase()}',
                                style: const TextStyle(color: Colors.white70)),
                            if (_family == 'Strut straps')
                              const Text(
                                  'T.W.: thin wall / EMT • STD: standard / rigid',
                                  style: TextStyle(color: Colors.white70)),
                            if (_category == 'Connectors' && _family == 'PVC')
                              const Text(
                                  'MA: male adapter • FA: female adapter',
                                  style: TextStyle(color: Colors.white70)),
                            const SizedBox(height: 8),
                            MaterialButtonGrid(
                                key: ValueKey(
                                    'material-family-$_category-$_family'),
                                buttons: [
                                  for (final choice in materialChoices.where(
                                      (choice) =>
                                          choice.category == _category &&
                                          choice.family == _family))
                                    MaterialPickerButton(
                                        choice.variant!, () => _choose(choice),
                                        selected: _sizeChoice == choice),
                                ]),
                          ],
                          if (_sizeChoice != null) ...[
                            const SizedBox(height: 10),
                            Text(
                                _isReducer
                                    ? (_reducerFirstSize == null
                                        ? 'Choose first size'
                                        : '$_reducerFirstSize — choose second size')
                                    : 'Choose ${_sizeChoice!.buttonLabel} ${_sizeChoice!.category == 'Boxes' && (_sizeChoice!.name == 'EA box' || _sizeChoice!.family == 'Extension box') ? 'depth' : 'size'}',
                                key: _sizePanelKey,
                                style: const TextStyle(color: Colors.white70)),
                            const SizedBox(height: 8),
                            MaterialButtonGrid(
                                scrollRows: _sizeChoice!.quickSizes.length > 12
                                    ? 4
                                    : _sizeChoice!.name == 'Nuts'
                                        ? 2
                                        : null,
                                key: ValueKey(
                                    'material-sizes-${_sizeChoice!.name}'),
                                buttons: [
                                  for (final size in _sizeChoice!.quickSizes)
                                    MaterialPickerButton(size, () {
                                      if (_isReducer &&
                                          _reducerFirstSize == null) {
                                        setState(
                                            () => _reducerFirstSize = size);
                                      } else if (_isReducer) {
                                        if (size == _reducerFirstSize) return;
                                        _pick(_sizeChoice!.withSize(
                                            '$_reducerFirstSize x $size'));
                                      } else {
                                        _pick(_sizeChoice!.withSize(size));
                                      }
                                    },
                                        selected: _isReducer &&
                                            size == _reducerFirstSize),
                                  if (_isReducer && _reducerFirstSize != null)
                                    MaterialPickerButton(
                                        'Change first size',
                                        () => setState(
                                            () => _reducerFirstSize = null)),
                                  MaterialPickerButton(
                                      'Custom size', () => _pick(_sizeChoice!)),
                                ]),
                          ],
                        ]),
                  )),
      ]);
}
