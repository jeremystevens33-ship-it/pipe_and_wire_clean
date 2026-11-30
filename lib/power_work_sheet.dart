import 'package:flutter/material.dart';
import 'power_console_panel.dart';

/// Shared, scrollable Show Work presentation for the Power Hub workbenches.
Future<void> showPowerWorkSheet(BuildContext context,
    {required String title, required Widget body}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .75,
          child: PowerConsolePanel(
            padding: EdgeInsets.zero,
            child: Column(children: [
              ListTile(
                title: Text(title,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
                trailing: IconButton(
                  tooltip: 'Close math',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ),
              const Divider(
                  height: 1,
                  color: Color(0xFF91949B),
                  indent: 16,
                  endIndent: 16),
              Expanded(
                  child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: body,
              )),
            ]),
          ),
        ),
      ),
    ),
  );
}
