import 'package:flutter/material.dart';
import 'keypad_6.dart' show AlphaInputKeypad;

Future<String?> showRackNameDialog(BuildContext context,
        {String? initialName}) =>
    showDialog<String>(
        context: context,
        builder: (_) => _RackNameDialog(initialName: initialName));

class _RackNameDialog extends StatefulWidget {
  final String? initialName;
  const _RackNameDialog({this.initialName});
  @override
  State<_RackNameDialog> createState() => _RackNameDialogState();
}

class _RackNameDialogState extends State<_RackNameDialog> {
  late final _controller =
      TextEditingController(text: widget.initialName ?? '');
  final _focus = FocusNode();
  @override
  void initState() {
    super.initState();
    _controller.selection =
        TextSelection.collapsed(offset: _controller.text.length);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _confirm() {
    final name = _controller.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  void _key(String key) {
    if (key == '✔') {
      _confirm();
      return;
    }
    var text = _controller.text;
    final selection = _controller.selection;
    var start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    if (key == 'CLR' || key == 'CLEAR') {
      text = '';
      start = 0;
    } else if (key == '⌫') {
      final from = start == end && start > 0 ? start - 1 : start;
      text = text.replaceRange(from, end, '');
      start = from;
    } else {
      final value = key == 'SPACE' ? ' ' : key;
      if (text.length - (end - start) + value.length > 80) return;
      text = text.replaceRange(start, end, value);
      start += value.length;
    }
    setState(() {
      _controller.value = TextEditingValue(
          text: text, selection: TextSelection.collapsed(offset: start));
    });
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        backgroundColor: Colors.transparent,
        child: Container(
          width: 520,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF9E9E9E), width: 1.4),
              gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF303438), Color(0xFF111315)])),
          child: SingleChildScrollView(
              child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white54)),
                  child: const Text('Name this rack',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold))),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('rack-name-entry'),
                controller: _controller,
                focusNode: _focus,
                autofocus: true,
                readOnly: true,
                showCursor: true,
                keyboardType: TextInputType.none,
                cursorColor: Colors.white,
                style: const TextStyle(color: Colors.white, fontSize: 18),
                decoration: InputDecoration(
                    hintText: 'Enter a rack name',
                    hintStyle: const TextStyle(color: Colors.white54),
                    filled: true,
                    fillColor: const Color(0xFF191B1E),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.white54)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                            color: Color(0xFFE53935), width: 1.5))),
              ),
              const SizedBox(height: 8),
              AlphaInputKeypad(horizontalKeyGap: 1, fillRows: true, onTap: _key),
              const SizedBox(height: 8),
              Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel',
                            style: TextStyle(color: Colors.white))),
                    OutlinedButton(
                        onPressed:
                            _controller.text.trim().isEmpty ? null : _confirm,
                        style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8))),
                        child: const Text('Continue')),
                  ]),
            ]),
          )),
        ),
      );
}
