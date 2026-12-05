import 'package:flutter/material.dart';

/// Compact work action retains a full touch target without a full-width row.
class CompactPowerWorkButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const CompactPowerWorkButton({super.key, this.onPressed});
  @override
  Widget build(BuildContext context) => SizedBox(
      width: 66,
      height: 48,
      child: OutlinedButton(
          onPressed: onPressed,
          style: powerConsoleButtonStyle(context).copyWith(
              padding: const WidgetStatePropertyAll(EdgeInsets.all(4))),
          child: const Text('Show Work',
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(fontSize: 13, height: 1.05))));
}

/// Rounded rectangle controls matching the Power Hub's tips bar.
ButtonStyle powerConsoleButtonStyle(BuildContext context,
        {bool selected = false}) =>
    OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      disabledForegroundColor: Colors.white54,
      backgroundColor:
          selected ? const Color(0xFFE53935) : const Color(0xFF303438),
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      textStyle: Theme.of(context)
          .textTheme
          .labelLarge
          ?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
      side: const BorderSide(color: Color(0xFF9E9E9E), width: 1.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );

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
