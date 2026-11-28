import 'package:flutter/material.dart';
import 'job_input_field.dart';
import 'job_material_catalog.dart';

/// Creates a top-level picker button and its user-defined options, not a request.
class MaterialButtonEditor extends StatefulWidget {
  const MaterialButtonEditor({super.key, this.name = '', this.size = ''});
  final String name, size;
  @override
  State<MaterialButtonEditor> createState() => _MaterialButtonEditorState();
}

class _MaterialButtonEditorState extends State<MaterialButtonEditor> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.name);
  final _options = TextEditingController();
  late final _sizes = TextEditingController(text: widget.size);
  String _unit = 'each';
  List<String> _list(String value) {
    final seen = <String>{};
    return value
        .replaceAll(RegExp(r'\bcomma\b', caseSensitive: false), ',')
        .split(RegExp(r'[,;\n]+'))
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty && seen.add(value.toLowerCase()))
        .toList();
  }

  @override
  void dispose() {
    _name.dispose();
    _options.dispose();
    _sizes.dispose();
    super.dispose();
  }

  void _save() {
    if (!_key.currentState!.validate()) return;
    var name = _name.text.trim();
    for (final category in materialCategories) {
      if (category.toLowerCase() == name.toLowerCase()) name = category;
    }
    final sizes = _list(_sizes.text).map(formatMaterialInches).toList();
    final choices = [
      MaterialChoice(name, name,
          units: [_unit],
          variant: 'General',
          quickSizes: sizes,
          defaultSize: sizes.length == 1 ? sizes.first : ''),
      for (final option in _list(_options.text)
          .where((option) => option.toLowerCase() != 'general'))
        MaterialChoice(name, '$name — $option',
            units: [_unit],
            variant: option,
            quickSizes: sizes,
            defaultSize: sizes.length == 1 ? sizes.first : ''),
    ];
    Navigator.pop(context, choices);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
          contentPadding: const EdgeInsets.fromLTRB(4, 12, 4, 16),
          title: const Text('Create material button'),
          content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                  child: Form(
                      key: _key,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        JobInputField(
                            controller: _name,
                            maxLines: null,
                            decoration: const InputDecoration(
                                labelText: 'Main button name',
                                hintText: 'Drill Bits',
                                border: OutlineInputBorder()),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                    ? 'Enter a button name'
                                    : null),
                        const SizedBox(height: 12),
                        JobInputField(
                            controller: _options,
                            maxLines: null,
                            appendSpeech: true,
                            decoration: const InputDecoration(
                                labelText:
                                    'Options (comma-separated, optional)',
                                hintText:
                                    'Hole saw, Spade bit, Masonry bit, Twist bit',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 12),
                        JobInputField(
                            controller: _sizes,
                            maxLines: null,
                            appendSpeech: true,
                            decoration: const InputDecoration(
                                labelText:
                                    'Quick sizes (comma-separated, optional)',
                                hintText: '1/4", 1/2", 3/4"',
                                border: OutlineInputBorder())),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                            initialValue: _unit,
                            decoration: const InputDecoration(
                                labelText: 'Quantity basis when used'),
                            items: ['each', 'feet', 'sticks', 'rolls']
                                .map((unit) => DropdownMenuItem(
                                    value: unit,
                                    child:
                                        Text(unit == 'each' ? 'pieces' : unit)))
                                .toList(),
                            onChanged: (value) =>
                                setState(() => _unit = value!)),
                        const SizedBox(height: 12),
                        const Text(
                            'Creates a main button beside the regular materials. Its options open size and quantity entry when you use them.'),
                      ])))),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(onPressed: _save, child: const Text('Save button'))
          ]);
}
