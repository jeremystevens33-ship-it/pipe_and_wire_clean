import 'package:flutter/material.dart';

/// Shared enclosure for the Power Hub's live controls.
class PowerConsolePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const PowerConsolePanel(
      {super.key, required this.child, this.padding = const EdgeInsets.all(6)});

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF91949B), width: 1.2),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0, .25, .62, 1],
            colors: [
              Color(0xFF25262A),
              Color(0xFF14161A),
              Color(0xFF050607),
              Color(0xFF050607),
            ],
          ),
        ),
        child: child,
      );
}
