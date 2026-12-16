import 'package:flutter/material.dart';

/// Shared finish for the small Box View editors.
class BoxAppDialog extends StatelessWidget {
  const BoxAppDialog(
      {super.key,
      this.title,
      this.content,
      this.actions,
      this.insetPadding,
      this.contentPadding =
          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      this.scrollable = false,
      this.backgroundColor});
  final Widget? title, content;
  final List<Widget>? actions;
  final EdgeInsets? insetPadding;
  final EdgeInsets contentPadding;
  final bool scrollable;
  final Color? backgroundColor;
  @override
  Widget build(BuildContext context) => Theme(
      data: Theme.of(context).copyWith(
          textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: const Color(0xFF42474A),
                  side: const BorderSide(color: Colors.white54),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5)))),
          inputDecorationTheme: const InputDecorationTheme(
              labelStyle: TextStyle(color: Colors.white70),
              enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.white54)),
              focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.redAccent)),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 12))),
      child: AlertDialog(
          insetPadding: insetPadding,
          backgroundColor: backgroundColor ?? const Color(0xFF303638),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
              side: const BorderSide(color: Colors.white60, width: 1.2)),
          titleTextStyle: const TextStyle(
              color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          contentTextStyle: const TextStyle(color: Colors.white, fontSize: 16),
          titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          contentPadding: contentPadding,
          actionsPadding: const EdgeInsets.all(12),
          title: title,
          content: content,
          actions: actions,
          scrollable: scrollable));
}
