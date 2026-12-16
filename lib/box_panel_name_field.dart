import 'package:flutter/material.dart';
import 'keypad_6.dart' show AlphaInputKeypad;

/// Quick names use the same simple keypad as custom bender names.
class BoxPanelNameField extends StatefulWidget {
  const BoxPanelNameField(
      {super.key,
      required this.initialValue,
      required this.onChanged,
      this.fillColor});
  final String initialValue;
  final ValueChanged<String> onChanged;
  final Color? fillColor;
  @override
  State<BoxPanelNameField> createState() => _BoxPanelNameFieldState();
}

class _BoxPanelNameFieldState extends State<BoxPanelNameField> {
  bool _typing = false;
  final _focus = FocusNode(canRequestFocus: false);
  late final _controller = TextEditingController(text: widget.initialValue)
    ..addListener(_changed);
  void _changed() => widget.onChanged(_controller.text);
  @override
  void dispose() {
    _controller.removeListener(_changed);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Panel (optional)',
                key: ValueKey('box-panel-label'),
                style: TextStyle(color: Colors.white70, fontSize: 14)),
            const SizedBox(height: 6),
            TextFormField(
                controller: _controller,
                focusNode: _focus,
                readOnly: true,
                keyboardType: TextInputType.none,
                enableInteractiveSelection: false,
                onTap: () => setState(() => _typing = !_typing),
                style: const TextStyle(color: Colors.white, fontSize: 17),
                decoration: InputDecoration(
                    filled: widget.fillColor != null,
                    fillColor: widget.fillColor,
                    hintText: 'Panel name',
                    hintStyle: TextStyle(
                        color: widget.fillColor == null
                            ? Colors.white38
                            : Colors.white54),
                    suffixIcon: const Icon(Icons.keyboard_outlined,
                        color: Colors.white70),
                    labelStyle: const TextStyle(color: Colors.white70))),
            if (_typing)
              AlphaInputKeypad(
                  extraKeys: const ['-', '/'],
                  onTap: (key) {
                    if (key == '✔') {
                      setState(() => _typing = false);
                      return;
                    }
                    final text = _controller.text;
                    _controller.text = switch (key) {
                      'CLEAR' => '',
                      '⌫' =>
                        text.isEmpty ? '' : text.substring(0, text.length - 1),
                      _ => '$text$key',
                    };
                    _controller.selection = TextSelection.collapsed(
                        offset: _controller.text.length);
                  }),
          ]);
}
