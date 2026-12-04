import 'package:flutter/material.dart';

enum PwFileAction { pdf, share, save, recall, open }

/// One signature entry point; each tool supplies only the actions it supports.
class PwFileButton extends StatelessWidget {
  const PwFileButton(
      {super.key,
      required this.onSelected,
      this.shareLabel,
      this.saveLabel,
      this.actions = const {
        PwFileAction.pdf,
        PwFileAction.share,
        PwFileAction.save,
        PwFileAction.recall,
        PwFileAction.open
      }});
  final ValueChanged<PwFileAction> onSelected;
  final String? shareLabel;
  final String? saveLabel;
  final Set<PwFileAction> actions;
  @override
  Widget build(BuildContext context) => PopupMenuButton<PwFileAction>(
      tooltip: 'PW · Save / Share / Print',
      color: const Color(0xFF292B2D),
      onSelected: onSelected,
      itemBuilder: (_) => [
            for (final action in PwFileAction.values)
              if (actions.contains(action))
                PopupMenuItem(
                    value: action,
                    height: 56,
                    child: Row(children: [
                      Icon(
                          switch (action) {
                            PwFileAction.pdf => Icons.print_outlined,
                            PwFileAction.share => Icons.ios_share,
                            PwFileAction.save => Icons.save_outlined,
                            PwFileAction.recall => Icons.folder_open,
                            PwFileAction.open => Icons.file_open_outlined
                          },
                          color: Colors.white70,
                          size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                            Text(
                                switch (action) {
                                  PwFileAction.pdf => 'Print / Share PDF',
                                  PwFileAction.share =>
                                    shareLabel ?? 'Share editable file (.pw)',
                                  PwFileAction.save =>
                                    saveLabel ?? 'Save on this device',
                                  PwFileAction.recall => 'Open saved file',
                                  PwFileAction.open => 'Open .pw file'
                                },
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 15)),
                            if (action == PwFileAction.open)
                              Text(
                                  Theme.of(context).platform ==
                                          TargetPlatform.android
                                      ? 'Back cancels file selection'
                                      : 'Use Cancel to return',
                                  style: const TextStyle(
                                      color: Colors.white60, fontSize: 11)),
                          ])),
                    ]))
          ],
      child: Semantics(
          button: true,
          label: 'Pipe and Wire file menu',
          child: SizedBox(
              width: 44,
              height: 48,
              child: Center(
                  child: Container(
                      width: 36,
                      height: 29,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: const Color(0xFF303234),
                          border: Border.all(color: Colors.white60),
                          borderRadius: BorderRadius.circular(5)),
                      child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text.rich(
                              TextSpan(children: [
                                TextSpan(text: 'P'),
                                TextSpan(
                                    text: 'W',
                                    style: TextStyle(color: Color(0xFFEF5350)))
                              ]),
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic,
                                  fontSize: 18,
                                  letterSpacing: -1))))))));
}
