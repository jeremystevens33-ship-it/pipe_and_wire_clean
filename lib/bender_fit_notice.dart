import 'package:flutter/material.dart';

/// Keeps per-pipe checks accessible without pushing result controls off-screen.
class BenderFitNotice extends StatelessWidget {
  const BenderFitNotice({super.key, required this.message, this.onReview, this.anglePreview});
  final String message;
  final VoidCallback? onReview;
  final Widget? anglePreview;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Material(
      color: const Color(0xFF29251A),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Colors.amber),
        borderRadius: BorderRadius.circular(10)),
      child: ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
      iconColor: Colors.amber,
      collapsedIconColor: Colors.amber,
      title: const Text('Check bender fit before bending',
        style: TextStyle(color: Colors.amber, fontSize: 15, fontWeight: FontWeight.bold)),
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      children: [
        Text(message, style: const TextStyle(color: Colors.amber, fontSize: 15)),
        if (anglePreview != null) anglePreview!,
        if (onReview != null)
          TextButton.icon(onPressed: onReview,
              icon: const Icon(Icons.edit_outlined, color: Colors.amber),
              label: const Text('Review measurements', style: TextStyle(color: Colors.amber))),
      ],
      ),
    ),
  );
}
